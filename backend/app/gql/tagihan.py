"""E-Billing — PRD 6.1.2, 6.3.2; US-06, US-10."""
import strawberry
from sqlalchemy import or_, select

from app.core.clock import now_utc, today
from app.gql.context import AppError, get_db, require_user
from app.gql.types import TagihanType
from app.models import Pelanggan, Tagihan, User
from app.models.enums import KategoriNotifikasi, Role, StatusTagihan
from app.services import langganan
from app.services.notifikasi import id_admin, notifikasi
from app.upload import validasi_url_upload


# ---------- Pelanggan ----------

async def tagihan_saya(info: strawberry.Info) -> list[TagihanType]:
    user = require_user(info, Role.PELANGGAN)
    rows = await get_db(info).scalars(
        select(Tagihan).where(Tagihan.pelanggan_id == user.id).order_by(Tagihan.jatuh_tempo.desc())
    )
    return [TagihanType.from_model(t) for t in rows]


async def tagihan_aktif(info: strawberry.Info) -> TagihanType | None:
    """Tagihan yang harus dibayar sekarang (untuk tombol 'Bayar Tagihan' di beranda)."""
    user = require_user(info, Role.PELANGGAN)
    t = await get_db(info).scalar(
        select(Tagihan).where(Tagihan.pelanggan_id == user.id, Tagihan.status != StatusTagihan.LUNAS)
        .order_by(Tagihan.jatuh_tempo).limit(1)
    )
    return TagihanType.from_model(t) if t else None


async def unggah_bukti_bayar(info: strawberry.Info, tagihan_id: int, bukti_url: str) -> TagihanType:
    db = get_db(info)
    user = require_user(info, Role.PELANGGAN)
    t = await db.get(Tagihan, tagihan_id)
    if t is None or t.pelanggan_id != user.id:
        raise AppError("Tagihan tidak ditemukan.")
    if t.status not in langganan.BELUM_LUNAS:
        raise AppError("Tagihan ini sedang diverifikasi atau sudah lunas.")
    t.bukti_url = validasi_url_upload(bukti_url, wajib=True, label="Bukti transfer")
    t.status = StatusTagihan.MENUNGGU_VERIFIKASI
    t.diunggah_at = now_utc()
    await notifikasi(db, await id_admin(db), KategoriNotifikasi.TAGIHAN, "Bukti bayar baru",
                     f"{user.nama} mengunggah bukti untuk {t.nomor}.", tagihan_id=t.id)
    await db.commit()
    return TagihanType.from_model(t)


# ---------- Admin ----------

async def daftar_tagihan(
    info: strawberry.Info,
    status: StatusTagihan | None = None,
    cari: str | None = None,
    hanya_jatuh_tempo: bool = False,
    limit: int = 50,
) -> list[TagihanType]:
    """Default urut: menunggu verifikasi dulu. `hanyaJatuhTempo` = daftar isolir (PRD 6.3.2)."""
    require_user(info, Role.ADMIN)
    q = select(Tagihan).join(Pelanggan).join(User, User.id == Pelanggan.user_id)
    if status is not None:
        q = q.where(Tagihan.status == status)
    if hanya_jatuh_tempo:
        q = q.where(Tagihan.status != StatusTagihan.LUNAS, Tagihan.jatuh_tempo <= today())
    if cari:
        k = f"%{cari.strip()}%"
        q = q.where(or_(User.nama.ilike(k), Pelanggan.kode.ilike(k), Tagihan.nomor.ilike(k),
                        User.no_wa.ilike(k), Pelanggan.odp.ilike(k)))
    q = q.order_by((Tagihan.status == StatusTagihan.MENUNGGU_VERIFIKASI).desc(),
                   Tagihan.jatuh_tempo).limit(min(limit, 200))
    return [TagihanType.from_model(t) for t in await get_db(info).scalars(q)]


async def _tagihan_menunggu(info: strawberry.Info, tagihan_id: int) -> Tagihan:
    t = await get_db(info).get(Tagihan, tagihan_id)
    if t is None:
        raise AppError("Tagihan tidak ditemukan.")
    if t.status != StatusTagihan.MENUNGGU_VERIFIKASI:
        raise AppError("Tagihan ini tidak sedang menunggu verifikasi.")
    return t


async def setujui_pembayaran(info: strawberry.Info, tagihan_id: int) -> TagihanType:
    require_user(info, Role.ADMIN)
    db = get_db(info)
    t = await _tagihan_menunggu(info, tagihan_id)
    await langganan.setujui_pembayaran(db, t)
    await db.commit()
    return TagihanType.from_model(t)


async def tolak_pembayaran(info: strawberry.Info, tagihan_id: int, alasan: str) -> TagihanType:
    require_user(info, Role.ADMIN)
    if not alasan.strip():
        raise AppError("Alasan penolakan wajib diisi.")
    db = get_db(info)
    t = await _tagihan_menunggu(info, tagihan_id)
    await langganan.tolak_pembayaran(db, t, alasan.strip())
    await db.commit()
    return TagihanType.from_model(t)
