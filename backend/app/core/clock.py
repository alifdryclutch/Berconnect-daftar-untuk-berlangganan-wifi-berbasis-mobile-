"""Sumber tanggal 'hari ini' untuk seluruh aturan bisnis.

Di mode demo, admin bisa menyetel tanggal simulasi agar countdown, H-3,
dan isolir otomatis bisa diperagakan tanpa menunggu hari berganti.
"""
from datetime import date, datetime, timezone
from zoneinfo import ZoneInfo

from app.core.config import settings

_TZ = ZoneInfo(settings.timezone)
_override: date | None = None


def set_override(tanggal: date | None) -> None:
    global _override
    _override = tanggal if settings.mode_demo else None


def get_override() -> date | None:
    return _override


def today() -> date:
    return _override or datetime.now(_TZ).date()


def now_utc() -> datetime:
    return datetime.now(timezone.utc)


def add_months(d: date, months: int = 1) -> date:
    """Tambah bulan dengan aman (31 Jan + 1 bulan = 28/29 Feb)."""
    import calendar

    m = d.month - 1 + months
    y, m = d.year + m // 12, m % 12 + 1
    return date(y, m, min(d.day, calendar.monthrange(y, m)[1]))
