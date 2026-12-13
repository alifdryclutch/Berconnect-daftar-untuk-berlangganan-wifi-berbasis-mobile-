from datetime import date, datetime

from sqlalchemy import DateTime, ForeignKey, String, Text, func
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class Pengaturan(Base):
    """Pengaturan aplikasi (1 baris, id=1) — diubah admin di layar Pengaturan."""

    __tablename__ = "pengaturan"

    id: Mapped[int] = mapped_column(primary_key=True)
    nama_usaha: Mapped[str] = mapped_column(String(100), default="Berconnect")
    bank_nama: Mapped[str] = mapped_column(String(50), default="BCA")
    bank_no_rekening: Mapped[str] = mapped_column(String(50), default="123-456-7890")
    bank_atas_nama: Mapped[str] = mapped_column(String(100), default="WiFi Lokal Admin")
    wa_admin: Mapped[str] = mapped_column(String(20), default="081200000000")
    teks_syarat: Mapped[str] = mapped_column(Text, default="")
    tanggal_simulasi: Mapped[date | None]  # hanya berlaku di mode demo


class LogAktivitas(Base):
    """Jejak aksi penting admin (isolir/aktifkan manual, dll.)."""

    __tablename__ = "log_aktivitas"

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    pelanggan_id: Mapped[int | None] = mapped_column(index=True)
    aksi: Mapped[str] = mapped_column(String(50))
    keterangan: Mapped[str] = mapped_column(Text, default="")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class OtpReset(Base):
    """Kode OTP lupa password (disimpan sebagai hash, sekali pakai, ada batas percobaan)."""

    __tablename__ = "otp_reset"

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    kode_hash: Mapped[str] = mapped_column(String(64))
    kadaluarsa: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    percobaan: Mapped[int] = mapped_column(default=0)
    dipakai: Mapped[bool] = mapped_column(default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
