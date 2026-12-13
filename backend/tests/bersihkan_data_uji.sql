-- Hapus akun uji yang dibuat tes kontrak Flutter (email @tes.id).
--   docker compose exec -T db psql -U berconnect -d berconnect < backend/tests/bersihkan_data_uji.sql
BEGIN;
DELETE FROM log_aktivitas WHERE pelanggan_id IN (SELECT id FROM users WHERE email LIKE '%@tes.id');
DELETE FROM pesan_chat WHERE tiket_id IN
  (SELECT id FROM tiket WHERE pelanggan_id IN (SELECT id FROM users WHERE email LIKE '%@tes.id'));
DELETE FROM users WHERE email LIKE '%@tes.id';
DELETE FROM broadcast WHERE target_odp LIKE 'ODP-UJI-%';
-- Notifikasi (mis. milik teknisi/admin) yang merujuk tiket/tagihan/pengajuan uji yang sudah terhapus
DELETE FROM notifikasi WHERE
     (tiket_id IS NOT NULL AND tiket_id NOT IN (SELECT id FROM tiket))
  OR (tagihan_id IS NOT NULL AND tagihan_id NOT IN (SELECT id FROM tagihan))
  OR (pengajuan_id IS NOT NULL AND pengajuan_id NOT IN (SELECT id FROM pengajuan));
DELETE FROM banner WHERE judul LIKE 'Banner Uji %';
DELETE FROM paket WHERE nama LIKE 'Paket Uji %'
  AND id NOT IN (SELECT paket_id FROM pelanggan UNION SELECT paket_id FROM tagihan)
  AND id NOT IN (SELECT paket_berikutnya_id FROM pelanggan WHERE paket_berikutnya_id IS NOT NULL)
  AND id NOT IN (SELECT paket_tujuan_id FROM pengajuan WHERE paket_tujuan_id IS NOT NULL);
-- Hitung ulang rating teknisi dari ulasan yang tersisa (kembali ke nilai seed jika tidak ada).
UPDATE teknisi t SET rating = COALESCE(
  (SELECT avg(rating) FROM tiket WHERE teknisi_id = t.user_id AND rating IS NOT NULL),
  CASE (SELECT email FROM users WHERE id = t.user_id)
    WHEN 'budi@berconnect.id' THEN 4.8 WHEN 'ahmad@berconnect.id' THEN 4.9 ELSE 0 END);
COMMIT;
