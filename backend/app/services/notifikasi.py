"""Notifikasi in-app + real-time tanpa layanan pihak ketiga (tanpa Firebase).

Setiap notifikasi disimpan di tabel `notifikasi`, lalu — setelah transaksi
di-commit — dikirim ke aplikasi yang sedang terhubung lewat GraphQL
subscription `notifikasiBaru` (WebSocket ke server FastAPI sendiri).
"""
from sqlalchemy import event, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import Session

from app.models import Notifikasi, User
from app.models.enums import KategoriNotifikasi, Role
from app.services.pubsub import broker

_KUNCI = "notifikasi_live"


def kanal_user(user_id: int) -> str:
    return f"user:{user_id}"


@event.listens_for(Session, "after_commit")
def _kirim_setelah_commit(session: Session) -> None:
    for user_id, item in session.info.pop(_KUNCI, []):
        broker.publish(kanal_user(user_id), item)


@event.listens_for(Session, "after_rollback")
def _batal_setelah_rollback(session: Session) -> None:
    session.info.pop(_KUNCI, None)


async def notifikasi(
    db: AsyncSession,
    user_ids: list[int],
    kategori: KategoriNotifikasi,
    judul: str,
    isi: str,
    *,
    simpan: bool = True,
    broadcast_id: int | None = None,
    tiket_id: int | None = None,
    tagihan_id: int | None = None,
    pengajuan_id: int | None = None,
) -> int:
    """Simpan notifikasi in-app (opsional) + antre kirim real-time setelah commit.

    Tidak melakukan commit — pemanggil yang commit.
    """
    user_ids = list(dict.fromkeys(user_ids))
    if not user_ids:
        return 0
    if simpan:
        db.add_all([
            Notifikasi(
                user_id=uid, kategori=kategori, judul=judul, isi=isi,
                broadcast_id=broadcast_id, tiket_id=tiket_id,
                tagihan_id=tagihan_id, pengajuan_id=pengajuan_id,
            )
            for uid in user_ids
        ])
    item = {"kategori": kategori, "judul": judul, "isi": isi, "tiket_id": tiket_id,
            "tagihan_id": tagihan_id, "pengajuan_id": pengajuan_id}
    db.info.setdefault(_KUNCI, []).extend((uid, item) for uid in user_ids)
    return len(user_ids)


async def id_admin(db: AsyncSession) -> list[int]:
    return list(await db.scalars(
        select(User.id).where(User.role == Role.ADMIN, User.is_active.is_(True))
    ))
