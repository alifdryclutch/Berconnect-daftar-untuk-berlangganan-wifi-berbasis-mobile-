import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/admin_models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/admin_repository.dart';

/// Dialog isian alasan (tolak bayar, tolak pengajuan, isolir manual, dll.). null = batal.
Future<String?> mintaAlasan({
  required String judul,
  required String labelTombol,
  String? pesan,
  String hint = 'Tuliskan alasan',
  bool bahaya = true,
}) async {
  final teks = TextEditingController();
  final error = RxnString();
  final hasil = await Get.dialog<String>(
    AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(judul, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pesan != null) ...[
            Text(pesan, style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 12),
          ],
          Obx(
            () => TextField(
              controller: teks,
              autofocus: true,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: hint,
                errorText: error.value,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: tutupHalaman, child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            backgroundColor: bahaya ? AppColors.danger : AppColors.primary,
          ),
          onPressed: () {
            if (teks.text.trim().isEmpty) {
              error.value = 'Alasan wajib diisi';
              return;
            }
            tutupHalaman(teks.text.trim());
          },
          child: Text(labelTombol),
        ),
      ],
    ),
  );
  teks.dispose();
  return hasil;
}

/// Bottom sheet pilih teknisi (untuk penugasan pemasangan / alihkan tiket).
Future<TeknisiAdmin?> pilihTeknisi() async {
  final List<TeknisiAdmin> semua;
  try {
    semua = (await Get.find<AdminRepository>().daftarTeknisi())
        .where((t) => t.aktif)
        .toList();
  } catch (e) {
    Get.snackbar('Gagal memuat teknisi', '$e');
    return null;
  }
  return Get.bottomSheet<TeknisiAdmin>(
    Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Pilih Teknisi',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Teknisi offline tetap bisa ditugaskan; tiket menunggu sampai diterima.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (semua.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada akun teknisi aktif.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final t in semua)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: AvatarInisial(inisial(t.teknisi.nama), radius: 20),
              title: Text(
                t.teknisi.nama,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${t.teknisi.sektor} · ${t.tiketTerbuka} tiket berjalan',
              ),
              trailing: StatusBadge(statusTeknisiInfo(t.teknisi.status)),
              onTap: () => tutupHalaman(t),
            ),
        ],
      ),
    ),
    isScrollControlled: true,
  );
}

/// Pilih tanggal jatuh tempo pertama saat aktivasi.
Future<DateTime?> pilihJatuhTempo(BuildContext context, DateTime hariIni) {
  final usul = DateTime(hariIni.year, hariIni.month + 1, hariIni.day);
  return showDatePicker(
    context: context,
    helpText: 'Jatuh tempo pertama',
    firstDate: hariIni.add(const Duration(days: 1)),
    lastDate: hariIni.add(const Duration(days: 90)),
    initialDate: usul,
  );
}
