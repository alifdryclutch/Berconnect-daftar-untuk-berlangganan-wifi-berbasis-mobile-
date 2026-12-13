# Rencana Perbaikan Mockup & Dokumen — Berconnect

> Hasil review 34 mockup terhadap PRD/BRD (1 Des 2026).
> Aturan bisnis di bagian 1.3 sudah **disetujui** (1 Des 2026) dan diterapkan di backend serta BRD/PRD.

---

## PRIORITAS 1 — Fondasi (menentukan skema database & GraphQL)

### 1.1 Kamus Status (Enum) — dipakai SAMA di semua layar, PRD, BRD, dan kode

Aturan: **status tagihan** dan **status jaringan** adalah dua hal berbeda, jangan dicampur
(PRD 5.2 saat ini mencampur "Tercut" ke status tagihan).

#### a) Status Jaringan Pelanggan (`StatusJaringan`)

| Enum | Label UI | Warna badge | Arti |
|---|---|---|---|
| `MENUNGGU_PEMASANGAN` | Menunggu Pemasangan | Abu-abu | Baru daftar, belum dipasang teknisi |
| `AKTIF` | Aktif | Hijau | Internet berjalan |
| `ISOLIR` | Isolir | Merah | Diputus sementara karena belum bayar |
| `PAUSE` | Pause | Biru | Libur langganan (disetujui admin) |
| `BERHENTI` | Berhenti | Abu-abu gelap | Langganan dihentikan, akun tetap ada |

> Kata **"Tercut"** dihapus dari semua layar & dokumen → diganti **"Isolir"**.

Transisi yang sah:

```mermaid
stateDiagram-v2
    [*] --> MENUNGGU_PEMASANGAN: Registrasi
    MENUNGGU_PEMASANGAN --> AKTIF: Teknisi selesai pasang + Admin aktivasi
    AKTIF --> ISOLIR: Lewat jatuh tempo & tagihan belum lunas
    ISOLIR --> AKTIF: Pembayaran di-approve
    AKTIF --> PAUSE: Pengajuan pause disetujui
    PAUSE --> AKTIF: Tanggal selesai pause tercapai
    AKTIF --> BERHENTI: Pengajuan berhenti disetujui
    ISOLIR --> BERHENTI: Admin menghentikan
```

#### b) Status Tagihan (`StatusTagihan`)

| Enum | Label UI | Warna | Arti |
|---|---|---|---|
| `BELUM_BAYAR` | Belum Bayar | Abu-abu | Tagihan terbit, belum ada bukti |
| `MENUNGGU_VERIFIKASI` | Menunggu Verifikasi | Kuning | Bukti sudah diunggah, admin belum cek |
| `LUNAS` | Lunas | Hijau | Di-approve admin |
| `DITOLAK` | Ditolak | Merah | Bukti ditolak, pelanggan harus unggah ulang |

> Ganti semua label lama: `MEMPROSES` (07), `Memproses Verifikasi` (22) → **Menunggu Verifikasi**.

```mermaid
stateDiagram-v2
    [*] --> BELUM_BAYAR: Tagihan terbit
    BELUM_BAYAR --> MENUNGGU_VERIFIKASI: Pelanggan unggah bukti
    MENUNGGU_VERIFIKASI --> LUNAS: Admin approve
    MENUNGGU_VERIFIKASI --> DITOLAK: Admin reject (wajib isi alasan)
    DITOLAK --> MENUNGGU_VERIFIKASI: Pelanggan unggah ulang
```

#### c) Status Tiket Kendala (`StatusTiket`)

| Enum | Label UI | Warna | Arti |
|---|---|---|---|
| `MENUNGGU` | Menunggu Teknisi | Kuning | Tiket dibuat, teknisi belum menerima |
| `DIPROSES` | Diproses | Biru | Teknisi menerima & sedang menangani |
| `SELESAI` | Selesai | Hijau | Laporan pengerjaan terkirim |
| `DIBATALKAN` | Dibatalkan | Abu-abu | Dibatalkan pelanggan/admin |

```mermaid
stateDiagram-v2
    [*] --> MENUNGGU: Pelanggan buat tiket + pilih teknisi
    MENUNGGU --> DIPROSES: Teknisi terima tiket
    MENUNGGU --> MENUNGGU: Admin alihkan ke teknisi lain
    MENUNGGU --> DIBATALKAN: Pelanggan batal / tidak ada respons
    DIPROSES --> SELESAI: Teknisi kirim laporan
```

#### d) Pengajuan Perubahan Langganan

- `JenisPengajuan`: `GANTI_PAKET`, `PAUSE`, `BERHENTI`
- `StatusPengajuan`: `MENUNGGU` (kuning), `DISETUJUI` (hijau), `DITOLAK` (merah, wajib alasan)

#### e) Lainnya

| Enum | Nilai |
|---|---|
| `Role` | `PELANGGAN`, `TEKNISI`, `ADMIN` |
| `StatusTeknisi` | `ONLINE`, `OFFLINE` |
| `StatusVerifikasiLokasi` | `BELUM_DIVERIFIKASI`, `TERVERIFIKASI` |
| `JenisKendala` | `LOS_MERAH` (label: "Lampu LOS Merah / Internet Mati"), `LAMBAT`, `PUTUS_PUTUS`, `LAINNYA` — label yang **sama** dipakai di form (03) dan kartu tiket (14, 15, 25) |

---

### 1.2 Alur Registrasi → Aktivasi Pelanggan (gap terbesar)

Saat ini mockup berhenti di "Daftar Sekarang" — tidak jelas kapan pelanggan punya paket, port ODP, dan router.

```mermaid
sequenceDiagram
    actor P as Pelanggan
    actor A as Admin
    actor T as Teknisi
    P->>Sistem: Registrasi (nama, WA, email, alamat, patokan, GPS, pilih paket)
    Sistem-->>P: Status MENUNGGU_PEMASANGAN (layar baru: "Pendaftaran Diterima")
    A->>Sistem: Tinjau pendaftar baru → tugaskan teknisi pemasangan
    T->>Sistem: Pasang di lokasi → isi Laporan Pemasangan (ODP, Port, Router, SN, foto, material)
    Sistem->>Sistem: Status lokasi → TERVERIFIKASI
    A->>Sistem: Aktivasi pelanggan → status AKTIF, set jatuh tempo pertama
    Sistem-->>P: Notifikasi "Layanan aktif" → Beranda normal
```

Konsekuensi:
- **Registrasi (01):** tambah *Pilih Paket*, *Konfirmasi Password*, checkbox *Setuju S&K*; hapus field "Kode ODP" (pelanggan cukup isi **Patokan**). Pecah alamat jadi Jalan / RT / RW / Kelurahan agar sama dengan Edit Profil.
- **ODP, Port, Router, SN** hanya diisi **Teknisi** (laporan pemasangan) atau **Admin** (edit data teknis). Di Edit Profil pelanggan (11) field ODP/Port jadi **read-only**.
- **Akun Teknisi & Admin** tidak lewat registrasi — dibuat oleh Admin di menu *Kelola Teknisi* / *Kelola Akun Admin*.

### 1.3 Aturan Bisnis ✅ DISETUJUI (1 Des 2026)

| # | Pertanyaan | Keputusan |
|---|---|---|
| 1 | Kapan tagihan bulanan terbit? | Otomatis **H-7** sebelum jatuh tempo |
| 2 | Kapan isolir otomatis? | **H+1** setelah jatuh tempo jika status tagihan `BELUM_BAYAR` atau `DITOLAK` |
| 3 | Sudah unggah bukti tapi admin belum verifikasi saat jatuh tempo? | **Tidak diisolir** selama `MENUNGGU_VERIFIKASI` (grace period, maks 2×24 jam) |
| 4 | Setelah approve? | Tagihan `LUNAS`, jatuh tempo maju **+1 bulan**, jika `ISOLIR` otomatis kembali `AKTIF` |
| 5 | Saat PAUSE, tagihan & countdown? | Countdown **berhenti**; jatuh tempo digeser sebanyak durasi pause; tidak ada tagihan selama pause |
| 6 | Durasi pause maksimal? | **30 hari**, minimal 7 hari, maks 2× per tahun |
| 7 | Aturan H-3 berlaku untuk apa? | **Ganti Paket, Pause, dan Berhenti** (ikut PRD & mockup) → **revisi BRD FR-06** |
| 8 | Ganti paket berlaku kapan? | Mulai **periode berikutnya** (setelah jatuh tempo) |
| 9 | Bolehkah admin "Aktifkan" pelanggan yang belum bayar (07)? | Boleh, **wajib isi alasan** (tercatat di log), mis. janji bayar |
| 10 | Teknisi tidak merespons tiket? | Jika `MENUNGGU` > 30 menit → notifikasi admin untuk alihkan |
| 11 | Pelanggan boleh pilih teknisi di luar sektornya? | Tampilkan teknisi sektor sendiri di atas; sektor lain di bawah |

Rumus final (ganti PRD 5.3):
```
sisa_hari      = jatuh_tempo − hari_ini
batas_H3       = jatuh_tempo − 3 hari
form_terkunci  = hari_ini > batas_H3
isolir_otomatis = hari_ini > jatuh_tempo
                  AND status_tagihan IN (BELUM_BAYAR, DITOLAK)
                  AND status_jaringan = AKTIF
```

---

## PRIORITAS 2 — Layar yang Harus Ditambahkan

### Pelanggan
- [ ] **Pendaftaran Diterima / Menunggu Pemasangan** (setelah registrasi)
- [ ] **Beranda — state ISOLIR** (banner merah, tombol bayar menonjol)
- [ ] **Beranda — state PAUSE** (tanggal aktif kembali, countdown dihentikan)
- [ ] **Status Pembayaran — DITOLAK** (alasan admin + tombol Unggah Ulang)
- [ ] **Status Pembayaran — LUNAS**
- [ ] **Lapor Kendala — tidak ada teknisi online** (empty state + opsi hubungi admin)
- [ ] **Tiket berhasil dibuat** (konfirmasi, status MENUNGGU)

### Teknisi
- [ ] **Tiket Masuk** — detail tiket + tombol **Terima** / **Tolak**
- [ ] **Notifikasi Teknisi**
- [ ] **Chat (sisi teknisi)**
- [ ] **Edit Profil Teknisi** (dari "Kelola Profil" layar 26)
- [ ] **Riwayat Perbaikan Pelanggan** (dari layar 05)
- [ ] **Laporan Pemasangan Baru** (isi ODP, Port, Router, SN, foto) — untuk aktivasi pelanggan

### Admin
- [ ] **Kelola Paket WiFi** (tambah/ubah/nonaktifkan paket & harga) — *use case BRD*
- [ ] **Laporan Keuangan** (pendapatan per bulan, tunggakan) — *use case BRD*
- [ ] **Pendaftar Baru** (tinjau → tugaskan pemasangan → aktivasi)
- [ ] **Lihat Bukti Transfer** (penampil gambar besar)
- [ ] **Dialog Reject Pembayaran** (wajib alasan)
- [ ] **Dialog Konfirmasi Isolir / Aktifkan** (wajib alasan jika aktifkan tanpa bayar)
- [ ] **Detail Tiket & Perbarui Penugasan** (dari layar 32)
- [ ] **Tambah / Detail Teknisi** (buat akun teknisi)
- [ ] **Kelola Akun Admin**
- [ ] **Pengaturan Aplikasi** (rekening bank, info kontak WA admin, teks S&K)
- [ ] **Edit Data Teknis Pelanggan** (Router, SN, ODP, Port, status verifikasi lokasi)
- [ ] *(Opsional)* minimal 1 layout **Web Dashboard** — atau ubah PRD jadi "Mobile Admin"

---

## PRIORITAS 3 — Perbaikan Layar yang Sudah Ada

| Layar | Perbaikan |
|---|---|
| 01 Registrasi | Header "Tukang WiFi" → **Berconnect**; ganti "Lupa Password?" → **"Sudah punya akun? Masuk"**; + konfirmasi password, pilih paket, checkbox S&K; alamat dipecah; hapus Kode ODP |
| 02 Beranda | Promo jadi **carousel** (indikator titik) sesuai PRD |
| 03 Lapor Kendala | Label jenis kendala sesuai enum `JenisKendala` |
| 04 E-Billing | Hapus teks "Kembali" kanan atas (sudah ada ←) |
| 05 Cari Teknisi | OK |
| 06 Laporan | "Status Pengerjaan" → **"Jenis Tindakan"**; badge "BELUM DIUNGGAH" hijau → **abu-abu/kuning**; + tombol **Tambah Material** |
| 07 / 07-1 | **Hapus duplikat 07-1**; label nav samakan dengan 27 (Overview / E-Billing / Teknisi / Broadcast / Pengaturan); "MEMPROSES" → Menunggu Verifikasi; "Home20Mbps" → Home 20 Mbps; ganti prefix nama file "Admin & pemilik" → "Admin" |
| 08 Akun | + opsi ganti foto profil (atau hapus "foto profil" dari PRD 5.1) |
| 09 Login | Hapus tombol back (layar awal) |
| 11 Edit Profil | ODP/Port **read-only**; + tampilkan email (read-only) |
| 12 Ubah Password | Samakan PRD 6.1.4: "POP-UP" → "Layar" |
| 14 Tiket Saya | Hapus tombol back (tab utama); hapus baris "Pelanggan: Rani" (itu diri sendiri); hapus seksi "Riwayat selesai" (duplikat tab Selesai) |
| 15, 16, 18–22, 28, 30, 31 | **Hapus semua catatan desain**: "Contoh tampilan…", "Contoh hari ini", "Snapshot contoh", "Placeholder…", "State alternatif", "contoh form" |
| 17 Riwayat | Hapus tombol back (tab utama) |
| 21 Terkunci H-3 | Hapus salah satu: ← atau tombol "Kembali" |
| 22 Status Bayar | "Memproses Verifikasi" → **Menunggu Verifikasi** |
| 24 S&K | Isi teks S&K resmi; hapus tombol "Kembali" dobel |
| 26 Profil Teknisi | Email terisi (dipakai login); "Log out" → **Keluar Akun** |
| 29 Edit Admin | + Kelurahan, + GPS, + field Router/SN (atau pindah ke layar Data Teknis) |
| 31 Broadcast | + field **tanggal/jam** maintenance; target + opsi **"Semua Pelanggan"**; banner + field **deskripsi**; + daftar banner yang sudah ada |
| 33 Pengaturan | "Logout Aman" → **Keluar Akun** |

### Konsistensi global
- Nama brand: **Berconnect** di semua layar & dokumen (ganti "WiFi Lokal" di BRD/PRD, kecuali nama rekening bila memang begitu).
- Label keluar: **"Keluar Akun"** di semua peran.
- Tab bottom nav (Beranda, Tiket Saya, Riwayat, Akun, Tugas Saya, dst.) **tanpa tombol back**; layar turunan **dengan** tombol back.
- Satu cara kembali per layar (← saja, jangan dobel dengan tombol "Kembali").

---

## Revisi Dokumen yang Diperlukan

| Dokumen | Bagian | Revisi |
|---|---|---|
| BRD | FR-06 | Tambahkan **Ganti Paket** ke aturan H-3 |
| BRD | 7, 8, 9 | Ganti Firebase/Firestore → **FastAPI + GraphQL + PostgreSQL + JWT** (notifikasi real-time lewat GraphQL Subscription, tanpa FCM) |
| BRD | 4.3 | Tambah: Kelola Paket, Laporan Keuangan, Kelola Akun Teknisi, Aktivasi Pelanggan Baru |
| PRD | 3 | Tambah user story: aktivasi pelanggan, teknisi terima tiket, admin kelola paket, laporan keuangan |
| PRD | 5.1 | Hapus "Firestore"/"Firebase Auth" |
| PRD | 5.2 | Pisahkan status tagihan vs status jaringan (pakai enum 1.1) |
| PRD | 5.3 | Ganti dengan rumus final di 1.3 |
| PRD | 6.1.4 | Typo "AKSIS" → "AKSI" |
| PRD | 6.3 | Sebut admin = Mobile (atau tambah layout web) |
