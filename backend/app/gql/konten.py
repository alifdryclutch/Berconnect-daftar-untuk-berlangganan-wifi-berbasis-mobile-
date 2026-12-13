"""Banner promo, broadcast, notifikasi in-app — FR-10, PRD 6.3.3; mockup 23, 31."""
from collections.abc import AsyncGenerator
from datetime import datetime

import strawberry
from sqlalchemy import delete, func, select, update

from app.gql.context import AppError, get_db, require_user, user_dari_header
from app.gql.types import (
    BannerType, BroadcastType, NotifikasiLiveType, NotifikasiType, notifikasi_dari_model,
)
from app.models import Banner, Broadcast, Notifikasi, Pelanggan
from app.models.enums import KategoriNotifikasi, Role, StatusJaringan
from app.services.notifikasi import kanal_user, notifikasi
from app.services.pubsub import broker
from app.upload import validasi_url_upload


# ---------------- Banner ----------------

async def daftar_banner(info: strawberry.Info, semua: bool = False) -> list[BannerType]:
    """Carousel beranda (aktif saja). Admin bisa minta `semua: true`."""
    q = select(Banner)
    if semua:
        require_user(info, Role.ADMIN)
    else:
        q = q.where(Banner.aktif.is_(True))
    rows = await get_db(info).scalars(q.order_by(Banner.urutan, Banner.id.desc()))
    return [BannerType.from_model(b) for b in rows]


@strawberry.input
class BannerInput:
    judul: str
    deskripsi: str = ""
    gambar_url: str | None = None
    aktif: bool = True
    urutan: int = 0


async def simpan_banner(info: strawberry.Info, input: BannerInput, id: int | None = None) -> BannerType:
    require_user(info, Role.ADMIN)
    db = get_db(info)
    if id is None:
        b = Banner()
        db.add(b)
    else:
        b = await db.get(Banner, id)
        if b is None:
            raise AppError("Banner tidak ditemukan.")
    if not input.judul.strip():
        raise AppError("Judul banner wajib diisi.")
    b.judul, b.deskripsi = input.judul.strip(), input.deskripsi.strip()
    b.gambar_url = validasi_url_upload(input.gambar_url, False, "Gambar banner")
    b.aktif, b.urutan = input.aktif, input.urutan
    await db.commit()
    return BannerType.from_model(b)


async def hapus_banner(info: strawberry.Info, id: int) -> bool:
    require_user(info, Role.ADMIN)
    db = get_db(info)
    await db.execute(delete(Banner).where(Banner.id == id))
    await db.commit()
    return True


# ---------------- Broadcast ----------------

@strawberry.input
class BroadcastInput:
    judul: str
    isi: str
    kategori: KategoriNotifikasi = KategoriNotifikasi.INFO
    target_odp: str | None = None  # kosong = semua pelanggan
    jadwal_mulai: datetime | None = None
    jadwal_selesai: datetime | None = None


async def kirim_broadcast(info: strawberry.Info, input: BroadcastInput) -> BroadcastType:
    admin = require_user(info, Role.ADMIN)
    db = get_db(info)
    if not input.judul.strip() or not input.isi.strip():
        raise AppError("Judul dan isi broadcast wajib diisi.")
    if input.kategori == KategoriNotifikasi.MAINTENANCE and input.jadwal_mulai is None:
        raise AppError("Broadcast maintenance wajib mencantumkan jadwal.")
    if input.jadwal_mulai and input.jadwal_selesai and input.jadwal_selesai <= input.jadwal_mulai:
        raise AppError("Jadwal selesai harus setelah jadwal mulai.")
    q = select(Pelanggan.user_id).where(Pelanggan.status_jaringan != StatusJaringan.BERHENTI)
    if input.target_odp:
        q = q.where(Pelanggan.odp == input.target_odp)
    penerima = list(await db.scalars(q))
    if not penerima:
        raise AppError("Tidak ada pelanggan pada target yang dipilih.")
    b = Broadcast(judul=input.judul.strip(), isi=input.isi.strip(), kategori=input.kategori,
                  target_odp=input.target_odp or None, jadwal_mulai=input.jadwal_mulai,
                  jadwal_selesai=input.jadwal_selesai, dikirim_oleh=admin.id,
                  jumlah_penerima=len(penerima))
    db.add(b)
    await db.flush()
    await notifikasi(db, penerima, input.kategori, b.judul, b.isi, broadcast_id=b.id)
    await db.commit()
    return BroadcastType.from_model(b)


async def riwayat_broadcast(info: strawberry.Info) -> list[BroadcastType]:
    require_user(info, Role.ADMIN)
    rows = await get_db(info).scalars(select(Broadcast).order_by(Broadcast.id.desc()).limit(50))
    return [BroadcastType.from_model(b) for b in rows]


# ---------------- Notifikasi saya ----------------

async def notifikasi_saya(info: strawberry.Info, limit: int = 50) -> list[NotifikasiType]:
    user = require_user(info)
    rows = list(await get_db(info).scalars(
        select(Notifikasi).where(Notifikasi.user_id == user.id)
        .order_by(Notifikasi.id.desc()).limit(min(limit, 200))))
    return await notifikasi_dari_model(info, rows)


async def jumlah_notifikasi_belum_dibaca(info: strawberry.Info) -> int:
    """Angka di ikon lonceng (mockup 02)."""
    user = require_user(info)
    return await get_db(info).scalar(select(func.count(Notifikasi.id)).where(
        Notifikasi.user_id == user.id, Notifikasi.dibaca.is_(False))) or 0


async def tandai_dibaca(info: strawberry.Info, id: int | None = None) -> bool:
    """Tanpa id = tandai semua sudah dibaca."""
    user = require_user(info)
    db = get_db(info)
    q = update(Notifikasi).where(Notifikasi.user_id == user.id).values(dibaca=True)
    if id is not None:
        q = q.where(Notifikasi.id == id)
    await db.execute(q)
    await db.commit()
    return True


# ---------------- Notifikasi real-time (pengganti push FCM) ----------------

async def notifikasi_baru(info: strawberry.Info) -> AsyncGenerator[NotifikasiLiveType, None]:
    """Subscription: aplikasi menerima notifikasi baru seketika selama terhubung.

    Token dikirim di connection_params: {"Authorization": "Bearer ..."}.
    """
    params = info.context.get("connection_params") or {}
    auth = params.get("Authorization") or params.get("authorization")
    user = await user_dari_header(auth, get_db(info))
    if user is None:
        raise AppError("Sesi tidak valid. Silakan login kembali.")
    kanal = kanal_user(user.id)
    # Lepas koneksi DB: subscription ini bisa terbuka berjam-jam.
    await get_db(info).close()
    async for item in broker.subscribe(kanal):
        yield NotifikasiLiveType(**item)
