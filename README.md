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

## Deploy production (PC sendiri + Cloudflare Tunnel)

Backend dijalankan di PC (Fedora + Docker) dan dibuka ke internet lewat Cloudflare Tunnel
di **https://api.berconnect.my.id**. Tidak ada port yang dibuka di router/PC: database tidak
punya port keluar, dan API hanya bisa dicapai lewat tunnel (Public hostname
`api.berconnect.my.id` → `http://api:8000`).

### 1. Isi token tunnel (`.env` di folder proyek)

```bash
cp .env.example .env
nano .env        # isi TUNNEL_TOKEN=<token dari dashboard Cloudflare>
chmod 600 .env
```

`.env` dan `backend/.env` sudah ada di `.gitignore`, jadi tidak akan ter-push.

### 2. Atur `backend/.env` untuk production

| Variabel | Nilai production |
|---|---|
| `JWT_SECRET` | String acak panjang, buat dengan `openssl rand -hex 32`. **Jangan** pakai nilai dev. |
| `ADMIN_PASSWORD` | Password admin yang kuat (min. 12 karakter, campuran). |
| `SEED_DEMO`, `MODE_DEMO` | Tidak perlu diubah: `compose.prod.yaml` selalu memaksa keduanya `false`. |
| `SMTP_USER`, `SMTP_PASSWORD`, `SMTP_FROM` | Tetap diisi agar OTP lupa password terkirim. |

Catatan:
- Akun admin (`ADMIN_EMAIL` / `ADMIN_PASSWORD`) **hanya dibuat saat database masih kosong**.
  Mengubah `ADMIN_PASSWORD` sesudahnya tidak mengganti password admin yang sudah ada;
  ganti lewat menu Ubah Password di aplikasi.
- Server production **menolak menyala** kalau `JWT_SECRET` masih bawaan/kurang dari 32 karakter
  atau `ADMIN_PASSWORD` masih `admin12345`/kurang dari 10 karakter (lihat `docker compose -f compose.prod.yaml logs api`).
- Keamanan production (otomatis karena `MODE_DEMO=false`): halaman GraphiQL di `/graphql`,
  introspection, dan `/docs` dimatikan; login dikunci 5 menit setelah 5 kali salah password
  (`LOGIN_MAKS_PERCOBAAN`, `LOGIN_KUNCI_MENIT`).
- Mengganti `JWT_SECRET` membuat semua sesi login lama tidak berlaku (pengguna login ulang).
- `compose.yaml` (dev) dan `compose.prod.yaml` membaca **file `backend/.env` yang sama**.
  Mode Demo dan akun demo tetap aktif di dev karena hanya dimatikan di `compose.prod.yaml`.
- `compose.prod.yaml` memakai nama proyek `berconnect-prod`, sehingga database production
  **terpisah** dari database dev (volume `berconnect-prod_pgdata`).

### 3. Jalankan

```bash
docker compose -f compose.prod.yaml up -d --build
docker compose -f compose.prod.yaml ps
```

Semua service memakai `restart: unless-stopped`, jadi ikut menyala lagi setelah PC restart
(selama service Docker aktif: `sudo systemctl enable --now docker`).

Memperbarui backend setelah ada perubahan kode:

```bash
docker compose -f compose.prod.yaml up -d --build api
```

### 4. Cek log & koneksi

```bash
docker compose -f compose.prod.yaml logs -f tunnel   # cari "Registered tunnel connection"
docker compose -f compose.prod.yaml logs -f api
curl -s https://api.berconnect.my.id/graphql -H 'content-type: application/json' \
  -d '{"query":"{__typename}"}'                     # harus: {"data":{"__typename":"Query"}}
```

### 5. Build APK release

Build release otomatis memakai `https://api.berconnect.my.id` (lihat `lib/app/config.dart`;
mode debug tetap ke `10.0.2.2` / `127.0.0.1`).

```bash
flutter build apk --release
# hasil: build/app/outputs/flutter-apk/app-release.apk
```

Server lain bisa dipakai tanpa ubah kode:
`flutter build apk --release --dart-define=API_URL=https://alamat-lain`.

APK release saat ini masih ditandatangani dengan **debug key** (`android/app/build.gradle.kts`):
cukup untuk dipasang manual/demo, tetapi untuk Play Store perlu keystore sendiri.

## Catatan

- **Tanpa Firebase/Supabase.** Notifikasi dikirim real-time dari server sendiri lewat GraphQL
  subscription `notifikasiBaru` (WebSocket): selama aplikasi terbuka muncul banner dan badge
  langsung bertambah. Saat aplikasi tertutup, notifikasi tersimpan dan terlihat saat dibuka lagi
  (push ke HP yang aplikasinya tertutup di Android butuh FCM, jadi sengaja tidak dipakai).
- **Titik GPS**: tombol "Gunakan lokasi saya" di form Daftar & Edit Profil (paket `geolocator`,
  izin lokasi Android). Tombol "Buka Peta" teknisi menuju titik GPS bila ada, jika tidak, ke alamat.
- Lupa password memakai **OTP 6 digit lewat email**. Isi Gmail App Password di `backend/.env`
  (lihat `backend/.env.example`); sebelum diisi, kode OTP ada di log backend.
