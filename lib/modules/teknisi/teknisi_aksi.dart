import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/api/api_client.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/repositories/teknisi_repository.dart';
import '../admin/admin_dialogs.dart';
import 'teknisi_widgets.dart';

TeknisiRepository get _repo => Get.find<TeknisiRepository>();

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

Future<bool> terimaTiket(Tiket t) async {
  final ya = await konfirmasi(
    ikon: Icons.assignment_turned_in_outlined,
    judul: 'Terima ${judulTiket(t)}?',
    pesan:
        '${t.namaPelanggan} · ${t.alamat}. Pelanggan akan diberi tahu bahwa Anda menuju lokasi.',
    labelYa: 'Ya, Terima',
  );
  if (!ya) return false;
  return _coba(() => _repo.terima(t.id), 'Tiket diterima. Hati-hati di jalan!');
}

Future<bool> tolakTiket(Tiket t) async {
  final alasan = await mintaAlasan(
    judul: 'Tolak tiket ${t.nomor}?',
    pesan: 'Tiket dikembalikan ke Admin untuk dialihkan ke teknisi lain.',
    labelTombol: 'Tolak',
    hint: 'Contoh: sedang menangani tiket lain di Sektor 3',
  );
  if (alasan == null) return false;
  return _coba(() => _repo.tolak(t.id, alasan), 'Tiket dikembalikan ke Admin.');
}

/// Buka form laporan pengerjaan (mockup 06). true jika laporan terkirim.
Future<bool> kerjakanTiket(Tiket t) async =>
    (await Get.toNamed('/teknisi/laporan', arguments: t.id)) == true;
