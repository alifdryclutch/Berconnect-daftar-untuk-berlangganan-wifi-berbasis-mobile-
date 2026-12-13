from sqlalchemy import String
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class Paket(Base):
    __tablename__ = "paket"

    id: Mapped[int] = mapped_column(primary_key=True)
    nama: Mapped[str] = mapped_column(String(60))
    kecepatan_mbps: Mapped[int]
    harga: Mapped[int]  # Rupiah per bulan
    aktif: Mapped[bool] = mapped_column(default=True)
