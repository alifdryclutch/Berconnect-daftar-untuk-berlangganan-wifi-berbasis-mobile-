from fastapi import Depends
from starlette.requests import HTTPConnection
from sqlalchemy.ext.asyncio import AsyncSession
import strawberry

from app.core.database import get_session
from app.core.security import PURPOSE_ACCESS, decode_token
from app.models import User
from app.models.enums import Role


class AppError(Exception):
    """Error yang pesannya aman ditampilkan ke pengguna."""


async def user_dari_header(auth: str | None, session: AsyncSession) -> User | None:
    auth = auth or ""
    if not auth.lower().startswith("bearer "):
        return None
    payload = decode_token(auth[7:].strip(), PURPOSE_ACCESS)
    if payload is None:
        return None
    user = await session.get(User, int(payload["sub"]))
    if user is None or not user.is_active or user.token_version != payload.get("ver"):
        return None
    return user


async def get_context(
    connection: HTTPConnection, session: AsyncSession = Depends(get_session)
) -> dict:
    # Untuk WebSocket (subscription), token dikirim lewat connection_params dan
    # diperiksa di resolver subscription.
    return {
        "session": session,
        "user": await user_dari_header(connection.headers.get("authorization"), session),
    }


def get_db(info: strawberry.Info) -> AsyncSession:
    return info.context["session"]


def require_user(info: strawberry.Info, *roles: Role) -> User:
    user: User | None = info.context["user"]
    if user is None:
        raise AppError("Sesi tidak valid. Silakan login kembali.")
    if roles and user.role not in roles:
        raise AppError("Anda tidak memiliki akses ke fitur ini.")
    return user
