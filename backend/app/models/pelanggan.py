from datetime import date
from typing import TYPE_CHECKING

from sqlalchemy import Enum, ForeignKey, Sequence, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.enums import StatusJaringan, StatusVerifikasiLokasi

if TYPE_CHECKING:
    from app.models.paket import Paket
    from app.models.user import User

# Nomor urut untuk kode pelanggan CUST-001, CUST-002, ...
kode_pelanggan_seq = Sequence("kode_pelanggan_seq", metadata=Base.metadata)


class Pelanggan(Base):
    __tablename__ = "pelanggan"

    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    kode: Mapped[str] = mapped_column(String(20), unique=True, index=True)

    # Alamat (diisi pelanggan)
    alamat_jalan: Mapped[str] = mapped_column(String(200))
    rt: Mapped[str] = mapped_column(String(3))
    rw: Mapped[str] = mapped_column(String(3))
    kelurahan: Mapped[str] = mapped_column(String(100))
    patokan: Mapped[str] = mapped_column(String(200))
    latitude: Mapped[float | None]
    longitude: Mapped[float | None]
    status_verifikasi_lokasi: Mapped[StatusVerifikasiLokasi] = mapped_column(
        Enum(StatusVerifikasiLokasi, name="status_verifikasi_lokasi"),
        default=StatusVerifikasiLokasi.BELUM_DIVERIFIKASI,
    )

    # Data teknis (hanya diisi Teknisi/Admin, read-only untuk pelanggan)
    odp: Mapped[str | None] = mapped_column(String(50), index=True)
    port: Mapped[int | None]
    router: Mapped[str | None] = mapped_column(String(80))
    serial_number: Mapped[str | None] = mapped_column(String(80))

    # Langganan
    paket_id: Mapped[int] = mapped_column(ForeignKey("paket.id"))
    status_jaringan: Mapped[StatusJaringan] = mapped_column(
        Enum(StatusJaringan, name="status_jaringan"),
        default=StatusJaringan.MENUNGGU_PEMASANGAN,
    )
    jatuh_tempo: Mapped[date | None]  # diisi saat aktivasi; tagihan bersifat prabayar
    # Ganti paket disetujui -> berlaku setelah tagihan dengan paket baru dilunasi.
    paket_berikutnya_id: Mapped[int | None] = mapped_column(ForeignKey("paket.id"))
    # Pengajuan berhenti disetujui -> status BERHENTI pada tanggal ini (akhir masa aktif).
    berhenti_pada: Mapped[date | None]

    user: Mapped["User"] = relationship(back_populates="pelanggan", lazy="selectin")
    paket: Mapped["Paket"] = relationship(lazy="selectin", foreign_keys=[paket_id])
    paket_berikutnya: Mapped["Paket | None"] = relationship(
        lazy="selectin", foreign_keys=[paket_berikutnya_id]
    )
