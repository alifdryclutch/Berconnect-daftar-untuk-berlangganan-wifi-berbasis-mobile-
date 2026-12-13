"""Kirim email lewat SMTP (mis. Gmail + App Password). Tanpa dependensi tambahan."""
import asyncio
import logging
import smtplib
from email.message import EmailMessage

from app.core.config import settings

log = logging.getLogger("uvicorn.error")


def smtp_aktif() -> bool:
    return bool(settings.smtp_user and settings.smtp_password)


def _kirim_sync(ke: str, subjek: str, teks: str, html: str) -> None:
    msg = EmailMessage()
    msg["From"] = settings.smtp_from or settings.smtp_user
    msg["To"] = ke
    msg["Subject"] = subjek
    msg.set_content(teks)
    msg.add_alternative(html, subtype="html")
    with smtplib.SMTP(settings.smtp_host, settings.smtp_port, timeout=15) as s:
        s.starttls()
        # App Password Google tampil "xxxx xxxx xxxx xxxx"; spasinya bukan bagian password.
        s.login(settings.smtp_user, settings.smtp_password.replace(" ", ""))
        s.send_message(msg)


async def kirim_email(ke: str, subjek: str, teks: str, html: str) -> bool:
    """True jika terkirim. Gagal kirim dicatat di log, tidak menggagalkan permintaan."""
    if not smtp_aktif():
        log.info("[DEV: SMTP belum diatur] Email ke %s | %s\n%s", ke, subjek, teks)
        return False
    try:
        await asyncio.to_thread(_kirim_sync, ke, subjek, teks, html)
        return True
    except Exception:
        log.exception("Gagal mengirim email ke %s", ke)
        return False
