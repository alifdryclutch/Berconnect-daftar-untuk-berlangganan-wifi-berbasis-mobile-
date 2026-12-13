from datetime import datetime, timedelta, timezone

import jwt
from pwdlib import PasswordHash

from app.core.config import settings

_hasher = PasswordHash.recommended()
_ALGORITHM = "HS256"

PURPOSE_ACCESS = "access"
PURPOSE_RESET = "reset"


def hash_password(password: str) -> str:
    return _hasher.hash(password)


def verify_password(password: str, password_hash: str) -> bool:
    return _hasher.verify(password, password_hash)


def create_token(user_id: int, token_version: int, purpose: str = PURPOSE_ACCESS) -> str:
    minutes = (
        settings.reset_token_expire_minutes
        if purpose == PURPOSE_RESET
        else settings.jwt_expire_minutes
    )
    now = datetime.now(timezone.utc)
    payload = {
        "sub": str(user_id),
        "ver": token_version,
        "purpose": purpose,
        "iat": now,
        "exp": now + timedelta(minutes=minutes),
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm=_ALGORITHM)


def decode_token(token: str, purpose: str) -> dict | None:
    """Kembalikan payload jika token valid & tujuannya cocok, selain itu None."""
    try:
        payload = jwt.decode(token, settings.jwt_secret, algorithms=[_ALGORITHM])
    except jwt.PyJWTError:
        return None
    if payload.get("purpose") != purpose:
        return None
    return payload

