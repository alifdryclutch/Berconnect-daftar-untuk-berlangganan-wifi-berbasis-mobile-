"""Pengajuan perubahan langganan dengan aturan H-3 — FR-06, US-08; mockup 18-21, 30."""
from datetime import date

import strawberry
from sqlalchemy import extract, func, select

from app.core.clock import now_utc, today
from app.core.config import settings
from app.gql.context import AppError, get_db, require_user
from app.gql.types import PengajuanType, StatusH3Type
from app.models import Paket, Pengajuan
from app.models.enums import (
    JenisPengajuan,
    KategoriNotifikasi,
    Role,
    StatusPengajuan,
)
from app.services import langganan
from app.services.notifikasi import id_admin, notifikasi


async def _menunggu(db, pelanggan_id: int) -> Pengajuan | None:
    return await db.scalar(select(Pengajuan).where(
        Pengajuan.pelanggan_id == pelanggan_id, Pengajuan.status == StatusPengajuan.MENUNGGU))


async def status_pengajuan(info: strawberry.Info) -> StatusH3Type:
    """Dipanggil sebelum membuka form Ganti Paket/Pause/Berhenti (mockup 18-21)."""
    user = require_user(info, Role.PELANGGAN)
    h3 = langganan.cek_h3(user.pelanggan, today())
    pg = await _menunggu(get_db(info), user.id)
    return StatusH3Type(
        hari_ini=today(), jatuh_tempo=h3.jatuh_tempo, batas_pengajuan=h3.batas_pengajuan,
        terkunci=h3.terkunci or pg is not None,
        alasan_terkunci=h3.alasan_terkunci or ("Masih ada pengajuan yang menunggu persetujuan."
                                               if pg else None),
        pengajuan_menunggu=PengajuanType.from_model(pg) if pg else None,
    )


@strawberry.input
class AjukanInput:
    jenis: JenisPengajuan
    alasan: str = ""
    paket_tujuan_id: int | None = None   # GANTI_PAKET
    tanggal_mulai: date | None = None    # PAUSE
    tanggal_selesai: date | None = None  # PAUSE
    setuju_konsekuensi: bool = False     # BERHENTI (checkbox mockup 20)


async def ajukan_perubahan(info: strawberry.Info, input: AjukanInput) -> PengajuanType:
    db = get_db(info)
    user = require_user(info, Role.PELANGGAN)
    p = user.pelanggan
    hari_ini = today()

    h3 = langganan.cek_h3(p, hari_ini)
    if h3.terkunci:
        raise AppError(h3.alasan_terkunci)
    if await _menunggu(db, p.user_id):
        raise AppError("Masih ada pengajuan yang menunggu persetujuan.")

    pg = Pengajuan(pelanggan_id=p.user_id, jenis=input.jenis, tanggal_pengajuan=hari_ini,
                   jatuh_tempo_saat_pengajuan=p.jatuh_tempo, alasan=input.alasan.strip())

    if input.jenis == JenisPengajuan.GANTI_PAKET:
        paket = await db.get(Paket, input.paket_tujuan_id) if input.paket_tujuan_id else None
        if paket is None or not paket.aktif:
            raise AppError("Pilih paket tujuan yang tersedia.")
        if paket.id == p.paket_id:
            raise AppError("Paket tujuan sama dengan paket saat ini.")
        pg.paket_tujuan_id = paket.id

    elif input.jenis == JenisPengajuan.PAUSE:
        mulai, selesai = input.tanggal_mulai, input.tanggal_selesai
        if mulai is None or selesai is None:
            raise AppError("Tanggal mulai dan selesai pause wajib diisi.")
        if mulai <= hari_ini:
            raise AppError("Tanggal mulai pause paling cepat besok.")
        durasi = (selesai - mulai).days + 1
        if not settings.pause_min_hari <= durasi <= settings.pause_maks_hari:
            raise AppError(f"Durasi pause {settings.pause_min_hari}–{settings.pause_maks_hari} hari.")
        dipakai = await db.scalar(select(func.count(Pengajuan.id)).where(
            Pengajuan.pelanggan_id == p.user_id, Pengajuan.jenis == JenisPengajuan.PAUSE,
            Pengajuan.status == StatusPengajuan.DISETUJUI,
            extract("year", Pengajuan.tanggal_mulai) == mulai.year))
        if dipakai >= settings.pause_maks_per_tahun:
            raise AppError(f"Pause maksimal {settings.pause_maks_per_tahun}× per tahun.")
        if await db.scalar(select(Pengajuan.id).where(
            Pengajuan.pelanggan_id == p.user_id, Pengajuan.jenis == JenisPengajuan.PAUSE,
            Pengajuan.status == StatusPengajuan.DISETUJUI, Pengajuan.pause_dimulai.is_(False))):
            raise AppError("Masih ada jadwal pause yang belum berjalan.")
        if not pg.alasan:
            raise AppError("Alasan pause wajib diisi.")
        pg.tanggal_mulai, pg.tanggal_selesai = mulai, selesai

    else:  # BERHENTI
        if not input.setuju_konsekuensi:
            raise AppError("Centang pernyataan memahami konsekuensi berhenti langganan.")
        if not pg.alasan:
            raise AppError("Alasan berhenti wajib diisi.")

    db.add(pg)
    await db.flush()
    await notifikasi(db, await id_admin(db), KategoriNotifikasi.PENGAJUAN, "Pengajuan baru",
                     f"{user.nama} ({p.kode}) mengajukan {input.jenis.value.replace('_', ' ').lower()}.",
                     pengajuan_id=pg.id)
    await db.commit()
    pg = await db.get(Pengajuan, pg.id, populate_existing=True)
    return PengajuanType.from_model(pg)


async def batalkan_pengajuan(info: strawberry.Info, id: int) -> bool:
    db = get_db(info)
    user = require_user(info, Role.PELANGGAN)
    pg = await db.get(Pengajuan, id)
    if pg is None or pg.pelanggan_id != user.id or pg.status != StatusPengajuan.MENUNGGU:
        raise AppError("Pengajuan tidak bisa dibatalkan.")
    await db.delete(pg)
    await db.commit()
    return True


async def pengajuan_saya(info: strawberry.Info) -> list[PengajuanType]:
    user = require_user(info, Role.PELANGGAN)
    rows = await get_db(info).scalars(
        select(Pengajuan).where(Pengajuan.pelanggan_id == user.id).order_by(Pengajuan.id.desc()))
    return [PengajuanType.from_model(x) for x in rows]


# ---------- Admin (mockup 30) ----------

async def daftar_pengajuan(
    info: strawberry.Info,
    status: StatusPengajuan | None = StatusPengajuan.MENUNGGU,
    jenis: JenisPengajuan | None = None,
) -> list[PengajuanType]:
    require_user(info, Role.ADMIN)
    q = select(Pengajuan)
    if status is not None:
        q = q.where(Pengajuan.status == status)
    if jenis is not None:
        q = q.where(Pengajuan.jenis == jenis)
    rows = await get_db(info).scalars(q.order_by(Pengajuan.created_at.desc()).limit(100))
    return [PengajuanType.from_model(x) for x in rows]


async def _pengajuan_menunggu(info: strawberry.Info, id: int) -> Pengajuan:
    pg = await get_db(info).get(Pengajuan, id)
    if pg is None or pg.status != StatusPengajuan.MENUNGGU:
        raise AppError("Pengajuan tidak ditemukan atau sudah diproses.")
    return pg


async def setujui_pengajuan(info: strawberry.Info, id: int) -> PengajuanType:
    admin = require_user(info, Role.ADMIN)
    db = get_db(info)
    pg = await _pengajuan_menunggu(info, id)
    try:
        await langganan.setujui_pengajuan(db, pg, admin, today())
    except ValueError as e:
        raise AppError(str(e))
    await db.commit()
    pg = await db.get(Pengajuan, pg.id, populate_existing=True)
    return PengajuanType.from_model(pg)


async def tolak_pengajuan(info: strawberry.Info, id: int, alasan: str) -> PengajuanType:
    admin = require_user(info, Role.ADMIN)
    if not alasan.strip():
        raise AppError("Alasan penolakan wajib diisi.")
    db = get_db(info)
    pg = await _pengajuan_menunggu(info, id)
    pg.status = StatusPengajuan.DITOLAK
    pg.alasan_tolak = alasan.strip()
    pg.diproses_oleh, pg.diproses_at = admin.id, now_utc()
    await notifikasi(db, [pg.pelanggan_id], KategoriNotifikasi.PENGAJUAN, "Pengajuan ditolak",
                     f"Alasan: {pg.alasan_tolak}", pengajuan_id=pg.id)
    await db.commit()
    return PengajuanType.from_model(pg)

