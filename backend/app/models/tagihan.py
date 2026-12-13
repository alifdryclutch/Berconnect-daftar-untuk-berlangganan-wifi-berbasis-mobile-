from datetime import date, datetime
from typing import TYPE_CHECKING

from sqlalchemy import DateTime, Enum, ForeignKey, String, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.enums import StatusTagihan

if TYPE_CHECKING:
    from app.models.paket import Paket
    from app.models.pelanggan import Pelanggan


class Tagihan(Base):
    """Tagihan bulanan + bukti bayar (1 tagihan = 1 periode)."""

    __tablename__ = "tagihan"

    id: Mapped[int] = mapped_column(primary_key=True)
    nomor: Mapped[str] = mapped_column(String(30), unique=True)  # INV-202610-082
    pelanggan_id: Mapped[int] = mapped_column(
        ForeignKey("pelanggan.user_id", ondelete="CASCADE"), index=True
    )
    paket_id: Mapped[int] = mapped_column(ForeignKey("paket.id"))
    periode: Mapped[date]  # tanggal 1 bulan tagihan
    jumlah: Mapped[int]
    jatuh_tempo: Mapped[date]
    status: Mapped[StatusTagihan] = mapped_column(
        Enum(StatusTagihan, name="status_tagihan"), default=StatusTagihan.BELUM_BAYAR
    )
    bukti_url: Mapped[str | None] = mapped_column(String(500))
    alasan_tolak: Mapped[str | None] = mapped_column(String(500))
    diunggah_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    diverifikasi_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    pelanggan: Mapped["Pelanggan"] = relationship(lazy="selectin")
    paket: Mapped["Paket"] = relationship(lazy="selectin")
