# Teks Revisi BRD & PRD — Berconnect

> Teks pengganti siap tempel ke dokumen sumber (Word/Google Docs).
> Setiap bagian ditandai **GANTI** (ganti seluruh isi bagian), **TAMBAH** (sisipkan), atau **UBAH** (ubah sebagian).
> Isi disesuaikan dengan backend yang sudah dibangun (FastAPI + GraphQL).
> Aturan bisnis bertanda ⚠️ sudah **disetujui** (1 Des 2026). Revisi ini sudah diterapkan ke file Word BRD/PRD.

**Perubahan global (seluruh BRD & PRD):**
- Nama produk "WiFi Lokal" → **Berconnect** (kecuali nama pemilik rekening bila memang begitu).
- Kata status **"Tercut"** → **"Isolir"**.
- Kata **"Firestore"**, **"Firebase Authentication"**, **"Firebase Storage"** dihapus. FCM juga dihapus (13 Des 2026, permintaan dosen: tanpa Firebase/Supabase): notifikasi real-time lewat GraphQL Subscription di server sendiri.

---

# A. BRD

## BRD 4.1 — Modul Aplikasi Pelanggan (TAMBAH 1 butir)

- Pemantauan status pendaftaran: setelah registrasi, akun berstatus *Menunggu Pemasangan* hingga teknisi selesai memasang perangkat dan Admin melakukan aktivasi.

## BRD 4.2 — Modul Aplikasi Teknisi (TAMBAH 2 butir)

- Menerima atau menolak tiket yang ditugaskan; tiket yang ditolak dikembalikan ke Admin untuk dialihkan.
- Pelaporan pemasangan pelanggan baru: mengisi data teknis (ID ODP, Port, tipe Router, Serial Number) beserta foto dan material.

## BRD 4.3 — Modul Dashboard Admin (TAMBAH 5 butir)

- Kelola Paket WiFi: menambah, mengubah harga/kecepatan, dan menonaktifkan paket.
- Laporan Keuangan: rekap tagihan per bulan (total ditagih, lunas, menunggu verifikasi, tunggakan).
- Aktivasi Pelanggan Baru: meninjau pendaftar, menugaskan teknisi pemasangan, lalu mengaktifkan layanan.
- Kelola Akun Teknisi & Admin: membuat akun, mengubah sektor, menonaktifkan akun.
- Pengaturan Aplikasi: rekening pembayaran, nomor WhatsApp admin, dan teks Syarat & Ketentuan.

## BRD 6 — Persyaratan Fungsional

### FR-06 (GANTI)

> **FR-06 (Proteksi Aturan H-3):** Sistem mengunci pengajuan **Ganti Paket, Pause/Libur, dan Berhenti Berlangganan** jika diajukan setelah batas H-3 (tanggal jatuh tempo dikurangi 3 hari). Setiap pengajuan yang lolos validasi memerlukan persetujuan Admin.

### FR baru (TAMBAH setelah FR-10)

> **FR-11 (Aktivasi Pelanggan Baru):** Pelanggan yang baru mendaftar berstatus *Menunggu Pemasangan*. Admin menugaskan teknisi pemasangan; teknisi mengisi data teknis (ODP, Port, Router, Serial Number); setelah itu Admin mengaktifkan layanan dan menetapkan jatuh tempo pertama.
>
> **FR-12 (Kelola Paket & Laporan Keuangan):** Admin dapat mengelola daftar paket beserta harganya dan melihat laporan keuangan bulanan.
>
> **FR-13 (Tagihan & Isolir Otomatis):** Sistem menerbitkan tagihan bulanan secara otomatis sebelum jatuh tempo dan mengisolir layanan yang belum lunas setelah jatuh tempo terlewati.
>
> **FR-14 (Notifikasi):** Sistem mengirim notifikasi in-app dan push notification untuk tagihan baru, hasil verifikasi pembayaran, status tiket, hasil pengajuan, dan broadcast.

## BRD 7 — Persyaratan Non-Fungsional (GANTI)

- **Keamanan Sesi & Data:** Autentikasi menggunakan **JSON Web Token (JWT)** yang diterbitkan backend FastAPI. Password disimpan dalam bentuk hash (Argon2). Hak akses dibatasi per peran (RBAC: Pelanggan, Teknisi, Admin) dan diperiksa di setiap endpoint. Mengubah atau mereset password otomatis membatalkan seluruh sesi lama.
- **Real-time Performance:** Chat pelanggan–teknisi berjalan real-time melalui **GraphQL Subscription (WebSocket)**. Perubahan status teknisi (Online/Offline) dan profil langsung tersimpan dan terbaca pada permintaan berikutnya.
- **Validasi Data:** Upload foto dibatasi format JPG/PNG/WebP dengan ukuran maksimal 5 MB. Nomor WhatsApp, email, dan RT/RW divalidasi di server.
- **Kompatibilitas:** Aplikasi mobile berjalan di perangkat Android minimal versi 7.0 (Nougat).
- **Portabilitas:** Backend dan database dijalankan dalam container **Docker** sehingga lingkungan pengembangan dan server identik.

## BRD 8 — Arsitektur Tingkat Tinggi & Stack Teknologi (GANTI tabel)

| Komponen | Teknologi | Keterangan / Fungsi |
|---|---|---|
| Frontend Mobile App | Flutter (Dart) | Aplikasi Android untuk Pelanggan, Teknisi, dan Admin. |
| Arsitektur App | MVVM (Model-View-ViewModel) | Pemisahan UI (Views) dan pengelola data/sesi (ViewModels). |
| Backend API | Python **FastAPI** | Server aplikasi dan logika bisnis (tagihan, isolir, aturan H-3, tiket). |
| Bahasa API | **GraphQL** (Strawberry) | Satu endpoint `/graphql`; aplikasi meminta data sesuai kebutuhan layar. Subscription untuk chat real-time. |
| Database | **PostgreSQL** | Penyimpanan terpusat data pengguna, pelanggan, tagihan, tiket, dan pengajuan. |
| Autentikasi | **JWT** + hash password Argon2 | Login/logout dan pembatasan hak akses per peran. |
| Penyimpanan File | Penyimpanan server (volume Docker) | Foto bukti bayar, foto pengerjaan, dan banner promo. |
| Notifikasi Real-time | GraphQL Subscription (WebSocket) | Notifikasi seketika dari server FastAPI sendiri, tanpa layanan pihak ketiga (tanpa Firebase/Supabase). |
| Deployment | **Docker Compose** | Menjalankan backend dan database sebagai container. |
| Migrasi Database | Alembic | Pengelolaan perubahan struktur tabel. |

## BRD 9 — Aturan Operasional & Mitigasi Risiko (UBAH baris 2, TAMBAH 2 baris)

| Risiko Potensial | Dampak Bisnis | Langkah Mitigasi Sistem |
|---|---|---|
| Pembaruan alamat palsu saat edit profil | Teknisi salah lokasi | Perubahan alamat otomatis mengubah status lokasi menjadi *Belum Diverifikasi* hingga dicek ulang oleh Admin/Teknisi. |
| Sesi login tidak keluar saat ganti HP | Kebocoran akun | **Logout menghapus token di perangkat dan mencabut pendaftaran push notification. Mengubah password otomatis mengakhiri sesi di semua perangkat lain.** |
| Bukti bayar palsu/editan | Kerugian finansial | Admin wajib verifikasi mutasi rekening sebelum klik Approve; penolakan wajib disertai alasan. |
| *(baru)* Admin mengaktifkan/mengisolir pelanggan tanpa dasar | Kerugian & sengketa | Setiap perubahan status manual wajib mengisi alasan dan tercatat di log aktivitas. |
| *(baru)* Tiket tidak direspons teknisi | Pelanggan kecewa | Tiket yang belum diterima dalam 30 menit memicu pengingat ke Admin untuk dialihkan ⚠️. |

## BRD 10 — Diagram Use Case (UBAH)

Tambahkan use case berikut pada diagram:
- Teknisi: **Menerima/Menolak Tiket**, **Melaporkan Pemasangan**.
- Admin: **Mengaktivasi Pelanggan Baru** (include: *Menugaskan Teknisi Pemasangan*), **Mengelola Akun Teknisi**.

---

# B. PRD

## PRD 1.1 — Latar Belakang Produk (UBAH kalimat pertama)

> Aplikasi manajemen WiFi lokal ini dikembangkan menggunakan **Flutter (MVVM) dengan backend FastAPI dan GraphQL** untuk memenuhi operasional penagihan dan teknisi.

## PRD 1.3 — Target Pengguna (UBAH butir 3)

> Admin & Pemilik Usaha (**Aplikasi Mobile Admin**; versi Web Dashboard menjadi pengembangan berikutnya)

*(Atau tetap "Web Dashboard" jika memang akan dibuat — tetapi mockup saat ini seluruhnya berukuran ponsel.)*

## PRD 3 — User Stories (TAMBAH)

| ID | Aktor | User Story | Kriteria Penerimaan |
|---|---|---|---|
| US-13 | Admin | Sebagai Admin, saya ingin menugaskan teknisi untuk pemasangan pelanggan baru lalu mengaktifkan layanannya. | Aktivasi hanya bisa dilakukan setelah data ODP/Port/Router diisi teknisi; status menjadi Aktif dan jatuh tempo pertama tersimpan. |
| US-14 | Teknisi | Sebagai Teknisi, saya ingin menerima atau menolak tiket yang ditugaskan. | Tiket diterima berstatus Diproses; tiket ditolak kembali ke Admin dengan alasan. |
| US-15 | Admin | Sebagai Admin, saya ingin mengelola paket dan harga. | Paket baru/berubah langsung tampil di form registrasi & ganti paket. |
| US-16 | Admin | Sebagai Admin, saya ingin melihat laporan keuangan bulanan. | Tampil total ditagih, lunas, menunggu verifikasi, dan tunggakan per bulan. |
| US-17 | Pelanggan | Sebagai Pelanggan, saya ingin mengunggah ulang bukti bayar jika ditolak. | Alasan penolakan tampil; status kembali Menunggu Verifikasi setelah unggah ulang. |

## PRD 4 — Product Backlog (TAMBAH baris)

| Fitur (Backlog) | Prioritas | Iterasi | Output Modul |
|---|---|---|---|
| Aktivasi Pelanggan Baru | High | Iterasi 2 | Penugasan pemasangan, laporan pemasangan, aktivasi |
| Kelola Paket & Laporan Keuangan | Medium | Iterasi 4 | CRUD paket, rekap keuangan bulanan |

## PRD 5.1 — Dashboard Akun & Profil (UBAH butir B, C, D)

- **B. Form Edit Profil / Data Pribadi:** Pengguna dapat mengubah Nama, Nomor WA, Alamat (Jalan, RT, RW, Kelurahan), Patokan, dan titik GPS. Tombol 'Simpan Perubahan' memperbarui **database server**. Data teknis (ID ODP, Port, Router) **hanya dapat diubah Teknisi/Admin** dan tampil sebagai informasi saja bagi pelanggan. Perubahan alamat membuat status lokasi menjadi *Belum Diverifikasi*.
- **C. Fitur Ubah Password:** Pengguna memasukkan Password Lama, Password Baru (minimal 8 karakter), dan Konfirmasi Password Baru. **Server** memvalidasi password lama dan kecocokan konfirmasi. Setelah berhasil, sesi di perangkat lain otomatis berakhir.
- **D. Mekanisme Logout / Keluar Sesi:** Tombol **'Keluar Akun'** di bagian bawah layar profil. Memunculkan dialog konfirmasi: 'Apakah Anda yakin ingin keluar?'. Jika Ya, token sesi dihapus dari perangkat, pendaftaran push notification dicabut, dan pengguna diarahkan ke Layar Login.

## PRD 5.2 — Pencarian Pelanggan (UBAH butir B)

- **B. Hasil Search (Admin):** Menampilkan ringkasan akun, **status jaringan** (Aktif / Isolir / Pause / Berhenti / Menunggu Pemasangan), **status tagihan berjalan** (Belum Bayar / Menunggu Verifikasi / Lunas / Ditolak), riwayat pembayaran, serta tombol pintas Isolir/Aktifkan.

## PRD 5.3 — Logika Countdown & Aturan H-3 (GANTI)

**Kamus status:**

| Status Jaringan | Status Tagihan | Status Tiket |
|---|---|---|
| Menunggu Pemasangan, Aktif, Isolir, Pause, Berhenti | Belum Bayar, Menunggu Verifikasi, Lunas, Ditolak | Menunggu Teknisi, Diproses, Selesai, Dibatalkan |

**A. Logika Countdown & Tagihan (prabayar):**
```
Sisa Hari        = Tanggal Jatuh Tempo − Tanggal Hari Ini
Tagihan terbit   = otomatis pada H-7 sebelum jatuh tempo ⚠️
Isolir otomatis  = Hari Ini > Jatuh Tempo DAN status tagihan Belum Bayar / Ditolak
Masa tenggang    = jika bukti bayar sudah diunggah (Menunggu Verifikasi),
                   isolir ditunda sampai H+2 ⚠️
Setelah Lunas    = jatuh tempo maju 1 bulan; jika terisolir, layanan aktif kembali
```

**B. Logika H-3:**
```
Batas Pengajuan = Tanggal Jatuh Tempo − 3 Hari
Jika Tanggal Pengajuan > Batas Pengajuan → form dikunci + pesan edukasi
Berlaku untuk: Ganti Paket, Pause/Libur, Berhenti Berlangganan
```

**C. Dampak pengajuan yang disetujui Admin:**
- **Ganti Paket:** berlaku mulai periode berikutnya; tagihan yang belum dibayar ikut menyesuaikan harga paket baru ⚠️.
- **Pause/Libur:** durasi 7–30 hari, maksimal 2× per tahun ⚠️; selama pause tidak ada tagihan dan jatuh tempo digeser sebanyak durasi pause.
- **Berhenti:** layanan berakhir pada tanggal jatuh tempo; tagihan periode tersebut dibatalkan; akun tidak dihapus.

## PRD 6.1.4 — Layar Dashboard Akun (UBAH)

- Typo `[TOMBOL AKSIS KELUAR]` → `[TOMBOL AKSI KELUAR]`.
- `[ POP-UP FORM UBAH PASSWORD ]` → `[ LAYAR UBAH PASSWORD ]` (sesuai mockup 12).

## PRD 6.3 — Modul Admin (UBAH judul)

> **6.3 Modul Admin & Pemilik Usaha (Aplikasi Mobile Admin)**

## PRD 7 — Kriteria Penerimaan Produk (TAMBAH)

- Pelanggan baru tidak dapat menggunakan fitur tagihan, tiket, dan pengajuan sebelum diaktivasi Admin.
- Tagihan terbit otomatis dan layanan terisolir otomatis sesuai aturan di 5.3.
- Setiap penolakan (pembayaran, pengajuan, tiket) dan perubahan status manual oleh Admin wajib disertai alasan.
- Status pada seluruh layar menggunakan istilah baku di kamus status (5.3).

---

## Checklist revisi

- [ ] Ganti istilah global (Berconnect, Isolir, hapus Firebase/Firestore)
- [ ] BRD 4.1, 4.2, 4.3
- [ ] BRD 6 (FR-06 + FR-11 s.d. FR-14)
- [ ] BRD 7, 8, 9
- [ ] BRD 10 (diagram use case)
- [ ] PRD 1.1, 1.3
- [ ] PRD 3 (US-13 s.d. US-17), PRD 4
- [ ] PRD 5.1, 5.2, 5.3
- [ ] PRD 6.1.4, 6.3
- [ ] PRD 7
- [x] Konfirmasi aturan bertanda ⚠️ ke dosen/pemilik usaha (disetujui 1 Des 2026)
