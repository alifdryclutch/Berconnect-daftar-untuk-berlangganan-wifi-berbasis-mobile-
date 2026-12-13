"""Tiket kendala, teknisi online, laporan pengerjaan, ulasan, chat.

PRD 6.1.3, 6.2.x; US-07, US-11, US-12; mockup 03, 05, 06, 14-16, 25, 32.
"""
from collections.abc import AsyncGenerator
from datetime import timedelta

import strawberry
from sqlalchemy import func, or_, select

from app.core.clock import now_utc, today
from app.core.config import settings
from app.gql.context import AppError, get_db, require_user, user_dari_header
from app.gql.types import (
    PelangganDetailType,
    PesanChatType,
    TeknisiType,
    TiketType,
)
from app.models import LogAktivitas, Pelanggan, PesanChat, Teknisi, Tiket, TiketMaterial, User
from app.models.enums import (
    JenisKendala,
    JenisTiket,
    KategoriNotifikasi,
    Role,
    StatusJaringan,
    StatusTeknisi,
    StatusTiket,
    StatusVerifikasiLokasi,
)
from app.services.notifikasi import id_admin, notifikasi
from app.services.pubsub import broker
from app.upload import validasi_url_upload

TERBUKA = (StatusTiket.MENUNGGU, StatusTiket.DIPROSES)


async def _nomor_tiket(db) -> str:
    prefix = f"TKT-{today():%Y%m%d}-"
    n = await db.scalar(select(func.count(Tiket.id)).where(Tiket.nomor.like(prefix + "%")))
    return f"{prefix}{n + 1:02d}"


async def _get_tiket(info: strawberry.Info, tiket_id: int) -> tuple[Tiket, User]:
    """Ambil tiket + cek hak akses (pelanggan pemilik, teknisi yang ditugaskan, atau admin)."""
    user = require_user(info)
    t = await get_db(info).get(Tiket, tiket_id)
    boleh = t is not None and (
        user.role == Role.ADMIN
        or (user.role == Role.PELANGGAN and t.pelanggan_id == user.id)
        or (user.role == Role.TEKNISI and t.teknisi_id == user.id)
    )
    if not boleh:
        raise AppError("Tiket tidak ditemukan.")
    return t, user


async def _teknisi_aktif(db, teknisi_id: int) -> Teknisi:
    tk = await db.get(Teknisi, teknisi_id)
    if tk is None or not tk.user.is_active:
        raise AppError("Teknisi tidak ditemukan.")
    return tk


# ---------------- Teknisi: status & daftar ----------------

async def teknisi_online(info: strawberry.Info) -> list[TeknisiType]:
    """Daftar teknisi ONLINE untuk dipilih pelanggan (US-07), rating tertinggi dulu."""
    require_user(info)
    rows = await get_db(info).scalars(
        select(Teknisi).join(User).where(
            Teknisi.status == StatusTeknisi.ONLINE, User.is_active.is_(True)
        ).order_by(Teknisi.rating.desc())
    )
    return [TeknisiType.from_model(t) for t in rows]


async def ubah_status_teknisi(info: strawberry.Info, status: StatusTeknisi) -> TeknisiType:
    """Toggle Online/Offline (US-12)."""
    user = require_user(info, Role.TEKNISI)
    user.teknisi.status = status
    await get_db(info).commit()
    return TeknisiType.from_model(user.teknisi)


# ---------------- Pelanggan: buat & pantau tiket ----------------

@strawberry.input
class BuatTiketInput:
    jenis_kendala: JenisKendala
    deskripsi: str
    teknisi_id: int


async def buat_tiket(info: strawberry.Info, input: BuatTiketInput) -> TiketType:
    db = get_db(info)
    user = require_user(info, Role.PELANGGAN)
    p = user.pelanggan
    if p.status_jaringan != StatusJaringan.AKTIF:
        raise AppError("Lapor kendala hanya untuk langganan berstatus Aktif.")
    if not input.deskripsi.strip():
        raise AppError("Deskripsi kendala wajib diisi.")
    if await db.scalar(select(Tiket.id).where(
        Tiket.pelanggan_id == p.user_id, Tiket.jenis == JenisTiket.PERBAIKAN,
        Tiket.status.in_(TERBUKA),
    )):
        raise AppError("Anda masih punya tiket yang sedang berjalan.")
    tk = await _teknisi_aktif(db, input.teknisi_id)
    if tk.status != StatusTeknisi.ONLINE:
        raise AppError("Teknisi yang dipilih sedang offline. Pilih teknisi lain.")

    t = Tiket(nomor=await _nomor_tiket(db), jenis=JenisTiket.PERBAIKAN, pelanggan_id=p.user_id,
              teknisi_id=tk.user_id, jenis_kendala=input.jenis_kendala,
              deskripsi=input.deskripsi.strip())
    db.add(t)
    await db.flush()
    await notifikasi(db, [tk.user_id], KategoriNotifikasi.TIKET, "Tiket baru masuk",
                     f"{t.nomor} dari {user.nama}: {t.deskripsi[:80]}", tiket_id=t.id)
    await db.commit()
    t = await db.get(Tiket, t.id, populate_existing=True)
    return TiketType.from_model(t)


async def tiket_saya(info: strawberry.Info, status: StatusTiket | None = None) -> list[TiketType]:
    """Pelanggan: tiketnya sendiri. Teknisi: tiket yang ditugaskan kepadanya."""
    user = require_user(info, Role.PELANGGAN, Role.TEKNISI)
    kolom = Tiket.pelanggan_id if user.role == Role.PELANGGAN else Tiket.teknisi_id
    q = select(Tiket).where(kolom == user.id)
    if status is not None:
        q = q.where(Tiket.status == status)
    rows = await get_db(info).scalars(q.order_by(Tiket.created_at.desc()))
    return [TiketType.from_model(t) for t in rows]


async def tiket(info: strawberry.Info, id: int) -> TiketType:
    t, _ = await _get_tiket(info, id)
    return TiketType.from_model(t)


async def batalkan_tiket(info: strawberry.Info, id: int) -> TiketType:
    t, user = await _get_tiket(info, id)
    if user.role not in (Role.PELANGGAN, Role.ADMIN) or t.status != StatusTiket.MENUNGGU:
        raise AppError("Tiket hanya bisa dibatalkan selama belum diterima teknisi.")
    t.status = StatusTiket.DIBATALKAN
    await get_db(info).commit()
    return TiketType.from_model(t)


async def beri_ulasan(info: strawberry.Info, id: int, rating: int, ulasan: str = "") -> TiketType:
    db = get_db(info)
    t, user = await _get_tiket(info, id)
    if user.role != Role.PELANGGAN or t.status != StatusTiket.SELESAI:
        raise AppError("Ulasan hanya bisa diberikan untuk tiket yang sudah selesai.")
    if t.rating is not None:
        raise AppError("Ulasan untuk tiket ini sudah dikirim.")
    if not 1 <= rating <= 5:
        raise AppError("Rating harus 1 sampai 5 bintang.")
    t.rating, t.ulasan = rating, ulasan.strip() or None
    await db.flush()
    if t.teknisi_id is not None:
        rata = await db.scalar(select(func.avg(Tiket.rating)).where(
            Tiket.teknisi_id == t.teknisi_id, Tiket.rating.is_not(None)))
        t.teknisi.teknisi.rating = float(rata or 0)
    await db.commit()
    return TiketType.from_model(t)


# ---------------- Teknisi: kerjakan tiket ----------------

@strawberry.type
class RingkasanTugas:
    tiket_aktif: int
    selesai_hari_ini: int


async def ringkasan_tugas(info: strawberry.Info) -> RingkasanTugas:
    """Mockup 25: 'Tiket aktif' & 'Selesai hari ini'."""
    from datetime import datetime, time
    from zoneinfo import ZoneInfo

    from app.core.config import settings

    user = require_user(info, Role.TEKNISI)
    db = get_db(info)
    awal = datetime.combine(today(), time.min, ZoneInfo(settings.timezone))
    aktif = await db.scalar(select(func.count(Tiket.id)).where(
        Tiket.teknisi_id == user.id, Tiket.status.in_(TERBUKA)))
    selesai = await db.scalar(select(func.count(Tiket.id)).where(
        Tiket.teknisi_id == user.id, Tiket.status == StatusTiket.SELESAI, Tiket.selesai_at >= awal))
    return RingkasanTugas(tiket_aktif=aktif or 0, selesai_hari_ini=selesai or 0)


async def terima_tiket(info: strawberry.Info, id: int) -> TiketType:
    db = get_db(info)
    t, user = await _get_tiket(info, id)
    if user.role != Role.TEKNISI or t.status != StatusTiket.MENUNGGU:
        raise AppError("Tiket ini tidak bisa diterima.")
    t.status = StatusTiket.DIPROSES
    t.diterima_at = now_utc()
    await notifikasi(db, [t.pelanggan_id], KategoriNotifikasi.TIKET, "Teknisi menuju lokasi",
                     f"{user.nama} menerima tiket {t.nomor}.", tiket_id=t.id)
    await db.commit()
    return TiketType.from_model(t)


async def tolak_tiket(info: strawberry.Info, id: int, alasan: str) -> bool:
    db = get_db(info)
    t, user = await _get_tiket(info, id)
    if user.role != Role.TEKNISI or t.status != StatusTiket.MENUNGGU:
        raise AppError("Tiket ini tidak bisa ditolak.")
    if not alasan.strip():
        raise AppError("Alasan wajib diisi.")
    t.teknisi_id = None
    await notifikasi(db, await id_admin(db), KategoriNotifikasi.TIKET, "Tiket perlu dialihkan",
                     f"{user.nama} menolak {t.nomor}: {alasan.strip()}", tiket_id=t.id)
    await db.commit()
    return True


@strawberry.input
class MaterialInput:
    nama: str
    jumlah: float
    satuan: str


@strawberry.input
class LaporanPengerjaanInput:
    jenis_tindakan: str
    catatan_perbaikan: str
    foto_perangkat_url: str | None = None  # opsional (keputusan user 2026-12-07)
    foto_redaman_url: str | None = None
    material: list[MaterialInput] = strawberry.field(default_factory=list)
    # Wajib untuk tiket PEMASANGAN (data teknis pelanggan baru):
    odp: str | None = None
    port: int | None = None
    router: str | None = None
    serial_number: str | None = None


def _isi_laporan(t: Tiket, input: LaporanPengerjaanInput, *, pertahankan_foto: bool) -> None:
    """Validasi & isi laporan pengerjaan. Untuk pemasangan juga memperbarui data teknis pelanggan."""
    if not input.jenis_tindakan.strip() or not input.catatan_perbaikan.strip():
        raise AppError("Jenis tindakan dan catatan perbaikan wajib diisi.")
    for m in input.material:
        if not m.nama.strip() or m.jumlah <= 0:
            raise AppError("Data material tidak valid.")
    if t.jenis == JenisTiket.PEMASANGAN and not (
        input.odp and input.port and input.router and input.serial_number
    ):
        raise AppError("Pemasangan wajib mengisi ODP, Port, Router, dan Serial Number.")

    # Foto opsional. Saat mengedit, foto lama dipertahankan bila tidak diganti.
    if input.foto_perangkat_url or not pertahankan_foto:
        t.foto_perangkat_url = validasi_url_upload(input.foto_perangkat_url, False, "Foto perangkat")
    if input.foto_redaman_url or not pertahankan_foto:
        t.foto_redaman_url = validasi_url_upload(input.foto_redaman_url, False, "Foto redaman")
    t.jenis_tindakan = input.jenis_tindakan.strip()
    t.catatan_perbaikan = input.catatan_perbaikan.strip()
    t.material = [TiketMaterial(nama=m.nama.strip(), jumlah=m.jumlah, satuan=m.satuan.strip())
                  for m in input.material]

    if t.jenis == JenisTiket.PEMASANGAN:
        p = t.pelanggan
        p.odp, p.port = input.odp.strip(), input.port
        p.router, p.serial_number = input.router.strip(), input.serial_number.strip()
        p.status_verifikasi_lokasi = StatusVerifikasiLokasi.TERVERIFIKASI


async def selesaikan_tiket(info: strawberry.Info, id: int, input: LaporanPengerjaanInput) -> TiketType:
    """Mockup 06: laporan pengerjaan + foto + material. Pemasangan juga mengisi data teknis."""
    db = get_db(info)
    t, user = await _get_tiket(info, id)
    if user.role != Role.TEKNISI or t.status != StatusTiket.DIPROSES:
        if t.status == StatusTiket.SELESAI:
            raise AppError("Tiket ini sudah selesai. Gunakan Edit Laporan untuk memperbaiki isian.")
        raise AppError("Hanya tiket yang sedang diproses yang bisa diselesaikan.")
    _isi_laporan(t, input, pertahankan_foto=False)

    if t.jenis == JenisTiket.PEMASANGAN:
        await notifikasi(db, await id_admin(db), KategoriNotifikasi.TIKET, "Pemasangan selesai",
                         f"{t.pelanggan.kode} siap diaktivasi.", tiket_id=t.id)
    t.status = StatusTiket.SELESAI
    t.selesai_at = now_utc()
    await notifikasi(db, [t.pelanggan_id], KategoriNotifikasi.TIKET, "Tiket selesai",
                     f"{t.nomor} telah diselesaikan. Beri ulasan untuk teknisi kami.", tiket_id=t.id)
    await db.commit()
    t = await db.get(Tiket, t.id, populate_existing=True)
    return TiketType.from_model(t)


async def ubah_laporan(info: strawberry.Info, id: int, input: LaporanPengerjaanInput) -> TiketType:
    """Koreksi laporan oleh teknisi yang sama, maks. N jam setelah selesai (keputusan user 2026-12-07)."""
    db = get_db(info)
    t, user = await _get_tiket(info, id)
    if user.role != Role.TEKNISI or t.status != StatusTiket.SELESAI:
        raise AppError("Hanya laporan tiket yang sudah selesai yang bisa diubah.")
    if t.selesai_at is None or now_utc() > t.selesai_at + timedelta(hours=settings.laporan_edit_jam):
        raise AppError(f"Laporan hanya bisa diubah {settings.laporan_edit_jam} jam setelah tiket "
                       "selesai. Hubungi admin untuk koreksi data.")
    _isi_laporan(t, input, pertahankan_foto=True)
    db.add(LogAktivitas(user_id=user.id, pelanggan_id=t.pelanggan_id, aksi="LAPORAN_DIUBAH",
                        keterangan=f"{t.nomor} dikoreksi teknisi {user.nama}"))
    await notifikasi(db, await id_admin(db), KategoriNotifikasi.TIKET, "Laporan dikoreksi",
                     f"{user.nama} mengubah laporan {t.nomor} ({t.pelanggan.kode}).", tiket_id=t.id)
    await db.commit()
    t = await db.get(Tiket, t.id, populate_existing=True)
    return TiketType.from_model(t)


async def verifikasi_lokasi(info: strawberry.Info, pelanggan_id: int) -> PelangganDetailType:
    """Teknisi/Admin memverifikasi ulang alamat setelah pelanggan mengubahnya (BRD 9)."""
    require_user(info, Role.TEKNISI, Role.ADMIN)
    db = get_db(info)
    p = await db.get(Pelanggan, pelanggan_id)
    if p is None:
        raise AppError("Pelanggan tidak ditemukan.")
    p.status_verifikasi_lokasi = StatusVerifikasiLokasi.TERVERIFIKASI
    await db.commit()
    return PelangganDetailType.from_model(p)


# ---------------- Pencarian pelanggan & ODP (Admin & Teknisi) ----------------

async def cari_pelanggan(
    info: strawberry.Info,
    kata: str | None = None,
    status_jaringan: StatusJaringan | None = None,
    odp: str | None = None,
    paket_id: int | None = None,
    limit: int = 30,
) -> list[PelangganDetailType]:
    """PRD 5.2 — cari Nama / No HP / ID / ODP / Alamat. Data finansial hanya untuk Admin."""
    require_user(info, Role.ADMIN, Role.TEKNISI)
    q = select(Pelanggan).join(User, User.id == Pelanggan.user_id)
    if kata and kata.strip():
        k = f"%{kata.strip()}%"
        q = q.where(or_(
            User.nama.ilike(k), User.no_wa.ilike(k), User.email.ilike(k), Pelanggan.kode.ilike(k),
            Pelanggan.odp.ilike(k), Pelanggan.alamat_jalan.ilike(k), Pelanggan.kelurahan.ilike(k),
            Pelanggan.patokan.ilike(k),
        ))
    if status_jaringan is not None:
        q = q.where(Pelanggan.status_jaringan == status_jaringan)
    if odp:
        q = q.where(Pelanggan.odp == odp)
    if paket_id is not None:
        q = q.where(Pelanggan.paket_id == paket_id)
    rows = await get_db(info).scalars(q.order_by(Pelanggan.kode).limit(min(limit, 100)))
    return [PelangganDetailType.from_model(p) for p in rows]


async def daftar_odp(info: strawberry.Info) -> list[str]:
    """Untuk dropdown filter ODP & target broadcast."""
    require_user(info, Role.ADMIN, Role.TEKNISI)
    rows = await get_db(info).scalars(
        select(Pelanggan.odp).where(Pelanggan.odp.is_not(None)).distinct().order_by(Pelanggan.odp))
    return list(rows)


# ---------------- Chat ----------------

async def pesan_tiket(info: strawberry.Info, tiket_id: int) -> list[PesanChatType]:
    t, _ = await _get_tiket(info, tiket_id)
    rows = await get_db(info).scalars(
        select(PesanChat).where(PesanChat.tiket_id == t.id).order_by(PesanChat.id))
    return [PesanChatType.from_model(m) for m in rows]


async def kirim_pesan(info: strawberry.Info, tiket_id: int, isi: str) -> PesanChatType:
    db = get_db(info)
    t, user = await _get_tiket(info, tiket_id)
    if user.role == Role.ADMIN:
        raise AppError("Chat hanya antara pelanggan dan teknisi.")
    if t.status == StatusTiket.DIBATALKAN or t.teknisi_id is None:
        raise AppError("Chat belum tersedia untuk tiket ini.")
    if not isi.strip():
        raise AppError("Pesan tidak boleh kosong.")
    m = PesanChat(tiket_id=t.id, pengirim_id=user.id, isi=isi.strip()[:2000])
    db.add(m)
    await db.flush()
    penerima = t.teknisi_id if user.role == Role.PELANGGAN else t.pelanggan_id
    await notifikasi(db, [penerima], KategoriNotifikasi.TIKET, f"Pesan dari {user.nama}",
                     m.isi[:100], simpan=False, tiket_id=t.id)
    await db.commit()
    m = await db.get(PesanChat, m.id, populate_existing=True)
    hasil = PesanChatType.from_model(m)
    broker.publish(f"tiket:{t.id}", hasil)
    return hasil


async def pesan_baru(info: strawberry.Info, tiket_id: int) -> AsyncGenerator[PesanChatType, None]:
    """Subscription chat real-time. Kirim token di connection_params: {"Authorization": "Bearer ..."}."""
    params = info.context.get("connection_params") or {}
    auth = params.get("Authorization") or params.get("authorization")
    user = await user_dari_header(auth, get_db(info))
    if user is None:
        raise AppError("Sesi tidak valid. Silakan login kembali.")
    info.context["user"] = user
    await _get_tiket(info, tiket_id)  # cek hak akses
    async for pesan in broker.subscribe(f"tiket:{tiket_id}"):
        yield pesan
