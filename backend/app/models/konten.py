"""Banner promo, broadcast, notifikasi in-app."""
from datetime import datetime

from sqlalchemy import DateTime, Enum, ForeignKey, String, Text, func
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base
from app.models.enums import KategoriNotifikasi


class Banner(Base):
    __tablename__ = "banner"

    id: Mapped[int] = mapped_column(primary_key=True)
    judul: Mapped[str] = mapped_column(String(120))
    deskripsi: Mapped[str] = mapped_column(String(300), default="")
    gambar_url: Mapped[str | None] = mapped_column(String(500))
    aktif: Mapped[bool] = mapped_column(default=True)
    urutan: Mapped[int] = mapped_column(default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class Broadcast(Base):
    __tablename__ = "broadcast"

    id: Mapped[int] = mapped_column(primary_key=True)
    judul: Mapped[str] = mapped_column(String(120))
    isi: Mapped[str] = mapped_column(Text)
    kategori: Mapped[KategoriNotifikasi] = mapped_column(
        Enum(KategoriNotifikasi, name="kategori_notifikasi")
    )
    target_odp: Mapped[str | None] = mapped_column(String(50))  # None = semua pelanggan
    jadwal_mulai: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    jadwal_selesai: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    jumlah_penerima: Mapped[int] = mapped_column(default=0)
    dikirim_oleh: Mapped[int] = mapped_column(ForeignKey("users.id"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class Notifikasi(Base):
    __tablename__ = "notifikasi"

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    kategori: Mapped[KategoriNotifikasi] = mapped_column(
        Enum(KategoriNotifikasi, name="kategori_notifikasi")
    )
    judul: Mapped[str] = mapped_column(String(120))
    isi: Mapped[str] = mapped_column(Text)
    broadcast_id: Mapped[int | None] = mapped_column(ForeignKey("broadcast.id", ondelete="SET NULL"))
    # Referensi opsional agar aplikasi bisa membuka layar terkait
    tiket_id: Mapped[int | None]
    tagihan_id: Mapped[int | None]
    pengajuan_id: Mapped[int | None]
    dibaca: Mapped[bool] = mapped_column(default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

