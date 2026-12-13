from datetime import date, datetime
from typing import TYPE_CHECKING

from sqlalchemy import DateTime, Enum, ForeignKey, String, Text, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.enums import JenisPengajuan, StatusPengajuan

if TYPE_CHECKING:
    from app.models.paket import Paket
    from app.models.pelanggan import Pelanggan


class Pengajuan(Base):
    """Ganti Paket / Pause / Berhenti — dilindungi aturan H-3."""

    __tablename__ = "pengajuan"

    id: Mapped[int] = mapped_column(primary_key=True)
    pelanggan_id: Mapped[int] = mapped_column(
        ForeignKey("pelanggan.user_id", ondelete="CASCADE"), index=True
    )
    jenis: Mapped[JenisPengajuan] = mapped_column(Enum(JenisPengajuan, name="jenis_pengajuan"))
    status: Mapped[StatusPengajuan] = mapped_column(
        Enum(StatusPengajuan, name="status_pengajuan"), default=StatusPengajuan.MENUNGGU
    )
    tanggal_pengajuan: Mapped[date]
    jatuh_tempo_saat_pengajuan: Mapped[date]
    alasan: Mapped[str] = mapped_column(Text, default="")

    paket_tujuan_id: Mapped[int | None] = mapped_column(ForeignKey("paket.id"))  # GANTI_PAKET
    tanggal_mulai: Mapped[date | None]    # PAUSE
    tanggal_selesai: Mapped[date | None]  # PAUSE
    pause_dimulai: Mapped[bool] = mapped_column(default=False)

    alasan_tolak: Mapped[str | None] = mapped_column(String(500))
    diproses_oleh: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    diproses_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    pelanggan: Mapped["Pelanggan"] = relationship(lazy="selectin")
    paket_tujuan: Mapped["Paket | None"] = relationship(lazy="selectin")
