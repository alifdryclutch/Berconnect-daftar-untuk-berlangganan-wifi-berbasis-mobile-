from typing import TYPE_CHECKING

from sqlalchemy import Enum, ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.enums import StatusTeknisi

if TYPE_CHECKING:
    from app.models.user import User


class Teknisi(Base):
    __tablename__ = "teknisi"

    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    sektor: Mapped[str] = mapped_column(String(50))
    status: Mapped[StatusTeknisi] = mapped_column(
        Enum(StatusTeknisi, name="status_teknisi"), default=StatusTeknisi.OFFLINE
    )
    rating: Mapped[float] = mapped_column(default=0.0)

    user: Mapped["User"] = relationship(back_populates="teknisi", lazy="selectin")
