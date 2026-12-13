"""Dashboard Admin — PRD 6.3, FR-07, US-09; mockup 07, 27-33 + layar baru hasil review."""
from datetime import date

import strawberry
from sqlalchemy import case, extract, func, select

from app.core.clock import add_months, today
from app.core.security import hash_password
from app.gql.auth import _cek_koordinat, _cek_rt_rw, _normalisasi_email, _normalisasi_wa, _wajib
from app.gql.context import AppError, get_db, require_user
from app.gql.tiket import TERBUKA, _nomor_tiket, _teknisi_aktif
from app.gql.types import (
    PaketType,
    PelangganDetailType,
    TeknisiType,
    TiketType,
    UserType,
)
from app.models import LogAktivitas, Paket, Pelanggan, Pengajuan, Tagihan, Teknisi, Tiket, User
from app.models.enums import (
    JenisTiket,
    KategoriNotifikasi,
    Role,
    StatusJaringan,
    StatusPengajuan,
    StatusTagihan,
    StatusTeknisi,
    StatusTiket,
)
from app.services.notifikasi import notifikasi


async def _pelanggan(info: strawberry.Info, pelanggan_id: int) -> Pelanggan:
    p = await get_db(info).get(Pelanggan, pelanggan_id)
    if p is None:
        raise AppError("Pelanggan tidak ditemukan.")
    return p


def _log(info: strawberry.Info, aksi: str, pelanggan_id: int | None, keterangan: str) -> None:
    get_db(info).add(LogAktivitas(user_id=info.context["user"].id, pelanggan_id=pelanggan_id,
                                  aksi=aksi, keterangan=keterangan))


# ---------------- KPI & laporan ----------------

@strawberry.type
class RingkasanAdmin:
    total_pelanggan: int
    aktif: int
    lunas: int
    isolir: int
    pause: int
    menunggu_pemasangan: int
    pending_verifikasi: int
    belum_bayar: int
    pengajuan_menunggu: int
    tiket_terbuka: int


async def ringkasan_admin(info: strawberry.Info) -> RingkasanAdmin:
    """Metrik monitoring (PRD 6.3.1, mockup 27)."""
    require_user(info, Role.ADMIN)
    db = get_db(info)
    per_status = dict((await db.execute(
        select(Pelanggan.status_jaringan, func.count()).group_by(Pelanggan.status_jaringan)
    )).all())
    per_tagihan = dict((await db.execute(
        select(Tagihan.status, func.count()).group_by(Tagihan.status)
    )).all())
    belum_lunas_berjalan = select(Tagihan.id).where(
        Tagihan.pelanggan_id == Pelanggan.user_id, Tagihan.jatuh_tempo == Pelanggan.jatuh_tempo,
        Tagihan.status != StatusTagihan.LUNAS,
    ).exists()
    lunas = await db.scalar(select(func.count()).select_from(Pelanggan).where(
        Pelanggan.status_jaringan == StatusJaringan.AKTIF, ~belum_lunas_berjalan))
    return RingkasanAdmin(
        total_pelanggan=sum(v for k, v in per_status.items() if k != StatusJaringan.BERHENTI),
        aktif=per_status.get(StatusJaringan.AKTIF, 0),
        lunas=lunas or 0,
        isolir=per_status.get(StatusJaringan.ISOLIR, 0),
        pause=per_status.get(StatusJaringan.PAUSE, 0),
        menunggu_pemasangan=per_status.get(StatusJaringan.MENUNGGU_PEMASANGAN, 0),
        pending_verifikasi=per_tagihan.get(StatusTagihan.MENUNGGU_VERIFIKASI, 0),
        belum_bayar=per_tagihan.get(StatusTagihan.BELUM_BAYAR, 0)
        + per_tagihan.get(StatusTagihan.DITOLAK, 0),
        pengajuan_menunggu=await db.scalar(select(func.count(Pengajuan.id)).where(
            Pengajuan.status == StatusPengajuan.MENUNGGU)) or 0,
        tiket_terbuka=await db.scalar(select(func.count(Tiket.id)).where(
            Tiket.status.in_(TERBUKA))) or 0,
    )


@strawberry.type
class LaporanBulanan:
    bulan: int
    jumlah_tagihan: int
    total_ditagih: int
    total_lunas: int
    total_menunggu_verifikasi: int
    total_tunggakan: int


@strawberry.type
class LaporanKeuangan:
    tahun: int
    bulanan: list[LaporanBulanan]
    total_ditagih: int
    total_lunas: int
    total_tunggakan: int


async def laporan_keuangan(info: strawberry.Info, tahun: int | None = None) -> LaporanKeuangan:
    """Use case BRD 'Melihat Laporan Keuangan' — per bulan periode tagihan."""
    require_user(info, Role.ADMIN)
    tahun = tahun or today().year

    def jumlah_jika(kondisi):
        return func.coalesce(func.sum(case((kondisi, Tagihan.jumlah), else_=0)), 0)

    bulan = extract("month", Tagihan.periode)
    rows = (await get_db(info).execute(
        select(
            bulan, func.count(Tagihan.id), func.coalesce(func.sum(Tagihan.jumlah), 0),
            jumlah_jika(Tagihan.status == StatusTagihan.LUNAS),
            jumlah_jika(Tagihan.status == StatusTagihan.MENUNGGU_VERIFIKASI),
            jumlah_jika((Tagihan.status != StatusTagihan.LUNAS) & (Tagihan.jatuh_tempo < today())),
        ).where(extract("year", Tagihan.periode) == tahun).group_by(bulan).order_by(bulan)
    )).all()
    data = [LaporanBulanan(bulan=int(r[0]), jumlah_tagihan=r[1], total_ditagih=int(r[2]),
                           total_lunas=int(r[3]), total_menunggu_verifikasi=int(r[4]),
                           total_tunggakan=int(r[5])) for r in rows]
    return LaporanKeuangan(
        tahun=tahun, bulanan=data,
        total_ditagih=sum(x.total_ditagih for x in data),
        total_lunas=sum(x.total_lunas for x in data),
        total_tunggakan=sum(x.total_tunggakan for x in data),
    )


# ---------------- Pelanggan: aktivasi, edit, status ----------------

async def pelanggan_detail(info: strawberry.Info, pelanggan_id: int) -> PelangganDetailType:
    require_user(info, Role.ADMIN, Role.TEKNISI)
    return PelangganDetailType.from_model(await _pelanggan(info, pelanggan_id))


async def tugaskan_pemasangan(info: strawberry.Info, pelanggan_id: int, teknisi_id: int) -> TiketType:
    """Alur aktivasi langkah 2: admin menugaskan teknisi untuk pemasangan."""
    require_user(info, Role.ADMIN)
    db = get_db(info)
    p = await _pelanggan(info, pelanggan_id)
    if p.status_jaringan != StatusJaringan.MENUNGGU_PEMASANGAN:
        raise AppError("Pelanggan ini tidak sedang menunggu pemasangan.")
    if await db.scalar(select(Tiket.id).where(
        Tiket.pelanggan_id == p.user_id, Tiket.jenis == JenisTiket.PEMASANGAN,
        Tiket.status.in_(TERBUKA))):
        raise AppError("Pemasangan untuk pelanggan ini sudah ditugaskan. Gunakan Alihkan Tiket.")
    tk = await _teknisi_aktif(db, teknisi_id)
    t = Tiket(nomor=await _nomor_tiket(db), jenis=JenisTiket.PEMASANGAN, pelanggan_id=p.user_id,
              teknisi_id=tk.user_id, deskripsi=f"Pemasangan baru paket {p.paket.nama}")
    db.add(t)
    await db.flush()
    await notifikasi(db, [tk.user_id], KategoriNotifikasi.TIKET, "Tugas pemasangan baru",
                     f"{t.nomor}: {p.user.nama}, {p.alamat_jalan}", tiket_id=t.id)
    await db.commit()
    t = await db.get(Tiket, t.id, populate_existing=True)
    return TiketType.from_model(t)


async def aktivasi_pelanggan(
    info: strawberry.Info, pelanggan_id: int, jatuh_tempo_pertama: date | None = None
) -> PelangganDetailType:
    """Alur aktivasi langkah terakhir. Bulan pertama dianggap dibayar saat pemasangan."""
    require_user(info, Role.ADMIN)
    db = get_db(info)
    p = await _pelanggan(info, pelanggan_id)
    if p.status_jaringan != StatusJaringan.MENUNGGU_PEMASANGAN:
        raise AppError("Pelanggan ini sudah diaktivasi.")
    if not (p.odp and p.port and p.router):
        raise AppError("Pemasangan belum selesai: data ODP/Port/Router belum diisi teknisi.")
    jt = jatuh_tempo_pertama or add_months(today())
    if jt <= today():
        raise AppError("Jatuh tempo pertama harus setelah hari ini.")
    p.status_jaringan = StatusJaringan.AKTIF
    p.jatuh_tempo = jt
    _log(info, "AKTIVASI", p.user_id, f"Jatuh tempo pertama {jt:%d-%m-%Y}")
    await notifikasi(db, [p.user_id], KategoriNotifikasi.INFO, "Layanan aktif",
                     f"Selamat! Layanan {p.paket.nama} sudah aktif. "
                     f"Jatuh tempo berikutnya {jt:%d-%m-%Y}.")
    await db.commit()
    return PelangganDetailType.from_model(p)


@strawberry.input
class AdminUpdatePelangganInput:
    nama: str | None = None
    no_wa: str | None = None
    alamat_jalan: str | None = None
    rt: str | None = None
    rw: str | None = None
    kelurahan: str | None = None
    patokan: str | None = None
    latitude: float | None = None
    longitude: float | None = None
    odp: str | None = None
    port: int | None = None
    router: str | None = None
    serial_number: str | None = None
    paket_id: int | None = None


async def admin_update_pelanggan(
    info: strawberry.Info, pelanggan_id: int, input: AdminUpdatePelangganInput
) -> PelangganDetailType:
    """Mockup 29 + data teknis (router/SN) yang sebelumnya tidak punya form."""
    require_user(info, Role.ADMIN)
    db = get_db(info)
    p = await _pelanggan(info, pelanggan_id)
    if input.nama is not None:
        p.user.nama = _wajib(input.nama, "Nama")
    if input.no_wa is not None:
        p.user.no_wa = _normalisasi_wa(input.no_wa)
    if input.alamat_jalan is not None:
        p.alamat_jalan = _wajib(input.alamat_jalan, "Alamat")
    if input.rt is not None or input.rw is not None:
        p.rt, p.rw = _cek_rt_rw(input.rt or p.rt, input.rw or p.rw)
    if input.kelurahan is not None:
        p.kelurahan = _wajib(input.kelurahan, "Kelurahan")
    if input.patokan is not None:
        p.patokan = _wajib(input.patokan, "Patokan")
    if input.latitude is not None or input.longitude is not None:
        _cek_koordinat(input.latitude, input.longitude)
        p.latitude, p.longitude = input.latitude, input.longitude
    for f in ("odp", "router", "serial_number"):
        v = getattr(input, f)
        if v is not None:
            setattr(p, f, v.strip() or None)
    if input.port is not None:
        p.port = input.port
    if input.paket_id is not None and input.paket_id != p.paket_id:
        paket = await db.get(Paket, input.paket_id)
        if paket is None:
            raise AppError("Paket tidak ditemukan.")
        p.paket_id, p.paket = paket.id, paket
        _log(info, "UBAH_PAKET", p.user_id, f"Diubah admin ke {paket.nama}")
    await db.commit()
    return PelangganDetailType.from_model(p)


async def ubah_status_jaringan(
    info: strawberry.Info, pelanggan_id: int, status: StatusJaringan, alasan: str
) -> PelangganDetailType:
    """Isolir/Aktifkan/Berhentikan manual. Alasan wajib & dicatat (aturan #9)."""
    require_user(info, Role.ADMIN)
    db = get_db(info)
    p = await _pelanggan(info, pelanggan_id)
    if not alasan.strip():
        raise AppError("Alasan wajib diisi.")
    sah = {
        StatusJaringan.ISOLIR: {StatusJaringan.AKTIF},
        StatusJaringan.AKTIF: {StatusJaringan.ISOLIR, StatusJaringan.PAUSE},
        StatusJaringan.BERHENTI: {StatusJaringan.AKTIF, StatusJaringan.ISOLIR, StatusJaringan.PAUSE},
    }
    if status not in sah or p.status_jaringan not in sah[status]:
        raise AppError(f"Tidak bisa mengubah status dari {p.status_jaringan.value} "
                       f"ke {status.value}. Pelanggan baru diaktifkan lewat Aktivasi.")
    lama = p.status_jaringan
    p.status_jaringan = status
    _log(info, f"MANUAL_{status.value}", p.user_id, f"{lama.value} -> {status.value}: {alasan.strip()}")
    judul = {StatusJaringan.ISOLIR: "Layanan diisolir", StatusJaringan.AKTIF: "Layanan aktif",
             StatusJaringan.BERHENTI: "Langganan dihentikan"}[status]
    await notifikasi(db, [p.user_id], KategoriNotifikasi.INFO, judul, alasan.strip())
    await db.commit()
    return PelangganDetailType.from_model(p)


@strawberry.type(name="LogAktivitas")
class LogAktivitasType:
    aksi: str
    keterangan: str
    oleh: str | None
    created_at: str


async def log_pelanggan(info: strawberry.Info, pelanggan_id: int) -> list[LogAktivitasType]:
    require_user(info, Role.ADMIN)
    rows = (await get_db(info).execute(
        select(LogAktivitas, User.nama).outerjoin(User, User.id == LogAktivitas.user_id)
        .where(LogAktivitas.pelanggan_id == pelanggan_id).order_by(LogAktivitas.id.desc())
    )).all()
    return [LogAktivitasType(aksi=l.aksi, keterangan=l.keterangan, oleh=nama,
                             created_at=l.created_at.isoformat()) for l, nama in rows]


# ---------------- Tiket (mockup 32) ----------------

async def semua_tiket(
    info: strawberry.Info, status: StatusTiket | None = None, jenis: JenisTiket | None = None,
    tanpa_teknisi: bool = False,
) -> list[TiketType]:
    require_user(info, Role.ADMIN)
    q = select(Tiket)
    if status is not None:
        q = q.where(Tiket.status == status)
    if jenis is not None:
        q = q.where(Tiket.jenis == jenis)
    if tanpa_teknisi:
        q = q.where(Tiket.teknisi_id.is_(None), Tiket.status.in_(TERBUKA))
    rows = await get_db(info).scalars(q.order_by(Tiket.created_at.desc()).limit(100))
    return [TiketType.from_model(t) for t in rows]


async def alihkan_tiket(info: strawberry.Info, id: int, teknisi_id: int) -> TiketType:
    """'Perbarui Penugasan' — tiket kembali MENUNGGU untuk diterima teknisi baru."""
    require_user(info, Role.ADMIN)
    db = get_db(info)
    t = await db.get(Tiket, id)
    if t is None or t.status not in TERBUKA:
        raise AppError("Hanya tiket yang masih berjalan yang bisa dialihkan.")
    tk = await _teknisi_aktif(db, teknisi_id)
    t.teknisi_id, t.status = tk.user_id, StatusTiket.MENUNGGU
    t.diterima_at, t.admin_diingatkan = None, False
    await notifikasi(db, [tk.user_id], KategoriNotifikasi.TIKET, "Tiket dialihkan ke Anda",
                     f"{t.nomor}: {t.deskripsi[:80]}", tiket_id=t.id)
    await db.commit()
    t = await db.get(Tiket, t.id, populate_existing=True)
    return TiketType.from_model(t)


# ---------------- Kelola teknisi & akun ----------------

@strawberry.type(name="TeknisiAdmin")
class TeknisiAdminType:
    teknisi: TeknisiType
    email: str
    aktif: bool
    tiket_terbuka: int


async def daftar_teknisi(
    info: strawberry.Info, cari: str | None = None, status: StatusTeknisi | None = None
) -> list[TeknisiAdminType]:
    require_user(info, Role.ADMIN)
    db = get_db(info)
    terbuka = (select(func.count(Tiket.id)).where(
        Tiket.teknisi_id == Teknisi.user_id, Tiket.status.in_(TERBUKA)).scalar_subquery())
    q = select(Teknisi, terbuka).join(User)
    if cari:
        k = f"%{cari.strip()}%"
        q = q.where(User.nama.ilike(k) | Teknisi.sektor.ilike(k))
    if status is not None:
        q = q.where(Teknisi.status == status)
    rows = (await db.execute(q.order_by(User.nama))).all()
    return [TeknisiAdminType(teknisi=TeknisiType.from_model(t), email=t.user.email,
                             aktif=t.user.is_active, tiket_terbuka=n) for t, n in rows]


@strawberry.input
class AkunBaruInput:
    nama: str
    email: str
    no_wa: str
    password: str
    sektor: str | None = None  # wajib untuk teknisi


async def _buat_akun(info: strawberry.Info, input: AkunBaruInput, role: Role) -> User:
    db = get_db(info)
    email = _normalisasi_email(input.email)
    if await db.scalar(select(User.id).where(func.lower(User.email) == email)):
        raise AppError("Email sudah terdaftar.")
    if len(input.password) < 8:
        raise AppError("Password minimal 8 karakter.")
    u = User(email=email, password_hash=hash_password(input.password),
             nama=_wajib(input.nama, "Nama"), no_wa=_normalisasi_wa(input.no_wa), role=role)
    if role == Role.TEKNISI:
        u.teknisi = Teknisi(sektor=_wajib(input.sektor or "", "Sektor"))
    db.add(u)
    await db.commit()
    return await db.scalar(select(User).where(User.id == u.id)
                           .execution_options(populate_existing=True))


async def tambah_teknisi(info: strawberry.Info, input: AkunBaruInput) -> UserType:
    require_user(info, Role.ADMIN)
    return UserType.from_model(await _buat_akun(info, input, Role.TEKNISI))


async def tambah_admin(info: strawberry.Info, input: AkunBaruInput) -> UserType:
    require_user(info, Role.ADMIN)
    return UserType.from_model(await _buat_akun(info, input, Role.ADMIN))


async def daftar_admin(info: strawberry.Info) -> list[UserType]:
    require_user(info, Role.ADMIN)
    rows = await get_db(info).scalars(select(User).where(User.role == Role.ADMIN).order_by(User.nama))
    return [UserType.from_model(u) for u in rows]


async def ubah_teknisi(
    info: strawberry.Info, user_id: int, sektor: str | None = None, nama: str | None = None,
    no_wa: str | None = None,
) -> TeknisiType:
    require_user(info, Role.ADMIN)
    db = get_db(info)
    tk = await db.get(Teknisi, user_id)
    if tk is None:
        raise AppError("Teknisi tidak ditemukan.")
    if sektor is not None:
        tk.sektor = _wajib(sektor, "Sektor")
    if nama is not None:
        tk.user.nama = _wajib(nama, "Nama")
    if no_wa is not None:
        tk.user.no_wa = _normalisasi_wa(no_wa)
    await db.commit()
    return TeknisiType.from_model(tk)


async def ubah_status_akun(info: strawberry.Info, user_id: int, aktif: bool) -> UserType:
    """Nonaktifkan/aktifkan akun teknisi/admin. Akun nonaktif langsung tidak bisa login."""
    admin = require_user(info, Role.ADMIN)
    db = get_db(info)
    u = await db.get(User, user_id)
    if u is None:
        raise AppError("Akun tidak ditemukan.")
    if u.id == admin.id:
        raise AppError("Tidak bisa menonaktifkan akun sendiri.")
    u.is_active = aktif
    if not aktif:
        u.token_version += 1
        if u.teknisi:
            u.teknisi.status = StatusTeknisi.OFFLINE
    await db.commit()
    return UserType.from_model(u)


# ---------------- Kelola paket (use case BRD) ----------------

async def semua_paket(info: strawberry.Info) -> list[PaketType]:
    require_user(info, Role.ADMIN)
    rows = await get_db(info).scalars(select(Paket).order_by(Paket.harga))
    return [PaketType.from_model(p) for p in rows]


@strawberry.input
class PaketInput:
    nama: str
    kecepatan_mbps: int
    harga: int
    aktif: bool = True


async def simpan_paket(info: strawberry.Info, input: PaketInput, id: int | None = None) -> PaketType:
    """Tambah paket (tanpa id) atau ubah paket (dengan id). Harga baru berlaku di tagihan berikutnya."""
    require_user(info, Role.ADMIN)
    db = get_db(info)
    if input.kecepatan_mbps <= 0 or input.harga <= 0:
        raise AppError("Kecepatan dan harga harus lebih dari 0.")
    if id is None:
        p = Paket()
        db.add(p)
    else:
        p = await db.get(Paket, id)
        if p is None:
            raise AppError("Paket tidak ditemukan.")
    p.nama, p.kecepatan_mbps = _wajib(input.nama, "Nama paket"), input.kecepatan_mbps
    p.harga, p.aktif = input.harga, input.aktif
    await db.commit()
    return PaketType.from_model(p)
