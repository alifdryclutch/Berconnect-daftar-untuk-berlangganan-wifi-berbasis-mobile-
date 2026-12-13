"""Batas percobaan login: akun dikunci sementara setelah beberapa kali salah password.

Disimpan di memori (server berjalan 1 proses), jadi hitungan ter-reset saat server restart.
Kunci per email agar password satu akun tidak bisa ditebak terus-menerus.
"""
import time

from app.core.config import settings

# email -> (jumlah gagal, waktu gagal pertama, terkunci sampai)
_gagal: dict[str, tuple[int, float, float]] = {}


def sisa_kunci_detik(email: str) -> int:
    """>0 jika email sedang terkunci."""
    data = _gagal.get(email)
    if data is None:
        return 0
    sisa = data[2] - time.monotonic()
    return int(sisa) + 1 if sisa > 0 else 0


def catat_gagal(email: str) -> None:
    now = time.monotonic()
    jendela = settings.login_kunci_menit * 60
    jumlah, awal, kunci = _gagal.get(email, (0, now, 0.0))
    if now - awal > jendela:  # kegagalan lama tidak dihitung lagi
        jumlah, awal = 0, now
    jumlah += 1
    if jumlah >= settings.login_maks_percobaan:
        kunci = now + jendela
        jumlah, awal = 0, now
    _gagal[email] = (jumlah, awal, kunci)
    if len(_gagal) > 10_000:  # cegah memori membengkak oleh email acak
        _bersihkan(now, jendela)


def reset(email: str) -> None:
    _gagal.pop(email, None)


def _bersihkan(now: float, jendela: float) -> None:
    for k in [k for k, (_, awal, kunci) in _gagal.items() if kunci < now and now - awal > jendela]:
        del _gagal[k]
