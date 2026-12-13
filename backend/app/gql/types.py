from datetime import date, datetime

import strawberry
from sqlalchemy import func, select

from app.core.clock import today
from app.core.config import settings
from app.models import (
    Banner,
    Broadcast,
    Notifikasi,
    Paket,
    Pelanggan,
    Pengajuan,
    Pengaturan,
    PesanChat,
    Tagihan,
    Teknisi,
    Tiket,
    TiketMaterial,
    User,
)
from app.models.enums import (
    JenisKendala,
    JenisPengajuan,
    JenisTiket,
    KategoriNotifikasi,
    Role,
    StatusJaringan,
    StatusPengajuan,
    StatusTagihan,
    StatusTeknisi,
    StatusTiket,
    StatusVerifikasiLokasi,
)


def _db(info: strawberry.Info):
    return info.context["session"]


def _role(info: strawberry.Info) -> Role | None:
    user = info.context.get("user")
    return user.role if user else None


# ---------------- Paket ----------------

@strawberry.type(name="Paket")
class PaketType:
    id: int
    nama: str
    kecepatan_mbps: int
    harga: int
    aktif: bool

    @classmethod
    def from_model(cls, m: Paket) -> "PaketType":
        return cls(id=m.id, nama=m.nama, kecepatan_mbps=m.kecepatan_mbps,
                   harga=m.harga, aktif=m.aktif)


# ---------------- Pelanggan ----------------

@strawberry.type(name="Pelanggan")
class PelangganType:
    user_id: int
    kode: str
    alamat_jalan: str
    rt: str
    rw: str
    kelurahan: str
    patokan: str
    latitude: float | None
    longitude: float | None
    status_verifikasi_lokasi: StatusVerifikasiLokasi
    odp: str | None
    port: int | None
    router: str | None
    serial_number: str | None
    paket: PaketType
    paket_berikutnya: PaketType | None
    status_jaringan: StatusJaringan
    jatuh_tempo: date | None
    berhenti_pada: date | None

    @strawberry.field(description="Sisa hari menuju jatuh tempo (PRD 5.3). Null jika belum aktif.")
    def sisa_hari(self) -> int | None:
        if self.jatuh_tempo is None:
            return None
        return (self.jatuh_tempo - today()).days

    @classmethod
    def from_model(cls, m: Pelanggan) -> "PelangganType":
        return cls(
            user_id=m.user_id, kode=m.kode, alamat_jalan=m.alamat_jalan, rt=m.rt, rw=m.rw,
            kelurahan=m.kelurahan, patokan=m.patokan, latitude=m.latitude,
            longitude=m.longitude, status_verifikasi_lokasi=m.status_verifikasi_lokasi,
            odp=m.odp, port=m.port, router=m.router, serial_number=m.serial_number,
            paket=PaketType.from_model(m.paket),
            paket_berikutnya=PaketType.from_model(m.paket_berikutnya) if m.paket_berikutnya else None,
            status_jaringan=m.status_jaringan, jatuh_tempo=m.jatuh_tempo,
            berhenti_pada=m.berhenti_pada,
        )


@strawberry.type(name="PelangganRingkas")
class PelangganRingkasType:
    user_id: int
    kode: str
    nama: str
    no_wa: str | None
    alamat: str
    patokan: str
    latitude: float | None
    longitude: float | None
    odp: str | None
    port: int | None
    status_jaringan: StatusJaringan

    @classmethod
    def from_model(cls, p: Pelanggan) -> "PelangganRingkasType":
        return cls(
            user_id=p.user_id, kode=p.kode, nama=p.user.nama, no_wa=p.user.no_wa,
            alamat=f"{p.alamat_jalan}, RT {p.rt}/RW {p.rw}, {p.kelurahan}",
            patokan=p.patokan, latitude=p.latitude, longitude=p.longitude,
            odp=p.odp, port=p.port, status_jaringan=p.status_jaringan,
        )


# ---------------- Teknisi & User ----------------

@strawberry.type(name="Teknisi")
class TeknisiType:
    user_id: int
    nama: str
    no_wa: str | None
    sektor: str
    status: StatusTeknisi
    rating: float

    @classmethod
    def from_model(cls, m: Teknisi) -> "TeknisiType":
        return cls(user_id=m.user_id, nama=m.user.nama, no_wa=m.user.no_wa,
                   sektor=m.sektor, status=m.status, rating=round(m.rating, 1))


@strawberry.type(name="User")
class UserType:
    id: int
    email: str
    nama: str
    no_wa: str | None
    role: Role
    aktif: bool
    pelanggan: PelangganType | None
    teknisi: TeknisiType | None

    @classmethod
    def from_model(cls, m: User) -> "UserType":
        return cls(
            id=m.id, email=m.email, nama=m.nama, no_wa=m.no_wa, role=m.role, aktif=m.is_active,
            pelanggan=PelangganType.from_model(m.pelanggan) if m.pelanggan else None,
            teknisi=TeknisiType.from_model(m.teknisi) if m.teknisi else None,
        )


@strawberry.type
class AuthPayload:
    token: str
    user: UserType


# ---------------- Tagihan ----------------

@strawberry.type(name="Tagihan")
class TagihanType:
    id: int
    nomor: str
    periode: date
    jumlah: int
    jatuh_tempo: date
    status: StatusTagihan
    bukti_url: str | None
    alasan_tolak: str | None
    diunggah_at: datetime | None
    diverifikasi_at: datetime | None
    paket: PaketType
    pelanggan: PelangganRingkasType

    @strawberry.field
    def sisa_hari(self) -> int:
        return (self.jatuh_tempo - today()).days

    @classmethod
    def from_model(cls, m: Tagihan) -> "TagihanType":
        return cls(
            id=m.id, nomor=m.nomor, periode=m.periode, jumlah=m.jumlah,
            jatuh_tempo=m.jatuh_tempo, status=m.status, bukti_url=m.bukti_url,
            alasan_tolak=m.alasan_tolak, diunggah_at=m.diunggah_at,
            diverifikasi_at=m.diverifikasi_at, paket=PaketType.from_model(m.paket),
            pelanggan=PelangganRingkasType.from_model(m.pelanggan),
        )


@strawberry.type
class RekeningInfo:
    bank: str
    nomor: str
    atas_nama: str


# ---------------- Tiket ----------------

@strawberry.type(name="Material")
class MaterialType:
    nama: str
    jumlah: float
    satuan: str

    @classmethod
    def from_model(cls, m: TiketMaterial) -> "MaterialType":
        return cls(nama=m.nama, jumlah=m.jumlah, satuan=m.satuan)


@strawberry.type(name="Tiket")
class TiketType:
    id: int
    nomor: str
    jenis: JenisTiket
    jenis_kendala: JenisKendala | None
    deskripsi: str
    status: StatusTiket
    pelanggan: PelangganRingkasType
    teknisi: TeknisiType | None
    jenis_tindakan: str | None
    catatan_perbaikan: str | None
    foto_redaman_url: str | None
    foto_perangkat_url: str | None
    material: list[MaterialType]
    rating: int | None
    ulasan: str | None
    created_at: datetime
    diterima_at: datetime | None
    selesai_at: datetime | None

    @strawberry.field(description="Batas waktu teknisi boleh mengedit laporan (null jika belum selesai).")
    def bisa_diubah_sampai(self) -> datetime | None:
        if self.status != StatusTiket.SELESAI or self.selesai_at is None:
            return None
        from datetime import timedelta
        return self.selesai_at + timedelta(hours=settings.laporan_edit_jam)

    @strawberry.field(description="Durasi pengerjaan dalam menit (diterima -> selesai/sekarang).")
    def durasi_menit(self) -> int | None:
        if self.diterima_at is None:
            return None
        from app.core.clock import now_utc
        akhir = self.selesai_at or now_utc()
        return int((akhir - self.diterima_at).total_seconds() // 60)

    @classmethod
    def from_model(cls, m: Tiket) -> "TiketType":
        return cls(
            id=m.id, nomor=m.nomor, jenis=m.jenis, jenis_kendala=m.jenis_kendala,
            deskripsi=m.deskripsi, status=m.status,
            pelanggan=PelangganRingkasType.from_model(m.pelanggan),
            teknisi=TeknisiType.from_model(m.teknisi.teknisi) if m.teknisi and m.teknisi.teknisi else None,
            jenis_tindakan=m.jenis_tindakan, catatan_perbaikan=m.catatan_perbaikan,
            foto_redaman_url=m.foto_redaman_url, foto_perangkat_url=m.foto_perangkat_url,
            material=[MaterialType.from_model(x) for x in m.material],
            rating=m.rating, ulasan=m.ulasan, created_at=m.created_at,
            diterima_at=m.diterima_at, selesai_at=m.selesai_at,
        )


@strawberry.type(name="PesanChat")
class PesanChatType:
    id: int
    tiket_id: int
    pengirim_id: int
    nama_pengirim: str
    role_pengirim: Role
    isi: str
    created_at: datetime

    @classmethod
    def from_model(cls, m: PesanChat) -> "PesanChatType":
        return cls(id=m.id, tiket_id=m.tiket_id, pengirim_id=m.pengirim_id,
                   nama_pengirim=m.pengirim.nama, role_pengirim=m.pengirim.role,
                   isi=m.isi, created_at=m.created_at)


# ---------------- Detail pelanggan (pencarian Admin/Teknisi) ----------------

@strawberry.type(name="PelangganDetail")
class PelangganDetailType:
    email: str
    nama: str
    no_wa: str | None
    data: PelangganType

    @strawberry.field(description="Riwayat tiket perbaikan & pemasangan (Admin/Teknisi).")
    async def riwayat_perbaikan(self, info: strawberry.Info) -> list[TiketType]:
        rows = await _db(info).scalars(
            select(Tiket).where(Tiket.pelanggan_id == self.data.user_id)
            .order_by(Tiket.created_at.desc()).limit(20)
        )
        return [TiketType.from_model(t) for t in rows]

    @strawberry.field(description="Tagihan periode berjalan. Khusus Admin.")
    async def tagihan_berjalan(self, info: strawberry.Info) -> TagihanType | None:
        if _role(info) != Role.ADMIN or self.data.jatuh_tempo is None:
            return None
        t = await _db(info).scalar(select(Tagihan).where(
            Tagihan.pelanggan_id == self.data.user_id,
            Tagihan.jatuh_tempo == self.data.jatuh_tempo,
        ))
        return TagihanType.from_model(t) if t else None

    @strawberry.field(description="Riwayat tagihan. Khusus Admin.")
    async def riwayat_tagihan(self, info: strawberry.Info) -> list[TagihanType]:
        if _role(info) != Role.ADMIN:
            return []
        rows = await _db(info).scalars(
            select(Tagihan).where(Tagihan.pelanggan_id == self.data.user_id)
            .order_by(Tagihan.jatuh_tempo.desc())
        )
        return [TagihanType.from_model(t) for t in rows]

    @classmethod
    def from_model(cls, p: Pelanggan) -> "PelangganDetailType":
        return cls(email=p.user.email, nama=p.user.nama, no_wa=p.user.no_wa,
                   data=PelangganType.from_model(p))


# ---------------- Pengajuan H-3 ----------------

@strawberry.type(name="Pengajuan")
class PengajuanType:
    id: int
    jenis: JenisPengajuan
    status: StatusPengajuan
    pelanggan: PelangganRingkasType
    paket_saat_ini: PaketType
    paket_tujuan: PaketType | None
    tanggal_pengajuan: date
    jatuh_tempo_saat_pengajuan: date
    tanggal_mulai: date | None
    tanggal_selesai: date | None
    alasan: str
    alasan_tolak: str | None
    diproses_at: datetime | None

    @strawberry.field
    def batas_h3(self) -> date:
        from datetime import timedelta
        return self.jatuh_tempo_saat_pengajuan - timedelta(days=settings.batas_pengajuan_hari)

    @strawberry.field(description="True jika diajukan sebelum/tepat batas H-3.")
    def valid_h3(self) -> bool:
        return self.tanggal_pengajuan <= self.batas_h3()

    @classmethod
    def from_model(cls, m: Pengajuan) -> "PengajuanType":
        return cls(
            id=m.id, jenis=m.jenis, status=m.status,
            pelanggan=PelangganRingkasType.from_model(m.pelanggan),
            paket_saat_ini=PaketType.from_model(m.pelanggan.paket),
            paket_tujuan=PaketType.from_model(m.paket_tujuan) if m.paket_tujuan else None,
            tanggal_pengajuan=m.tanggal_pengajuan,
            jatuh_tempo_saat_pengajuan=m.jatuh_tempo_saat_pengajuan,
            tanggal_mulai=m.tanggal_mulai, tanggal_selesai=m.tanggal_selesai,
            alasan=m.alasan, alasan_tolak=m.alasan_tolak, diproses_at=m.diproses_at,
        )


@strawberry.type(name="StatusH3")
class StatusH3Type:
    hari_ini: date
    jatuh_tempo: date | None
    batas_pengajuan: date | None
    terkunci: bool
    alasan_terkunci: str | None
    pengajuan_menunggu: PengajuanType | None


# ---------------- Konten & notifikasi ----------------

@strawberry.type(name="Banner")
class BannerType:
    id: int
    judul: str
    deskripsi: str
    gambar_url: str | None
    aktif: bool
    urutan: int

    @classmethod
    def from_model(cls, m: Banner) -> "BannerType":
        return cls(id=m.id, judul=m.judul, deskripsi=m.deskripsi, gambar_url=m.gambar_url,
                   aktif=m.aktif, urutan=m.urutan)


@strawberry.type(name="Broadcast")
class BroadcastType:
    id: int
    judul: str
    isi: str
    kategori: KategoriNotifikasi
    target_odp: str | None
    jadwal_mulai: datetime | None
    jadwal_selesai: datetime | None
    jumlah_penerima: int
    created_at: datetime

    @classmethod
    def from_model(cls, m: Broadcast) -> "BroadcastType":
        return cls(id=m.id, judul=m.judul, isi=m.isi, kategori=m.kategori,
                   target_odp=m.target_odp, jadwal_mulai=m.jadwal_mulai,
                   jadwal_selesai=m.jadwal_selesai, jumlah_penerima=m.jumlah_penerima,
                   created_at=m.created_at)


@strawberry.type(name="Notifikasi")
class NotifikasiType:
    id: int
    kategori: KategoriNotifikasi
    judul: str
    isi: str
    dibaca: bool
    tiket_id: int | None
    tagihan_id: int | None
    pengajuan_id: int | None
    broadcast: BroadcastType | None
    created_at: datetime



@strawberry.type(description="Notifikasi real-time (dikirim lewat subscription notifikasiBaru).")
class NotifikasiLiveType:
    kategori: KategoriNotifikasi
    judul: str
    isi: str
    tiket_id: int | None
    tagihan_id: int | None
    pengajuan_id: int | None


async def notifikasi_dari_model(info: strawberry.Info, rows: list[Notifikasi]) -> list[NotifikasiType]:
    ids = {n.broadcast_id for n in rows if n.broadcast_id}
    bc = {}
    if ids:
        bc = {b.id: b for b in await _db(info).scalars(select(Broadcast).where(Broadcast.id.in_(ids)))}
    return [
        NotifikasiType(
            id=n.id, kategori=n.kategori, judul=n.judul, isi=n.isi, dibaca=n.dibaca,
            tiket_id=n.tiket_id, tagihan_id=n.tagihan_id, pengajuan_id=n.pengajuan_id,
            broadcast=BroadcastType.from_model(bc[n.broadcast_id]) if n.broadcast_id in bc else None,
            created_at=n.created_at,
        )
        for n in rows
    ]


# ---------------- Sistem ----------------

@strawberry.type(name="Pengaturan")
class PengaturanType:
    nama_usaha: str
    rekening: RekeningInfo
    wa_admin: str
    teks_syarat: str
    mode_demo: bool
    tanggal_simulasi: date | None

    @strawberry.field(description="Tanggal 'hari ini' yang dipakai server (WIB / simulasi).")
    def hari_ini(self) -> date:
        return today()

    @classmethod
    def from_model(cls, m: Pengaturan) -> "PengaturanType":
        return cls(
            nama_usaha=m.nama_usaha,
            rekening=RekeningInfo(bank=m.bank_nama, nomor=m.bank_no_rekening, atas_nama=m.bank_atas_nama),
            wa_admin=m.wa_admin, teks_syarat=m.teks_syarat, mode_demo=settings.mode_demo,
            tanggal_simulasi=m.tanggal_simulasi if settings.mode_demo else None,
        )


@strawberry.type
class HasilJobHarian:
    tanggal: date
    tagihan_terbit: int
    isolir: int
    pause_mulai: int
    pause_selesai: int
    berhenti: int


async def hitung(info: strawberry.Info, stmt) -> int:
    return await _db(info).scalar(select(func.count()).select_from(stmt.subquery())) or 0
