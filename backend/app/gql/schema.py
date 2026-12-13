"""Skema GraphQL lengkap. Hak akses dicek di tiap resolver (lihat require_user)."""
import logging
from collections.abc import AsyncGenerator

import strawberry
from graphql import GraphQLError
from graphql.validation import NoSchemaIntrospectionCustomRule
from strawberry.extensions import AddValidationRules, MaskErrors

from app.core.config import settings
from app.gql.context import AppError
from app.gql import admin, auth, konten, paket, pengajuan, sistem, tagihan
from app.gql import tiket as tiket_mod
from app.gql.types import (
    AuthPayload,
    BannerType,
    BroadcastType,
    HasilJobHarian,
    NotifikasiLiveType,
    NotifikasiType,
    PaketType,
    PelangganDetailType,
    PengajuanType,
    PengaturanType,
    PesanChatType,
    StatusH3Type,
    TagihanType,
    TeknisiType,
    TiketType,
    UserType,
)

f = strawberry.field
m = strawberry.mutation


@strawberry.type
class Query:
    # Umum / publik
    me: UserType = f(resolver=auth.me, description="Akun yang sedang login.")
    daftar_paket: list[PaketType] = f(resolver=paket.daftar_paket)
    pengaturan: PengaturanType = f(resolver=sistem.pengaturan)
    daftar_banner: list[BannerType] = f(resolver=konten.daftar_banner)
    notifikasi_saya: list[NotifikasiType] = f(resolver=konten.notifikasi_saya)
    jumlah_notifikasi_belum_dibaca: int = f(resolver=konten.jumlah_notifikasi_belum_dibaca)

    # Pelanggan
    tagihan_saya: list[TagihanType] = f(resolver=tagihan.tagihan_saya)
    tagihan_aktif: TagihanType | None = f(resolver=tagihan.tagihan_aktif)
    status_pengajuan: StatusH3Type = f(resolver=pengajuan.status_pengajuan)
    pengajuan_saya: list[PengajuanType] = f(resolver=pengajuan.pengajuan_saya)
    teknisi_online: list[TeknisiType] = f(resolver=tiket_mod.teknisi_online)

    # Pelanggan & Teknisi
    tiket_saya: list[TiketType] = f(resolver=tiket_mod.tiket_saya)
    tiket: TiketType = f(resolver=tiket_mod.tiket)
    pesan_tiket: list[PesanChatType] = f(resolver=tiket_mod.pesan_tiket)

    # Teknisi & Admin
    ringkasan_tugas: tiket_mod.RingkasanTugas = f(resolver=tiket_mod.ringkasan_tugas)
    cari_pelanggan: list[PelangganDetailType] = f(resolver=tiket_mod.cari_pelanggan)
    pelanggan_detail: PelangganDetailType = f(resolver=admin.pelanggan_detail)
    daftar_odp: list[str] = f(resolver=tiket_mod.daftar_odp)

    # Admin
    ringkasan_admin: admin.RingkasanAdmin = f(resolver=admin.ringkasan_admin)
    laporan_keuangan: admin.LaporanKeuangan = f(resolver=admin.laporan_keuangan)
    daftar_tagihan: list[TagihanType] = f(resolver=tagihan.daftar_tagihan)
    daftar_pengajuan: list[PengajuanType] = f(resolver=pengajuan.daftar_pengajuan)
    semua_tiket: list[TiketType] = f(resolver=admin.semua_tiket)
    daftar_teknisi: list[admin.TeknisiAdminType] = f(resolver=admin.daftar_teknisi)
    daftar_admin: list[UserType] = f(resolver=admin.daftar_admin)
    semua_paket: list[PaketType] = f(resolver=admin.semua_paket)
    riwayat_broadcast: list[BroadcastType] = f(resolver=konten.riwayat_broadcast)
    log_pelanggan: list[admin.LogAktivitasType] = f(resolver=admin.log_pelanggan)


@strawberry.type
class Mutation:
    # Auth & profil (semua peran)
    register: AuthPayload = m(resolver=auth.register)
    login: AuthPayload = m(resolver=auth.login)
    ubah_password: AuthPayload = m(resolver=auth.ubah_password)
    minta_reset_password: bool = m(resolver=auth.minta_reset_password)
    reset_password: bool = m(resolver=auth.reset_password)
    minta_otp_reset: bool = m(resolver=auth.minta_otp_reset)
    reset_password_otp: bool = m(resolver=auth.reset_password_otp)
    update_profil: UserType = m(resolver=auth.update_profil)
    tandai_dibaca: bool = m(resolver=konten.tandai_dibaca)

    # Pelanggan
    unggah_bukti_bayar: TagihanType = m(resolver=tagihan.unggah_bukti_bayar)
    buat_tiket: TiketType = m(resolver=tiket_mod.buat_tiket)
    batalkan_tiket: TiketType = m(resolver=tiket_mod.batalkan_tiket)
    beri_ulasan: TiketType = m(resolver=tiket_mod.beri_ulasan)
    ajukan_perubahan: PengajuanType = m(resolver=pengajuan.ajukan_perubahan)
    batalkan_pengajuan: bool = m(resolver=pengajuan.batalkan_pengajuan)

    # Pelanggan & Teknisi
    kirim_pesan: PesanChatType = m(resolver=tiket_mod.kirim_pesan)

    # Teknisi
    ubah_status_teknisi: TeknisiType = m(resolver=tiket_mod.ubah_status_teknisi)
    terima_tiket: TiketType = m(resolver=tiket_mod.terima_tiket)
    tolak_tiket: bool = m(resolver=tiket_mod.tolak_tiket)
    selesaikan_tiket: TiketType = m(resolver=tiket_mod.selesaikan_tiket)
    ubah_laporan: TiketType = m(resolver=tiket_mod.ubah_laporan)
    verifikasi_lokasi: PelangganDetailType = m(resolver=tiket_mod.verifikasi_lokasi)

    # Admin — pembayaran & pengajuan
    setujui_pembayaran: TagihanType = m(resolver=tagihan.setujui_pembayaran)
    tolak_pembayaran: TagihanType = m(resolver=tagihan.tolak_pembayaran)
    setujui_pengajuan: PengajuanType = m(resolver=pengajuan.setujui_pengajuan)
    tolak_pengajuan: PengajuanType = m(resolver=pengajuan.tolak_pengajuan)

    # Admin — pelanggan
    tugaskan_pemasangan: TiketType = m(resolver=admin.tugaskan_pemasangan)
    aktivasi_pelanggan: PelangganDetailType = m(resolver=admin.aktivasi_pelanggan)
    admin_update_pelanggan: PelangganDetailType = m(resolver=admin.admin_update_pelanggan)
    ubah_status_jaringan: PelangganDetailType = m(resolver=admin.ubah_status_jaringan)
    alihkan_tiket: TiketType = m(resolver=admin.alihkan_tiket)

    # Admin — master data & akun
    simpan_paket: PaketType = m(resolver=admin.simpan_paket)
    tambah_teknisi: UserType = m(resolver=admin.tambah_teknisi)
    ubah_teknisi: TeknisiType = m(resolver=admin.ubah_teknisi)
    tambah_admin: UserType = m(resolver=admin.tambah_admin)
    ubah_status_akun: UserType = m(resolver=admin.ubah_status_akun)

    # Admin — konten & sistem
    simpan_banner: BannerType = m(resolver=konten.simpan_banner)
    hapus_banner: bool = m(resolver=konten.hapus_banner)
    kirim_broadcast: BroadcastType = m(resolver=konten.kirim_broadcast)
    ubah_pengaturan: PengaturanType = m(resolver=sistem.ubah_pengaturan)
    atur_tanggal_simulasi: HasilJobHarian = m(resolver=sistem.atur_tanggal_simulasi)
    jalankan_job_harian: HasilJobHarian = m(resolver=sistem.jalankan_job)


@strawberry.type
class Subscription:
    @strawberry.subscription(description="Chat real-time per tiket (WebSocket graphql-transport-ws).")
    async def pesan_baru(self, info: strawberry.Info, tiket_id: int) -> AsyncGenerator[PesanChatType, None]:
        async for pesan in tiket_mod.pesan_baru(info, tiket_id):
            yield pesan

    @strawberry.subscription(description="Notifikasi baru untuk pengguna yang login (pengganti push FCM).")
    async def notifikasi_baru(self, info: strawberry.Info) -> AsyncGenerator[NotifikasiLiveType, None]:
        async for n in konten.notifikasi_baru(info):
            yield n


log = logging.getLogger("uvicorn.error")


def _error_internal(e: GraphQLError) -> bool:
    """Error tak terduga (bug/DB) — bukan AppError dan bukan error validasi query."""
    return e.original_error is not None and not isinstance(e.original_error, AppError)


class Schema(strawberry.Schema):
    def process_errors(self, errors, execution_context=None) -> None:
        # AppError = pesan untuk pengguna (password salah, dsb.) -> tidak perlu traceback.
        for e in errors:
            if _error_internal(e):
                log.error("Error GraphQL", exc_info=e.original_error)


schema = Schema(
    query=Query,
    mutation=Mutation,
    subscription=Subscription,
    extensions=[
        MaskErrors(should_mask_error=_error_internal,
                   error_message="Terjadi kesalahan pada server. Coba lagi nanti."),
        # Production: daftar query/mutation tidak bisa diintip lewat introspection.
        *([] if settings.mode_demo else [AddValidationRules([NoSchemaIntrospectionCustomRule])]),
    ],
)
