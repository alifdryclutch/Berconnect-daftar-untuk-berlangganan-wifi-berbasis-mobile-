# Berconnect (berconnect)

Aplikasi manajemen pembayaran WiFi, e-billing & penanganan kendala teknisi untuk 3 peran:
Pelanggan, Teknisi, dan Admin.

| Bagian | Teknologi | Status |
|---|---|---|
| Backend | FastAPI + GraphQL (Strawberry) + PostgreSQL, Docker | ✅ lengkap — lihat [`backend/README.md`](backend/README.md) |
| Aplikasi | Flutter + GetX (MVVM) | ✅ Pelanggan · ✅ Teknisi · ✅ Admin |
| Dokumen | BRD, PRD, mockup | [`dokumen/`](dokumen/) |

## Menjalankan

```bash
# 1. Backend (dari folder ini)
docker compose up -d --build

# 2. Aplikasi
flutter pub get
flutter run                                          # emulator Android -> otomatis ke 10.0.2.2:8000
flutter run --dart-define=API_URL=http://192.168.1.10:8000   # HP asli: pakai IP laptop
```

HP asli harus satu jaringan WiFi dengan laptop. Cari IP laptop dengan `ip addr` (mis. `192.168.x.x`).

Akun awal: `admin@berconnect.id` / `admin12345`, teknisi `budi@berconnect.id` / `teknisi123`.
Akun pelanggan dibuat lewat layar **Daftar Akun** di aplikasi. Alur aktivasi lengkap dari aplikasi:
admin **Overview → Pendaftar Baru → Tugaskan Teknisi** → teknisi **Tugas Saya → Terima Tiket →
Isi Laporan Pemasangan** (ODP/Port/Router/SN) → admin **Aktivasi Layanan**.

## Struktur aplikasi (MVVM dengan GetX)

```
lib/
├── main.dart              # inisialisasi service global
├── app/                   # config (alamat API), tema, daftar rute
├── core/                  # klien GraphQL, WebSocket, sesi login, BaseController, widget umum
├── data/
│   ├── models/            # Model + kamus status (label & warna badge)
│   └── repositories/      # Semua query GraphQL (lapisan Model/Repository)
└── modules/               # Per fitur: View (…Page) + ViewModel (…Controller)
    ├── auth/              # login, registrasi, lupa/reset password
    ├── pelanggan/         # beranda, tagihan, tiket & chat, pengajuan H-3, akun
    ├── admin/             # overview, e-billing, pelanggan, pendaftar, H-3, teknisi & tiket, broadcast,
    │                      #   paket, laporan keuangan, akun admin, pengaturan aplikasi & mode demo
    ├── umum/              # notifikasi, S&K, ubah password, kontak admin
    └── teknisi/           # tugas saya, detail tiket, laporan pengerjaan, cari ODP, riwayat, profil
```

## Tes

```bash
flutter analyze
flutter test --tags layar --update-goldens   # tangkapan layar semua layar -> build/layar/*.png
flutter test --tags backend                  # tes kontrak API (backend harus jalan)
# Tes kontrak membuat akun uji (@tes.id) di database. Bersihkan sesudahnya:
docker compose exec -T db psql -U berconnect -d berconnect < backend/tests/bersihkan_data_uji.sql
python3 backend/tests/e2e_test.py            # tes alur bisnis backend (DB baru)
```

## Mode demo (presentasi)

Admin → **Pengaturan → Pengaturan Aplikasi → Mode Demo → Atur Tanggal Simulasi** untuk memajukan
"hari ini" (memperagakan tagihan H-7, aturan H-3, dan isolir otomatis tanpa menunggu).
Kembalikan dengan **Kembali ke tanggal asli**.

## Catatan

- **Tanpa Firebase/Supabase.** Notifikasi dikirim real-time dari server sendiri lewat GraphQL
  subscription `notifikasiBaru` (WebSocket): selama aplikasi terbuka muncul banner dan badge
  langsung bertambah. Saat aplikasi tertutup, notifikasi tersimpan dan terlihat saat dibuka lagi
  (push ke HP yang aplikasinya tertutup di Android butuh FCM, jadi sengaja tidak dipakai).
- **Titik GPS**: tombol "Gunakan lokasi saya" di form Daftar & Edit Profil (paket `geolocator`,
  izin lokasi Android). Tombol "Buka Peta" teknisi menuju titik GPS bila ada, jika tidak, ke alamat.
- Lupa password memakai **OTP 6 digit lewat email**. Isi Gmail App Password di `backend/.env`
  (lihat `backend/.env.example`); sebelum diisi, kode OTP ada di log backend.
