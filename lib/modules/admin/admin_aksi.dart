import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/api/api_client.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/repositories/admin_repository.dart';
import 'admin_dialogs.dart';

/// Aksi admin yang dipakai di beberapa layar. Semua mengembalikan true jika berhasil.

Future<bool> _coba(Future<void> Function() aksi, String sukses) async {
  try {
    await aksi();
    tampilSukses(sukses);
    return true;
  } on ApiException catch (e) {
    tampilError(e.message);
  } catch (e) {
    tampilError('Terjadi kesalahan. ($e)');
  }
  return false;
}

AdminRepository get _repo => Get.find<AdminRepository>();

/// Isolir (dari AKTIF) atau aktifkan kembali (dari ISOLIR/PAUSE). Alasan wajib (aturan #9).
Future<bool> ubahStatusPelanggan(
  int pelangganId,
  String nama,
  String statusSekarang,
) async {
  final aktifkan = statusSekarang != 'AKTIF';
  final alasan = await mintaAlasan(
    judul: aktifkan ? 'Aktifkan layanan $nama?' : 'Isolir layanan $nama?',
    pesan: aktifkan
        ? 'Mengaktifkan tanpa pembayaran akan dicatat di log aktivitas.'
        : 'Koneksi pelanggan akan diputus sampai diaktifkan kembali.',
    labelTombol: aktifkan ? 'Aktifkan' : 'Isolir',
    hint: aktifkan
        ? 'Contoh: janji bayar tanggal 28'
        : 'Contoh: menunggak 2 bulan',
    bahaya: !aktifkan,
  );
  if (alasan == null) return false;
  return _coba(
    () => _repo.ubahStatusJaringan(
      pelangganId,
      aktifkan ? 'AKTIF' : 'ISOLIR',
      alasan,
    ),
    aktifkan ? 'Layanan diaktifkan.' : 'Layanan diisolir.',
  );
}

Future<bool> hentikanLangganan(int pelangganId, String nama) async {
  final alasan = await mintaAlasan(
    judul: 'Hentikan langganan $nama?',
    pesan: 'Status menjadi Berhenti. Akun pelanggan tidak dihapus.',
    labelTombol: 'Hentikan',
  );
  if (alasan == null) return false;
  return _coba(
    () => _repo.ubahStatusJaringan(pelangganId, 'BERHENTI', alasan),
    'Langganan dihentikan.',
  );
}

Future<bool> setujuiBayar(Tagihan t) async {
  final ya = await konfirmasi(
    ikon: Icons.verified_outlined,
    judul: 'Setujui pembayaran?',
    pesan:
        '${t.nomor}. Pastikan dana sudah masuk di mutasi rekening. '
        'Tagihan menjadi Lunas dan masa aktif diperpanjang 1 bulan.',
    labelYa: 'Ya, Approve',
  );
  if (!ya) return false;
  return _coba(() => _repo.setujuiPembayaran(t.id), 'Pembayaran disetujui.');
}

Future<bool> tolakBayar(Tagihan t) async {
  final alasan = await mintaAlasan(
    judul: 'Tolak bukti pembayaran?',
    pesan: '${t.nomor}. Pelanggan akan diminta mengunggah ulang bukti.',
    labelTombol: 'Tolak',
    hint: 'Contoh: nominal pada bukti tidak terbaca',
  );
  if (alasan == null) return false;
  return _coba(
    () => _repo.tolakPembayaran(t.id, alasan),
    'Bukti pembayaran ditolak.',
  );
}

void lihatBukti(Tagihan t) {
  if (t.buktiUrl == null) {
    tampilError('Belum ada bukti bayar.');
    return;
  }
  Get.toNamed('/admin/bukti', arguments: (t.buktiUrl!, t.nomor));
}

Future<bool> tugaskanPemasangan(int pelangganId, {int? tiketId}) async {
  final tk = await pilihTeknisi();
  if (tk == null) return false;
  return _coba(
    () => tiketId == null
        ? _repo.tugaskanPemasangan(pelangganId, tk.teknisi.userId)
        : _repo.alihkanTiket(tiketId, tk.teknisi.userId),
    'Pemasangan ditugaskan ke ${tk.teknisi.nama}.',
  );
}

Future<bool> aktivasiPelanggan(
  BuildContext context,
  int pelangganId,
  String nama,
  DateTime hariIni,
) async {
  final jt = await pilihJatuhTempo(context, hariIni);
  if (jt == null) return false;
  return _coba(() => _repo.aktivasi(pelangganId, jt), 'Layanan $nama aktif.');
}
