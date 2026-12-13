"""Modul Auth & Profil — Iterasi 1 PRD (US-01 s.d. US-04)."""
import hashlib
import hmac
import logging
import re
import secrets
from datetime import timedelta

import strawberry
from email_validator import EmailNotValidError, validate_email
from sqlalchemy import func, select, update

from app.core.clock import now_utc
from app.core.config import settings
from app.core.security import (
    PURPOSE_ACCESS,
    PURPOSE_RESET,
    create_token,
    decode_token,
    hash_password,
    verify_password,
)
from app.gql.context import AppError, get_db, require_user
from app.gql.types import AuthPayload, UserType
from app.models import OtpReset, Paket, Pelanggan, Pengaturan, User, kode_pelanggan_seq
from app.models.enums import Role, StatusVerifikasiLokasi
from app.services import batas_login
from app.services.email import kirim_email

log = logging.getLogger("uvicorn.error")

MIN_PASSWORD = 8
_WA_RE = re.compile(r"^(08|628)\d{7,12}$")
_RT_RW_RE = re.compile(r"^\d{1,3}$")


# ---------- validasi ----------

def _normalisasi_email(email: str) -> str:
    try:
        return validate_email(email.strip(), check_deliverability=False).normalized.lower()
    except EmailNotValidError:
        raise AppError("Format email tidak valid.")


def _normalisasi_wa(no_wa: str) -> str:
    no_wa = re.sub(r"[\s-]", "", no_wa)
    if no_wa.startswith("+"):
        no_wa = no_wa[1:]
    if not _WA_RE.match(no_wa):
        raise AppError("Nomor WhatsApp tidak valid (contoh: 081234567890).")
    return no_wa


def _cek_password_baru(password: str, konfirmasi: str) -> None:
    if len(password) < MIN_PASSWORD:
        raise AppError(f"Password minimal {MIN_PASSWORD} karakter.")
    if password != konfirmasi:
        raise AppError("Konfirmasi password tidak sama.")


def _cek_koordinat(lat: float | None, lng: float | None) -> None:
    """Titik GPS: diisi berpasangan dan dalam rentang yang wajar."""
    if lat is None and lng is None:
        return
    if lat is None or lng is None:
        raise AppError("Titik GPS tidak lengkap. Ambil ulang lokasi.")
    if not (-90 <= lat <= 90 and -180 <= lng <= 180):
        raise AppError("Titik GPS tidak valid. Ambil ulang lokasi.")


def _cek_rt_rw(rt: str, rw: str) -> tuple[str, str]:
    rt, rw = rt.strip(), rw.strip()
    if not _RT_RW_RE.match(rt) or not _RT_RW_RE.match(rw):
        raise AppError("RT/RW harus berupa angka (maks. 3 digit).")
    return rt.zfill(2), rw.zfill(2)


def _wajib(nilai: str, nama_field: str) -> str:
    nilai = nilai.strip()
    if not nilai:
        raise AppError(f"{nama_field} wajib diisi.")
    return nilai


def _auth_payload(user: User) -> AuthPayload:
    return AuthPayload(
        token=create_token(user.id, user.token_version, PURPOSE_ACCESS),
        user=UserType.from_model(user),
    )


# ---------- input ----------

@strawberry.input
class RegisterInput:
    nama: str
    no_wa: str
    email: str
    password: str
    konfirmasi_password: str
    alamat_jalan: str
    rt: str
    rw: str
    kelurahan: str
    patokan: str
    paket_id: int
    setuju_syarat: bool
    latitude: float | None = None
    longitude: float | None = None


@strawberry.input
class UpdateProfilInput:
    """Semua field opsional; hanya yang diisi yang diubah."""

    nama: str | None = None
    no_wa: str | None = None
    # Khusus pelanggan:
    alamat_jalan: str | None = None
    rt: str | None = None
    rw: str | None = None
    kelurahan: str | None = None
    patokan: str | None = None
    latitude: float | None = None
    longitude: float | None = None


# ---------- resolver ----------

async def me(info: strawberry.Info) -> UserType:
    return UserType.from_model(require_user(info))


async def register(info: strawberry.Info, input: RegisterInput) -> AuthPayload:
    """US-01: registrasi pelanggan. Status awal MENUNGGU_PEMASANGAN."""
    db = get_db(info)

    if not input.setuju_syarat:
        raise AppError("Anda harus menyetujui Syarat & Ketentuan.")
    email = _normalisasi_email(input.email)
    no_wa = _normalisasi_wa(input.no_wa)
    _cek_password_baru(input.password, input.konfirmasi_password)
    rt, rw = _cek_rt_rw(input.rt, input.rw)

    if await db.scalar(select(User.id).where(func.lower(User.email) == email)):
        raise AppError("Email sudah terdaftar. Silakan masuk atau gunakan Lupa Password.")

    paket = await db.get(Paket, input.paket_id)
    if paket is None or not paket.aktif:
        raise AppError("Paket tidak tersedia.")

    _cek_koordinat(input.latitude, input.longitude)
    nomor = await db.scalar(select(kode_pelanggan_seq.next_value()))
    user = User(
        email=email,
        password_hash=hash_password(input.password),
        nama=_wajib(input.nama, "Nama"),
        no_wa=no_wa,
        role=Role.PELANGGAN,
    )
    user.pelanggan = Pelanggan(
        kode=f"CUST-{nomor:03d}",
        alamat_jalan=_wajib(input.alamat_jalan, "Alamat"),
        rt=rt,
        rw=rw,
        kelurahan=_wajib(input.kelurahan, "Kelurahan"),
        patokan=_wajib(input.patokan, "Patokan"),
        latitude=input.latitude,
        longitude=input.longitude,
        paket=paket,
    )
    db.add(user)
    await db.commit()
    # Muat ulang agar semua relasi (pelanggan, teknisi) ter-load untuk respons.
    user = await db.scalar(
        select(User).where(User.id == user.id).execution_options(populate_existing=True)
    )
    return _auth_payload(user)


async def login(info: strawberry.Info, email: str, password: str) -> AuthPayload:
    """Login bersama 3 peran — peran mengikuti akun (mockup 09)."""
    db = get_db(info)
    kunci = email.strip().lower()
    sisa = batas_login.sisa_kunci_detik(kunci)
    if sisa > 0:
        raise AppError(f"Terlalu banyak percobaan login. Coba lagi dalam {-(-sisa // 60)} menit.")
    user = await db.scalar(select(User).where(func.lower(User.email) == kunci))
    if user is None or not verify_password(password, user.password_hash):
        batas_login.catat_gagal(kunci)
        raise AppError("Email atau password salah.")
    batas_login.reset(kunci)
    if not user.is_active:
        raise AppError("Akun dinonaktifkan. Hubungi admin.")
    return _auth_payload(user)


async def ubah_password(
    info: strawberry.Info, password_lama: str, password_baru: str, konfirmasi_password: str
) -> AuthPayload:
    """US-03. Semua sesi lain otomatis keluar; perangkat ini mendapat token baru."""
    db = get_db(info)
    user = require_user(info)
    if not verify_password(password_lama, user.password_hash):
        raise AppError("Password lama salah.")
    _cek_password_baru(password_baru, konfirmasi_password)
    if password_baru == password_lama:
        raise AppError("Password baru harus berbeda dari password lama.")
    user.password_hash = hash_password(password_baru)
    user.token_version += 1
    await db.commit()
    return _auth_payload(user)


async def minta_reset_password(info: strawberry.Info, email: str) -> bool:
    """Lupa password (mockup 10). Selalu true agar email terdaftar tidak bisa ditebak."""
    db = get_db(info)
    user = await db.scalar(select(User).where(func.lower(User.email) == email.strip().lower()))
    if user is not None and user.is_active:
        token = create_token(user.id, user.token_version, PURPOSE_RESET)
        # TODO: kirim via email (SMTP). Sementara ditulis ke log untuk development.
        log.info("[DEV] Token reset password untuk %s: %s", user.email, token)
    return True


async def reset_password(
    info: strawberry.Info, token: str, password_baru: str, konfirmasi_password: str
) -> bool:
    db = get_db(info)
    payload = decode_token(token, PURPOSE_RESET)
    user = await db.get(User, int(payload["sub"])) if payload else None
    # Token sekali pakai: setelah dipakai, token_version naik sehingga token lama ditolak.
    if user is None or user.token_version != payload.get("ver"):
        raise AppError("Tautan reset tidak valid atau sudah kedaluwarsa.")
    _cek_password_baru(password_baru, konfirmasi_password)
    user.password_hash = hash_password(password_baru)
    user.token_version += 1
    await db.commit()
    return True


async def update_profil(info: strawberry.Info, input: UpdateProfilInput) -> UserType:
    """US-02. Alamat berubah -> lokasi perlu diverifikasi ulang (mitigasi BRD 9)."""
    db = get_db(info)
    user = require_user(info)

    if input.nama is not None:
        user.nama = _wajib(input.nama, "Nama")
    if input.no_wa is not None:
        user.no_wa = _normalisasi_wa(input.no_wa)

    field_alamat = (
        input.alamat_jalan, input.rt, input.rw, input.kelurahan,
        input.patokan, input.latitude, input.longitude,
    )
    if any(v is not None for v in field_alamat):
        p = user.pelanggan
        if p is None:
            raise AppError("Data alamat hanya untuk akun pelanggan.")
        before = (p.alamat_jalan, p.rt, p.rw, p.kelurahan, p.patokan, p.latitude, p.longitude)

        if input.alamat_jalan is not None:
            p.alamat_jalan = _wajib(input.alamat_jalan, "Alamat")
        if input.rt is not None or input.rw is not None:
            p.rt, p.rw = _cek_rt_rw(
                input.rt if input.rt is not None else p.rt,
                input.rw if input.rw is not None else p.rw,
            )
        if input.kelurahan is not None:
            p.kelurahan = _wajib(input.kelurahan, "Kelurahan")
        if input.patokan is not None:
            p.patokan = _wajib(input.patokan, "Patokan")
        if input.latitude is not None or input.longitude is not None:
            _cek_koordinat(input.latitude, input.longitude)
            p.latitude, p.longitude = input.latitude, input.longitude

        after = (p.alamat_jalan, p.rt, p.rw, p.kelurahan, p.patokan, p.latitude, p.longitude)
        if after != before:
            p.status_verifikasi_lokasi = StatusVerifikasiLokasi.BELUM_DIVERIFIKASI

    await db.commit()
    return UserType.from_model(user)


# ---------- OTP lupa password (email) ----------

def _hash_otp(user_id: int, kode: str) -> str:
    return hmac.new(settings.jwt_secret.encode(), f"{user_id}:{kode}".encode(),
                    hashlib.sha256).hexdigest()


async def minta_otp_reset(info: strawberry.Info, email: str) -> bool:
    """Kirim kode OTP 6 digit ke email. Selalu true agar email terdaftar tidak bisa ditebak."""
    db = get_db(info)
    user = await db.scalar(select(User).where(func.lower(User.email) == email.strip().lower()))
    if user is None or not user.is_active:
        return True
    terakhir = await db.scalar(
        select(OtpReset.created_at).where(OtpReset.user_id == user.id)
        .order_by(OtpReset.id.desc()).limit(1))
    if terakhir and now_utc() - terakhir < timedelta(seconds=settings.otp_jeda_kirim_ulang_detik):
        return True  # terlalu cepat minta ulang -> abaikan diam-diam (cegah spam inbox)

    kode = f"{secrets.randbelow(10**6):06d}"
    # Kode lama otomatis tidak berlaku
    await db.execute(update(OtpReset).where(OtpReset.user_id == user.id, OtpReset.dipakai.is_(False))
                     .values(dipakai=True))
    db.add(OtpReset(user_id=user.id, kode_hash=_hash_otp(user.id, kode),
                    kadaluarsa=now_utc() + timedelta(minutes=settings.otp_berlaku_menit)))
    await db.commit()

    pengaturan = await db.get(Pengaturan, 1)
    nama_usaha = pengaturan.nama_usaha if pengaturan else "Berconnect"
    menit = settings.otp_berlaku_menit
    await kirim_email(
        user.email,
        f"Kode OTP reset password {nama_usaha}: {kode}",
        f"Halo {user.nama},\n\nKode OTP untuk mengatur ulang password Anda: {kode}\n"
        f"Berlaku {menit} menit. Jangan berikan kode ini kepada siapa pun.\n\n"
        f"Abaikan email ini jika Anda tidak meminta reset password.\n\n{nama_usaha}",
        f"""<div style="font-family:Arial,sans-serif;max-width:420px;margin:auto;color:#1E293B">
<h2 style="color:#2563EB;margin-bottom:4px">{nama_usaha}</h2>
<p>Halo {user.nama},</p><p>Kode OTP untuk mengatur ulang password Anda:</p>
<p style="font-size:34px;font-weight:bold;letter-spacing:8px;background:#EFF4FF;
padding:14px;text-align:center;border-radius:10px">{kode}</p>
<p>Berlaku <b>{menit} menit</b>. Jangan berikan kode ini kepada siapa pun, termasuk petugas.</p>
<p style="color:#64748B;font-size:13px">Abaikan email ini jika Anda tidak meminta reset password.</p>
</div>""",
    )
    return True


async def reset_password_otp(
    info: strawberry.Info, email: str, kode: str, password_baru: str, konfirmasi_password: str
) -> bool:
    db = get_db(info)
    pesan_tidak_valid = "Kode OTP tidak valid atau sudah kedaluwarsa. Silakan minta kode baru."
    user = await db.scalar(select(User).where(func.lower(User.email) == email.strip().lower()))
    otp = None
    if user is not None and user.is_active:
        otp = await db.scalar(
            select(OtpReset).where(OtpReset.user_id == user.id, OtpReset.dipakai.is_(False))
            .order_by(OtpReset.id.desc()).limit(1))
    if otp is None or otp.kadaluarsa < now_utc() or otp.percobaan >= settings.otp_maks_percobaan:
        raise AppError(pesan_tidak_valid)

    if not hmac.compare_digest(otp.kode_hash, _hash_otp(user.id, kode.strip())):
        otp.percobaan += 1
        sisa = settings.otp_maks_percobaan - otp.percobaan
        if sisa <= 0:
            otp.dipakai = True
        await db.commit()
        raise AppError(f"Kode OTP salah. Sisa {sisa} percobaan." if sisa > 0
                       else "Kode OTP salah terlalu banyak. Silakan minta kode baru.")

    _cek_password_baru(password_baru, konfirmasi_password)
    otp.dipakai = True
    user.password_hash = hash_password(password_baru)
    user.token_version += 1  # semua sesi lama keluar
    await db.commit()
    return True
