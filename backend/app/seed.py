"""Data awal: paket, akun admin, dan (opsional) data demo sesuai mockup."""
import logging

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.security import hash_password
from app.core import clock
from app.models import Paket, Pengaturan, Teknisi, User
from app.models.enums import Role, StatusTeknisi

log = logging.getLogger("uvicorn.error")


async def seed(db: AsyncSession) -> None:
    if not await db.scalar(select(func.count(Paket.id))):
        db.add_all([
            Paket(nama="Home 20 Mbps", kecepatan_mbps=20, harga=150_000),
            Paket(nama="Home 50 Mbps", kecepatan_mbps=50, harga=170_000),
        ])
        log.info("Seed: paket default dibuat")

    if not await db.scalar(select(User.id).where(User.role == Role.ADMIN)):
        db.add(User(
            email=settings.admin_email.lower(),
            password_hash=hash_password(settings.admin_password),
            nama="Dewi",
            role=Role.ADMIN,
        ))
        log.info("Seed: akun admin %s dibuat", settings.admin_email)

    if settings.seed_demo and not await db.scalar(select(User.id).where(User.role == Role.TEKNISI)):
        for nama, email, sektor, rating in [
            ("Budi Santoso", "budi@berconnect.id", "Sektor 1", 4.8),
            ("Ahmad Rizky", "ahmad@berconnect.id", "Sektor 2", 4.9),
        ]:
            u = User(email=email, password_hash=hash_password("teknisi123"),
                     nama=nama, role=Role.TEKNISI)
            u.teknisi = Teknisi(sektor=sektor, rating=rating, status=StatusTeknisi.OFFLINE)
            db.add(u)
        log.info("Seed: akun teknisi demo dibuat (password: teknisi123)")

    pengaturan = await db.get(Pengaturan, 1)
    if pengaturan is None:
        db.add(Pengaturan(id=1, teks_syarat=TEKS_SYARAT_DEFAULT))
        log.info("Seed: pengaturan default dibuat")
    elif settings.mode_demo:
        clock.set_override(pengaturan.tanggal_simulasi)
        if pengaturan.tanggal_simulasi:
            log.warning("MODE DEMO: tanggal simulasi aktif = %s", pengaturan.tanggal_simulasi)

    await db.commit()


TEKS_SYARAT_DEFAULT = """[DRAF — ganti dengan ketentuan resmi]
1. Tagihan terbit 7 hari sebelum jatuh tempo dan dibayar melalui transfer ke rekening resmi.
2. Pembayaran dianggap lunas setelah bukti transfer diverifikasi admin.
3. Layanan diisolir jika tagihan belum lunas setelah jatuh tempo.
4. Ganti paket, pause/libur, dan berhenti berlangganan diajukan paling lambat H-3 sebelum jatuh tempo dan memerlukan persetujuan admin.
5. Pause minimal 7 hari, maksimal 30 hari, paling banyak 2 kali per tahun."""
