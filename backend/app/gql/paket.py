import strawberry
from sqlalchemy import select

from app.gql.context import get_db
from app.gql.types import PaketType
from app.models import Paket


async def daftar_paket(info: strawberry.Info) -> list[PaketType]:
    """Paket aktif — publik, dipakai di form registrasi & ganti paket."""
    rows = await get_db(info).scalars(
        select(Paket).where(Paket.aktif.is_(True)).order_by(Paket.harga)
    )
    return [PaketType.from_model(p) for p in rows]
