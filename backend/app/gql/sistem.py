"""Pengaturan aplikasi, tanggal simulasi (mode demo), job harian."""
from datetime import date

import strawberry
from sqlalchemy.ext.asyncio import AsyncSession

from app.core import clock
from app.core.config import settings
from app.gql.auth import _normalisasi_wa, _wajib
from app.gql.context import AppError, get_db, require_user
from app.gql.types import HasilJobHarian, PengaturanType
from app.models import Pengaturan
from app.models.enums import Role
from app.services.langganan import jalankan_job_harian


async def ambil_pengaturan(db: AsyncSession) -> Pengaturan:
    p = await db.get(Pengaturan, 1)
    if p is None:
        p = Pengaturan(id=1)
        db.add(p)
        await db.flush()
    return p


async def pengaturan(info: strawberry.Info) -> PengaturanType:
    """Publik: rekening pembayaran (mockup 04), WA admin, teks S&K (mockup 24)."""
    return PengaturanType.from_model(await ambil_pengaturan(get_db(info)))


@strawberry.input
class PengaturanInput:
    nama_usaha: str | None = None
    bank_nama: str | None = None
    bank_no_rekening: str | None = None
    bank_atas_nama: str | None = None
    wa_admin: str | None = None
    teks_syarat: str | None = None


async def ubah_pengaturan(info: strawberry.Info, input: PengaturanInput) -> PengaturanType:
    require_user(info, Role.ADMIN)
    db = get_db(info)
    p = await ambil_pengaturan(db)
    for f in ("nama_usaha", "bank_nama", "bank_no_rekening", "bank_atas_nama"):
        v = getattr(input, f)
        if v is not None:
            setattr(p, f, _wajib(v, f.replace("_", " ").capitalize()))
    if input.wa_admin is not None:
        p.wa_admin = _normalisasi_wa(input.wa_admin)
    if input.teks_syarat is not None:
        p.teks_syarat = input.teks_syarat.strip()
    await db.commit()
    return PengaturanType.from_model(p)


def _hasil(tanggal: date, h: dict) -> HasilJobHarian:
    return HasilJobHarian(tanggal=tanggal, **h)


async def atur_tanggal_simulasi(info: strawberry.Info, tanggal: date | None = None) -> HasilJobHarian:
    """MODE DEMO: majukan 'hari ini' untuk memperagakan countdown, H-3, tagihan & isolir.

    Kosongkan `tanggal` untuk kembali ke tanggal asli. Job harian langsung dijalankan.
    """
    require_user(info, Role.ADMIN)
    if not settings.mode_demo:
        raise AppError("Tanggal simulasi hanya tersedia di mode demo.")
    db = get_db(info)
    p = await ambil_pengaturan(db)
    p.tanggal_simulasi = tanggal
    clock.set_override(tanggal)
    await db.commit()
    return _hasil(clock.today(), await jalankan_job_harian(db, clock.today()))


async def jalankan_job(info: strawberry.Info) -> HasilJobHarian:
    """Jalankan job harian sekarang (terbit tagihan, isolir, pause, berhenti)."""
    require_user(info, Role.ADMIN)
    return _hasil(clock.today(), await jalankan_job_harian(get_db(info), clock.today()))
