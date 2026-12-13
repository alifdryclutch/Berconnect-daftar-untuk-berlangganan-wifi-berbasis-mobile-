from datetime import datetime
from typing import TYPE_CHECKING

from sqlalchemy import DateTime, Enum, ForeignKey, String, Text, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.enums import JenisKendala, JenisTiket, StatusTiket

if TYPE_CHECKING:
    from app.models.pelanggan import Pelanggan
    from app.models.user import User


class Tiket(Base):
    __tablename__ = "tiket"

    id: Mapped[int] = mapped_column(primary_key=True)
    nomor: Mapped[str] = mapped_column(String(30), unique=True)  # TKT-20261025-01
    jenis: Mapped[JenisTiket] = mapped_column(Enum(JenisTiket, name="jenis_tiket"))
    pelanggan_id: Mapped[int] = mapped_column(
        ForeignKey("pelanggan.user_id", ondelete="CASCADE"), index=True
    )
    teknisi_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"), index=True)
    jenis_kendala: Mapped[JenisKendala | None] = mapped_column(
        Enum(JenisKendala, name="jenis_kendala")
    )
    deskripsi: Mapped[str] = mapped_column(Text, default="")
    status: Mapped[StatusTiket] = mapped_column(
        Enum(StatusTiket, name="status_tiket"), default=StatusTiket.MENUNGGU
    )
    admin_diingatkan: Mapped[bool] = mapped_column(default=False)

    # Laporan pengerjaan (mockup 06)
    jenis_tindakan: Mapped[str | None] = mapped_column(String(100))
    catatan_perbaikan: Mapped[str | None] = mapped_column(Text)
    foto_redaman_url: Mapped[str | None] = mapped_column(String(500))
    foto_perangkat_url: Mapped[str | None] = mapped_column(String(500))

    # Ulasan pelanggan (mockup 15)
    rating: Mapped[int | None]
    ulasan: Mapped[str | None] = mapped_column(Text)

    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    diterima_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    selesai_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    pelanggan: Mapped["Pelanggan"] = relationship(lazy="selectin")
    teknisi: Mapped["User | None"] = relationship(lazy="selectin")
    material: Mapped[list["TiketMaterial"]] = relationship(
        lazy="selectin", cascade="all, delete-orphan", order_by="TiketMaterial.id"
    )


class TiketMaterial(Base):
    __tablename__ = "tiket_material"

    id: Mapped[int] = mapped_column(primary_key=True)
    tiket_id: Mapped[int] = mapped_column(ForeignKey("tiket.id", ondelete="CASCADE"), index=True)
    nama: Mapped[str] = mapped_column(String(100))
    jumlah: Mapped[float]
    satuan: Mapped[str] = mapped_column(String(20))


class PesanChat(Base):
    __tablename__ = "pesan_chat"

    id: Mapped[int] = mapped_column(primary_key=True)
    tiket_id: Mapped[int] = mapped_column(ForeignKey("tiket.id", ondelete="CASCADE"), index=True)
    pengirim_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    isi: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    pengirim: Mapped["User"] = relationship(lazy="selectin")
