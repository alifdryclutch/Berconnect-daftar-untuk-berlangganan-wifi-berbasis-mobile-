"""Upload foto (bukti bayar, foto pengerjaan, banner) — REST multipart.

Alur di aplikasi: POST /upload (Authorization: Bearer ...) -> dapat `url`
-> kirim `url` itu ke mutation GraphQL terkait.
"""
import uuid
from pathlib import Path

from fastapi import APIRouter, Depends, File, Header, HTTPException, UploadFile
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.database import get_session
from app.gql.context import AppError, user_dari_header

router = APIRouter()
UPLOAD_DIR = Path(settings.upload_dir)
URL_PREFIX = "/uploads/"

_SIGNATURES = {
    b"\xff\xd8\xff": ".jpg",
    b"\x89PNG\r\n\x1a\n": ".png",
}


def _deteksi_ekstensi(head: bytes) -> str | None:
    for sig, ext in _SIGNATURES.items():
        if head.startswith(sig):
            return ext
    if head[:4] == b"RIFF" and head[8:12] == b"WEBP":
        return ".webp"
    return None


@router.post("/upload")
async def upload(
    file: UploadFile = File(...),
    authorization: str | None = Header(default=None),
    session: AsyncSession = Depends(get_session),
) -> dict:
    if await user_dari_header(authorization, session) is None:
        raise HTTPException(401, "Sesi tidak valid. Silakan login kembali.")
    maks = settings.upload_max_mb * 1024 * 1024
    data = await file.read(maks + 1)
    if len(data) > maks:
        raise HTTPException(413, f"Ukuran file maksimal {settings.upload_max_mb} MB.")
    ext = _deteksi_ekstensi(data[:16])
    if ext is None:
        raise HTTPException(415, "Format file harus JPG, PNG, atau WebP.")
    UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
    nama = f"{uuid.uuid4().hex}{ext}"
    (UPLOAD_DIR / nama).write_bytes(data)
    return {"url": URL_PREFIX + nama}


def validasi_url_upload(url: str | None, wajib: bool = False, label: str = "Foto") -> str | None:
    """Pastikan URL berasal dari /upload dan filenya ada."""
    if not url:
        if wajib:
            raise AppError(f"{label} wajib diunggah.")
        return None
    nama = url.removeprefix(URL_PREFIX)
    if not url.startswith(URL_PREFIX) or "/" in nama or not (UPLOAD_DIR / nama).is_file():
        raise AppError(f"{label} tidak valid. Unggah ulang file.")
    return url
