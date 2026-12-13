"""Penjadwal latar belakang: job harian (sekali per tanggal) + pengingat tiket tiap 5 menit."""
import asyncio
import logging

from app.core import clock
from app.core.database import SessionLocal
from app.services.langganan import ingatkan_tiket_terlantar, jalankan_job_harian

log = logging.getLogger("uvicorn.error")
INTERVAL_DETIK = 300


async def loop_penjadwal() -> None:
    terakhir = None
    while True:
        try:
            async with SessionLocal() as db:
                if terakhir != clock.today():
                    await jalankan_job_harian(db, clock.today())
                    terakhir = clock.today()
                await ingatkan_tiket_terlantar(db)
        except asyncio.CancelledError:
            raise
        except Exception:
            log.exception("Penjadwal gagal; dicoba lagi pada putaran berikutnya")
        await asyncio.sleep(INTERVAL_DETIK)
