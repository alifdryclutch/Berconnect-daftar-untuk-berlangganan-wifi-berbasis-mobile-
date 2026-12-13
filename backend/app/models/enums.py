"""Kamus status baku — lihat dokumen/PERBAIKAN_MOCKUP.md bagian 1.1.

Dipakai sama di database (SQLAlchemy) dan API (GraphQL).
"""
import enum

import strawberry


@strawberry.enum
class Role(str, enum.Enum):
    PELANGGAN = "PELANGGAN"
    TEKNISI = "TEKNISI"
    ADMIN = "ADMIN"


@strawberry.enum
class StatusJaringan(str, enum.Enum):
    MENUNGGU_PEMASANGAN = "MENUNGGU_PEMASANGAN"
    AKTIF = "AKTIF"
    ISOLIR = "ISOLIR"
    PAUSE = "PAUSE"
    BERHENTI = "BERHENTI"


@strawberry.enum
class StatusTagihan(str, enum.Enum):
    BELUM_BAYAR = "BELUM_BAYAR"
    MENUNGGU_VERIFIKASI = "MENUNGGU_VERIFIKASI"
    LUNAS = "LUNAS"
    DITOLAK = "DITOLAK"


@strawberry.enum
class StatusTiket(str, enum.Enum):
    MENUNGGU = "MENUNGGU"
    DIPROSES = "DIPROSES"
    SELESAI = "SELESAI"
    DIBATALKAN = "DIBATALKAN"


@strawberry.enum
class JenisPengajuan(str, enum.Enum):
    GANTI_PAKET = "GANTI_PAKET"
    PAUSE = "PAUSE"
    BERHENTI = "BERHENTI"


@strawberry.enum
class StatusPengajuan(str, enum.Enum):
    MENUNGGU = "MENUNGGU"
    DISETUJUI = "DISETUJUI"
    DITOLAK = "DITOLAK"


@strawberry.enum
class StatusTeknisi(str, enum.Enum):
    ONLINE = "ONLINE"
    OFFLINE = "OFFLINE"


@strawberry.enum
class StatusVerifikasiLokasi(str, enum.Enum):
    BELUM_DIVERIFIKASI = "BELUM_DIVERIFIKASI"
    TERVERIFIKASI = "TERVERIFIKASI"


@strawberry.enum
class JenisKendala(str, enum.Enum):
    LOS_MERAH = "LOS_MERAH"  # "Lampu LOS Merah / Internet Mati"
    LAMBAT = "LAMBAT"
    PUTUS_PUTUS = "PUTUS_PUTUS"
    LAINNYA = "LAINNYA"


@strawberry.enum
class JenisTiket(str, enum.Enum):
    PERBAIKAN = "PERBAIKAN"    # lapor kendala dari pelanggan
    PEMASANGAN = "PEMASANGAN"  # pemasangan pelanggan baru (alur aktivasi)


@strawberry.enum
class KategoriNotifikasi(str, enum.Enum):
    PROMO = "PROMO"
    MAINTENANCE = "MAINTENANCE"
    TAGIHAN = "TAGIHAN"
    TIKET = "TIKET"
    PENGAJUAN = "PENGAJUAN"
    INFO = "INFO"
