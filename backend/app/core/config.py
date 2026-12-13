from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = "postgresql+asyncpg://berconnect:berconnect@localhost:5432/berconnect"
    jwt_secret: str = "dev-secret-ganti-di-production"  # = JWT_SECRET_BAWAAN
    jwt_expire_minutes: int = 60 * 24 * 7  # 7 hari
    reset_token_expire_minutes: int = 30
    timezone: str = "Asia/Jakarta"

    admin_email: str = "admin@berconnect.id"
    admin_password: str = "admin12345"
    seed_demo: bool = True
    # Mode demo: admin boleh mengatur "tanggal simulasi" untuk memperagakan
    # countdown, H-3, dan isolir otomatis. WAJIB false di production.
    mode_demo: bool = True

    # Upload file
    upload_dir: str = "/code/uploads"
    upload_max_mb: int = 5

    # Email (SMTP) untuk kode OTP lupa password. Kosong = kode ditulis ke log (development).
    # Gmail: smtp.gmail.com:587 + App Password (Google Account > Security > App passwords).
    smtp_host: str = "smtp.gmail.com"
    smtp_port: int = 587
    smtp_user: str | None = None
    smtp_password: str | None = None
    smtp_from: str | None = None  # mis. "Berconnect <akun@gmail.com>"; default = smtp_user

    # OTP lupa password
    otp_berlaku_menit: int = 10
    otp_maks_percobaan: int = 5
    otp_jeda_kirim_ulang_detik: int = 60

    # Batas login: setelah N kali salah password, email dikunci selama M menit
    login_maks_percobaan: int = 5
    login_kunci_menit: int = 5

    # ---- Aturan bisnis (PERBAIKAN_MOCKUP.md 1.3) — DISETUJUI 1 Des 2026 ----
    tagihan_terbit_hari_sebelum: int = 7     # #1 tagihan terbit H-7
    grace_verifikasi_hari: int = 2           # #3 bukti menunggu verifikasi: isolir ditunda maks 2 hari
    batas_pengajuan_hari: int = 3            # #7 aturan H-3
    pause_min_hari: int = 7                  # #6
    pause_maks_hari: int = 30                # #6
    pause_maks_per_tahun: int = 2            # #6
    tiket_pengingat_menit: int = 30          # #10 tiket MENUNGGU > 30 menit -> ingatkan admin
    laporan_edit_jam: int = 24               # teknisi boleh mengoreksi laporan s.d. 24 jam setelah selesai


JWT_SECRET_BAWAAN = "dev-secret-ganti-di-production"

settings = Settings()


def cek_production(s: Settings) -> None:
    """Production (MODE_DEMO=false) wajib memakai JWT_SECRET acak dan ADMIN_PASSWORD kuat;
    kalau tidak, server menolak menyala.
    JWT_SECRET bawaan diketahui publik -> siapa pun bisa membuat token admin palsu."""
    if s.mode_demo:
        return
    if s.jwt_secret == JWT_SECRET_BAWAAN or len(s.jwt_secret) < 32:
        raise RuntimeError(
            "JWT_SECRET masih bawaan/terlalu pendek. Isi backend/.env dengan nilai acak "
            "(mis. `openssl rand -hex 32`) sebelum menjalankan production (MODE_DEMO=false)."
        )
    if s.admin_password == "admin12345" or len(s.admin_password) < 10:
        raise RuntimeError(
            "ADMIN_PASSWORD masih bawaan/terlalu pendek. Isi backend/.env dengan password kuat "
            "sebelum menjalankan production (MODE_DEMO=false)."
        )
