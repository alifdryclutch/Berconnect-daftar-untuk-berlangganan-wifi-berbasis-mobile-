"""Logika bisnis langganan: tagihan, isolir, pause, berhenti, aturan H-3.

Model tagihan PRABAYAR: tagihan dengan jatuh_tempo D membayar masa aktif
[D, D + 1 bulan). Saat dilunasi, jatuh tempo pelanggan maju 1 bulan.
Aturan mengacu ke dokumen/PERBAIKAN_MOCKUP.md bagian 1.3.
"""
import logging
from dataclasses import dataclass
from datetime import date, timedelta

from sqlalchemy import and_, delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.clock import add_months, now_utc
from app.core.config import settings
from app.models import LogAktivitas, Pelanggan, Pengajuan, Tagihan, Tiket, User
from app.models.enums import (
    JenisPengajuan,
    KategoriNotifikasi,
    StatusJaringan,
    StatusPengajuan,
    StatusTagihan,
    StatusTiket,
)
from app.services.notifikasi import id_admin, notifikasi

log = logging.getLogger("uvicorn.error")

BELUM_LUNAS = (StatusTagihan.BELUM_BAYAR, StatusTagihan.DITOLAK)


def rupiah(n: int) -> str:
    return "Rp" + f"{n:,}".replace(",", ".")


# ---------------- Aturan H-3 ----------------

@dataclass
class InfoH3:
    jatuh_tempo: date | None
    batas_pengajuan: date | None
    terkunci: bool
    alasan_terkunci: str | None


def cek_h3(p: Pelanggan, hari_ini: date) -> InfoH3:
    """PRD 5.3: batas = jatuh tempo − 3 hari; lewat batas -> form dikunci."""
    if p.status_jaringan != StatusJaringan.AKTIF or p.jatuh_tempo is None:
        return InfoH3(p.jatuh_tempo, None, True,
                      "Pengajuan hanya untuk langganan berstatus Aktif.")
    if p.berhenti_pada is not None:
        return InfoH3(p.jatuh_tempo, None, True, "Langganan sudah dijadwalkan berhenti.")
    batas = p.jatuh_tempo - timedelta(days=settings.batas_pengajuan_hari)
    if hari_ini > batas:
        return InfoH3(p.jatuh_tempo, batas, True,
                      f"Batas pengajuan H-{settings.batas_pengajuan_hari} "
                      f"({batas:%d-%m-%Y}) sudah lewat.")
    return InfoH3(p.jatuh_tempo, batas, False, None)


# ---------------- Tagihan ----------------

async def _nomor_tagihan(db: AsyncSession, p: Pelanggan, jatuh_tempo: date) -> str:
    dasar = f"INV-{jatuh_tempo:%Y%m}-{p.kode.removeprefix('CUST-')}"
    nomor, i = dasar, 2
    while await db.scalar(select(Tagihan.id).where(Tagihan.nomor == nomor)):
        nomor, i = f"{dasar}-{i}", i + 1
    return nomor


async def tagihan_berjalan(db: AsyncSession, p: Pelanggan) -> Tagihan | None:
    """Tagihan untuk jatuh tempo pelanggan saat ini (jika sudah terbit)."""
    if p.jatuh_tempo is None:
        return None
    return await db.scalar(select(Tagihan).where(
        Tagihan.pelanggan_id == p.user_id, Tagihan.jatuh_tempo == p.jatuh_tempo
    ))


async def terbitkan_tagihan(db: AsyncSession, hari_ini: date) -> int:
    """#1: terbitkan tagihan H-7 untuk pelanggan AKTIF yang belum punya tagihan periode ini."""
    batas = hari_ini + timedelta(days=settings.tagihan_terbit_hari_sebelum)
    sudah_ada = select(Tagihan.id).where(
        Tagihan.pelanggan_id == Pelanggan.user_id, Tagihan.jatuh_tempo == Pelanggan.jatuh_tempo
    ).exists()
    rows = (await db.scalars(select(Pelanggan).where(
        Pelanggan.status_jaringan == StatusJaringan.AKTIF,
        Pelanggan.jatuh_tempo.is_not(None),
        Pelanggan.jatuh_tempo <= batas,
        Pelanggan.berhenti_pada.is_(None),
        ~sudah_ada,
    ))).all()
    for p in rows:
        paket = p.paket_berikutnya or p.paket
        t = Tagihan(
            nomor=await _nomor_tagihan(db, p, p.jatuh_tempo),
            pelanggan_id=p.user_id,
            paket_id=paket.id,
            periode=p.jatuh_tempo.replace(day=1),
            jumlah=paket.harga,
            jatuh_tempo=p.jatuh_tempo,
        )
        db.add(t)
        await db.flush()
        await notifikasi(
            db, [p.user_id], KategoriNotifikasi.TAGIHAN, "Tagihan baru terbit",
            f"Tagihan {t.nomor} sebesar {rupiah(t.jumlah)} jatuh tempo "
            f"{t.jatuh_tempo:%d-%m-%Y}.", tagihan_id=t.id,
        )
    return len(rows)


async def setujui_pembayaran(db: AsyncSession, t: Tagihan) -> None:
    """#4: LUNAS -> jatuh tempo maju 1 bulan, paket baru berlaku, isolir dibuka."""
    t.status = StatusTagihan.LUNAS
    t.alasan_tolak = None
    t.diverifikasi_at = now_utc()
    p = t.pelanggan
    if p.jatuh_tempo == t.jatuh_tempo:
        p.jatuh_tempo = add_months(t.jatuh_tempo)
    if p.paket_berikutnya_id is not None and t.paket_id == p.paket_berikutnya_id:
        p.paket_id, p.paket_berikutnya_id = p.paket_berikutnya_id, None
        p.paket = t.paket
    if p.status_jaringan == StatusJaringan.ISOLIR:
        p.status_jaringan = StatusJaringan.AKTIF
    await notifikasi(
        db, [p.user_id], KategoriNotifikasi.TAGIHAN, "Pembayaran diterima",
        f"Pembayaran {t.nomor} telah diverifikasi. Terima kasih!", tagihan_id=t.id,
    )


async def tolak_pembayaran(db: AsyncSession, t: Tagihan, alasan: str) -> None:
    t.status = StatusTagihan.DITOLAK
    t.alasan_tolak = alasan
    t.diverifikasi_at = now_utc()
    await notifikasi(
        db, [t.pelanggan_id], KategoriNotifikasi.TAGIHAN, "Bukti pembayaran ditolak",
        f"Bukti {t.nomor} ditolak: {alasan}. Silakan unggah ulang.", tagihan_id=t.id,
    )


# ---------------- Job harian ----------------

async def proses_isolir(db: AsyncSession, hari_ini: date) -> int:
    """#2 & #3: isolir H+1 jika belum lunas; bukti yang menunggu verifikasi diberi tenggang."""
    batas_tenggang = hari_ini - timedelta(days=settings.grace_verifikasi_hari)
    rows = (await db.scalars(
        select(Pelanggan).join(Tagihan, and_(
            Tagihan.pelanggan_id == Pelanggan.user_id,
            Tagihan.jatuh_tempo == Pelanggan.jatuh_tempo,
        )).where(
            Pelanggan.status_jaringan == StatusJaringan.AKTIF,
            Pelanggan.jatuh_tempo < hari_ini,
            (Tagihan.status.in_(BELUM_LUNAS))
            | ((Tagihan.status == StatusTagihan.MENUNGGU_VERIFIKASI)
               & (Pelanggan.jatuh_tempo < batas_tenggang)),
        )
    )).all()
    for p in rows:
        p.status_jaringan = StatusJaringan.ISOLIR
        db.add(LogAktivitas(pelanggan_id=p.user_id, aksi="ISOLIR_OTOMATIS",
                            keterangan=f"Lewat jatuh tempo {p.jatuh_tempo:%d-%m-%Y}"))
        await notifikasi(
            db, [p.user_id], KategoriNotifikasi.TAGIHAN, "Layanan diisolir",
            "Layanan internet Anda diisolir karena tagihan belum lunas. "
            "Segera lakukan pembayaran untuk mengaktifkan kembali.",
        )
    return len(rows)


async def _geser_jatuh_tempo(db: AsyncSession, p: Pelanggan, hari: int) -> None:
    lama = p.jatuh_tempo
    if lama is None:
        return
    p.jatuh_tempo = lama + timedelta(days=hari)
    t = await db.scalar(select(Tagihan).where(
        Tagihan.pelanggan_id == p.user_id, Tagihan.jatuh_tempo == lama,
        Tagihan.status != StatusTagihan.LUNAS,
    ))
    if t is not None:
        t.jatuh_tempo = p.jatuh_tempo


async def proses_pause(db: AsyncSession, hari_ini: date) -> tuple[int, int]:
    """#5: pause mulai -> status PAUSE & jatuh tempo digeser; pause selesai -> AKTIF."""
    mulai = 0
    for pg in (await db.scalars(select(Pengajuan).where(
        Pengajuan.jenis == JenisPengajuan.PAUSE,
        Pengajuan.status == StatusPengajuan.DISETUJUI,
        Pengajuan.pause_dimulai.is_(False),
        Pengajuan.tanggal_mulai <= hari_ini,
    ))).all():
        pg.pause_dimulai = True
        p = pg.pelanggan
        if p.status_jaringan != StatusJaringan.AKTIF or pg.tanggal_selesai < hari_ini:
            continue  # tidak bisa dimulai (mis. sedang isolir) -> dilewati
        durasi = (pg.tanggal_selesai - pg.tanggal_mulai).days + 1
        p.status_jaringan = StatusJaringan.PAUSE
        await _geser_jatuh_tempo(db, p, durasi)
        mulai += 1

    selesai = 0
    for p in (await db.scalars(select(Pelanggan).where(
        Pelanggan.status_jaringan == StatusJaringan.PAUSE
    ))).all():
        akhir = await db.scalar(select(func.max(Pengajuan.tanggal_selesai)).where(
            Pengajuan.pelanggan_id == p.user_id,
            Pengajuan.jenis == JenisPengajuan.PAUSE,
            Pengajuan.pause_dimulai.is_(True),
        ))
        if akhir is not None and akhir < hari_ini:
            p.status_jaringan = StatusJaringan.AKTIF
            await notifikasi(db, [p.user_id], KategoriNotifikasi.INFO, "Layanan aktif kembali",
                             "Masa pause selesai. Layanan internet Anda aktif kembali.")
            selesai += 1
    return mulai, selesai


async def proses_berhenti(db: AsyncSession, hari_ini: date) -> int:
    rows = (await db.scalars(select(Pelanggan).where(
        Pelanggan.berhenti_pada <= hari_ini,
        Pelanggan.status_jaringan != StatusJaringan.BERHENTI,
    ))).all()
    for p in rows:
        p.status_jaringan = StatusJaringan.BERHENTI
        db.add(LogAktivitas(pelanggan_id=p.user_id, aksi="BERHENTI",
                            keterangan="Pengajuan berhenti berlaku"))
    return len(rows)


async def jalankan_job_harian(db: AsyncSession, hari_ini: date) -> dict[str, int]:
    pause_mulai, pause_selesai = await proses_pause(db, hari_ini)
    hasil = {
        "pause_mulai": pause_mulai,
        "pause_selesai": pause_selesai,
        "berhenti": await proses_berhenti(db, hari_ini),
        "tagihan_terbit": await terbitkan_tagihan(db, hari_ini),
        "isolir": await proses_isolir(db, hari_ini),
    }
    await db.commit()
    log.info("Job harian %s: %s", hari_ini, hasil)
    return hasil


async def ingatkan_tiket_terlantar(db: AsyncSession) -> int:
    """#10: tiket MENUNGGU terlalu lama -> ingatkan admin untuk mengalihkan."""
    batas = now_utc() - timedelta(minutes=settings.tiket_pengingat_menit)
    rows = (await db.scalars(select(Tiket).where(
        Tiket.status == StatusTiket.MENUNGGU,
        Tiket.admin_diingatkan.is_(False),
        Tiket.created_at < batas,
    ))).all()
    admins = await id_admin(db) if rows else []
    for t in rows:
        t.admin_diingatkan = True
        await notifikasi(
            db, admins, KategoriNotifikasi.TIKET, "Tiket belum direspons",
            f"Tiket {t.nomor} belum diterima teknisi lebih dari "
            f"{settings.tiket_pengingat_menit} menit. Pertimbangkan untuk mengalihkan.",
            tiket_id=t.id,
        )
    await db.commit()
    return len(rows)


# ---------------- Persetujuan pengajuan ----------------

async def setujui_pengajuan(db: AsyncSession, pg: Pengajuan, admin: User, hari_ini: date) -> None:
    p = pg.pelanggan
    if p.status_jaringan != StatusJaringan.AKTIF:
        raise ValueError("Pelanggan tidak berstatus Aktif.")

    if pg.jenis == JenisPengajuan.GANTI_PAKET:
        # #8: berlaku periode berikutnya. Tagihan yang belum dibayar ikut diperbarui.
        p.paket_berikutnya_id = pg.paket_tujuan_id
        t = await tagihan_berjalan(db, p)
        if t is not None and t.status in BELUM_LUNAS:
            t.paket_id = pg.paket_tujuan_id
            t.jumlah = pg.paket_tujuan.harga
        pesan = f"Ganti ke paket {pg.paket_tujuan.nama} disetujui, berlaku periode berikutnya."
    elif pg.jenis == JenisPengajuan.PAUSE:
        pesan = (f"Pause {pg.tanggal_mulai:%d-%m-%Y} s.d. {pg.tanggal_selesai:%d-%m-%Y} disetujui.")
    else:
        p.berhenti_pada = p.jatuh_tempo
        await db.execute(delete(Tagihan).where(
            Tagihan.pelanggan_id == p.user_id, Tagihan.jatuh_tempo == p.jatuh_tempo,
            Tagihan.status.in_(BELUM_LUNAS),
        ))
        pesan = f"Pengajuan berhenti disetujui. Layanan berakhir {p.berhenti_pada:%d-%m-%Y}."

    pg.status = StatusPengajuan.DISETUJUI
    pg.diproses_oleh = admin.id
    pg.diproses_at = now_utc()
    await notifikasi(db, [p.user_id], KategoriNotifikasi.PENGAJUAN, "Pengajuan disetujui",
                     pesan, pengajuan_id=pg.id)
    if pg.jenis == JenisPengajuan.PAUSE:
        await db.flush()
        await proses_pause(db, hari_ini)  # langsung mulai jika tanggal mulai = hari ini
