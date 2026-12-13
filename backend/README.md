# Backend Berconnect

FastAPI + Strawberry GraphQL + PostgreSQL, dijalankan dengan Docker Compose.

## Menjalankan

```bash
# dari root proyek (folder berconnect/)
cp -n backend/.env.example backend/.env   # sekali saja, lalu ganti JWT_SECRET
docker compose up -d --build              # start db + api (migrasi otomatis jalan)
docker compose logs -f api                # lihat log
docker compose down                       # stop (data tetap ada)
docker compose down -v                    # stop + HAPUS database & file upload
```

| Alamat | Fungsi |
|---|---|
| http://localhost:8000/graphql | API GraphQL + GraphiQL (coba query di browser) |
| ws://localhost:8000/graphql | Subscription chat (protokol `graphql-transport-ws`) |
| `POST` http://localhost:8000/upload | Upload foto (JPG/PNG/WebP, maks 5 MB) |
| http://localhost:8000/uploads/... | File hasil upload |
| http://localhost:8000/health | Health check |

Kode di `backend/app/` otomatis reload saat diubah.

## Akun awal (seed)

| Peran | Email | Password |
|---|---|---|
| Admin | admin@berconnect.id | admin12345 |
| Teknisi (demo) | budi@berconnect.id | teknisi123 |
| Teknisi (demo) | ahmad@berconnect.id | teknisi123 |

Pelanggan dibuat lewat mutation `register`. Teknisi/Admin baru dibuat Admin (`tambahTeknisi`, `tambahAdmin`).

## Cara pakai dari aplikasi

1. **Login** → simpan `token`. Kirim di setiap request: `Authorization: Bearer <token>`.
2. **Upload foto**: `POST /upload` (multipart, field `file`, header Authorization) → dapat `{"url": "/uploads/..."}`
   → kirim `url` itu ke mutation (`unggahBuktiBayar`, `selesaikanTiket`, `simpanBanner`).
3. **Chat real-time**: subscription `pesanBaru(tiketId)`; token dikirim di `connection_init` payload:
   `{"Authorization": "Bearer <token>"}`.
4. **Notifikasi real-time**: subscription `notifikasiBaru { kategori judul isi tiketId tagihanId pengajuanId }`
   dengan token di `connection_init` yang sama. Tidak memakai Firebase/FCM.
5. **Error**: pesan di `errors[0].message` sudah berbahasa Indonesia dan aman ditampilkan ke pengguna.

## Daftar API per peran

Skema lengkap + dokumentasi: buka GraphiQL → tombol *Docs*.

| Peran | Query | Mutation |
|---|---|---|
| Publik | `daftarPaket`, `pengaturan` (rekening, WA admin, S&K), `daftarBanner` | `register`, `login`, `mintaResetPassword`, `resetPassword` |
| Semua (login) | `me`, `notifikasiSaya`, `jumlahNotifikasiBelumDibaca` | `updateProfil`, `ubahPassword`, `tandaiDibaca`, `daftarkanPerangkat`, `hapusPerangkat` |
| Pelanggan | `tagihanAktif`, `tagihanSaya`, `statusPengajuan` (H-3), `pengajuanSaya`, `teknisiOnline`, `tiketSaya`, `tiket`, `pesanTiket` | `unggahBuktiBayar`, `buatTiket`, `batalkanTiket`, `beriUlasan`, `kirimPesan`, `ajukanPerubahan`, `batalkanPengajuan` |
| Teknisi | `tiketSaya`, `ringkasanTugas`, `cariPelanggan`, `pelangganDetail`, `daftarOdp`, `pesanTiket` | `ubahStatusTeknisi`, `terimaTiket`, `tolakTiket`, `selesaikanTiket`, `verifikasiLokasi`, `kirimPesan` |
| Admin | `ringkasanAdmin`, `laporanKeuangan`, `cariPelanggan`, `daftarTagihan`, `daftarPengajuan`, `semuaTiket`, `daftarTeknisi`, `daftarAdmin`, `semuaPaket`, `riwayatBroadcast`, `logPelanggan` | `setujuiPembayaran`, `tolakPembayaran`, `setujuiPengajuan`, `tolakPengajuan`, `tugaskanPemasangan`, `aktivasiPelanggan`, `adminUpdatePelanggan`, `ubahStatusJaringan`, `alihkanTiket`, `simpanPaket`, `tambahTeknisi`, `ubahTeknisi`, `tambahAdmin`, `ubahStatusAkun`, `simpanBanner`, `hapusBanner`, `kirimBroadcast`, `ubahPengaturan`, `jalankanJobHarian`, `aturTanggalSimulasi` |

## Alur bisnis utama

- **Aktivasi pelanggan**: `register` (MENUNGGU_PEMASANGAN) → admin `tugaskanPemasangan` → teknisi
  `terimaTiket` + `selesaikanTiket` (isi ODP/Port/Router/SN) → admin `aktivasiPelanggan` (AKTIF).
- **Tagihan (prabayar)**: terbit otomatis H-7 → pelanggan `unggahBuktiBayar` → admin setujui/tolak.
  Lunas → jatuh tempo maju 1 bulan, isolir dibuka.
- **Isolir otomatis**: H+1 jika belum lunas; jika bukti sudah diunggah tapi belum diverifikasi, ditunda 2 hari.
- **H-3**: ganti paket / pause / berhenti hanya bisa diajukan sampai jatuh tempo − 3 hari, lalu disetujui admin.
  Ganti paket berlaku periode berikutnya; pause menggeser jatuh tempo; berhenti berlaku saat jatuh tempo.
- **Tiket**: pelanggan pilih teknisi ONLINE → teknisi terima → selesaikan dengan laporan + foto + material
  → pelanggan beri ulasan (rating teknisi dihitung ulang). Tiket menunggu > 30 menit → admin diingatkan.

Job harian (tagihan, isolir, pause, berhenti) berjalan otomatis setiap hari.

## Mode demo (untuk presentasi)

Dengan `MODE_DEMO=true`, admin bisa "memajukan waktu":

```graphql
mutation { aturTanggalSimulasi(tanggal: "2026-12-25") { tagihanTerbit isolir pauseMulai } }
mutation { aturTanggalSimulasi(tanggal: null) { tagihanTerbit } }   # kembali ke tanggal asli
```

Semua countdown, aturan H-3, dan isolir mengikuti tanggal simulasi. **Matikan di production.**

## Aturan bisnis yang bisa diatur

Nilai default sudah **disetujui** (1 Des 2026; lihat `dokumen/PERBAIKAN_MOCKUP.md` bagian 1.3) dan tetap bisa diubah
lewat `backend/.env` tanpa mengubah kode — daftar variabelnya ada di `.env.example`.

## Migrasi database (Alembic)

Struktur tabel dikelola Alembic; `alembic upgrade head` otomatis jalan saat container start.
Setelah mengubah model di `app/models/`:

```bash
docker compose exec api alembic revision --autogenerate -m "deskripsi perubahan"
docker compose exec api alembic upgrade head
```

Periksa file migrasi yang dihasilkan sebelum commit (autogenerate tidak mendeteksi semua hal,
mis. sequence dan enum yang dipakai bersama).

## Tes

```bash
docker compose down -v && docker compose up -d --build   # DB baru
python3 backend/tests/e2e_test.py                          # 69 pengecekan alur bisnis
```

## Struktur

```
backend/
├── app/
│   ├── main.py          # FastAPI + router /graphql, /upload, /uploads
│   ├── scheduler.py     # job harian & pengingat tiket
│   ├── seed.py          # data awal
│   ├── upload.py        # endpoint upload foto
│   ├── core/            # config (aturan bisnis), database, keamanan, clock (tanggal simulasi)
│   ├── models/          # tabel database + enums.py (kamus status baku)
│   ├── services/        # logika bisnis: langganan (tagihan/isolir/H-3), notifikasi, email, pubsub
│   └── gql/             # GraphQL: schema, types, resolver per modul
├── migrations/          # Alembic
└── tests/e2e_test.py
```

## Belum tersedia / catatan

- **Email OTP lupa password**: kode 6 digit dikirim lewat Gmail SMTP bila `SMTP_USER` &
  `SMTP_PASSWORD` (App Password) diisi di `backend/.env`. Tanpa itu, kode ditulis ke log:
  `docker compose logs api | grep "Kode OTP"`. Tes: `python3 backend/tests/otp_test.py`.
- **Notifikasi** tidak memakai Firebase/FCM: disimpan di tabel `notifikasi` dan dikirim lewat
  subscription `notifikasiBaru` setelah transaksi commit. Aplikasi yang tertutup melihatnya saat dibuka.
- **File upload** bisa diakses siapa pun yang tahu URL-nya (nama acak, sulit ditebak).
- Chat & notifikasi real-time memakai broker di memori: cukup untuk 1 server; >1 server perlu Redis.
- Pelanggan belum punya "sektor", jadi daftar teknisi online diurutkan berdasarkan rating saja (aturan #11).
