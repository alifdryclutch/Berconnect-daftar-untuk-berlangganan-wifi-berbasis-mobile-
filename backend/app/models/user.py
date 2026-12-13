from datetime import datetime
from typing import TYPE_CHECKING, Optional

from sqlalchemy import DateTime, Enum, String, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.enums import Role

if TYPE_CHECKING:
    from app.models.pelanggan import Pelanggan
    from app.models.teknisi import Teknisi


class User(Base):
    """Akun login untuk semua peran."""

    __tablename__ = "users"

    id: Mapped[int] = mapped_column(primary_key=True)
    email: Mapped[str] = mapped_column(String(255), unique=True, index=True)
    password_hash: Mapped[str] = mapped_column(String(255))
    nama: Mapped[str] = mapped_column(String(120))
    no_wa: Mapped[str | None] = mapped_column(String(20))
    role: Mapped[Role] = mapped_column(Enum(Role, name="role"))
    is_active: Mapped[bool] = mapped_column(default=True)
    # Dinaikkan saat ganti/reset password -> semua token lama otomatis tidak berlaku.
    token_version: Mapped[int] = mapped_column(default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    pelanggan: Mapped[Optional["Pelanggan"]] = relationship(
        back_populates="user", lazy="selectin", uselist=False
    )
    teknisi: Mapped[Optional["Teknisi"]] = relationship(
        back_populates="user", lazy="selectin", uselist=False
    )
