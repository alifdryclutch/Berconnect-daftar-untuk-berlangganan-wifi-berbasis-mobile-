import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';

void tampilError(String pesan) =>
    _snack(pesan, AppColors.danger, Icons.error_outline);

void tampilSukses(String pesan) =>
    _snack(pesan, AppColors.success, Icons.check_circle_outline);

void _snack(String pesan, Color warna, IconData ikon) {
  if (Get.context == null) return;
  Get.closeAllSnackbars();
  Get.rawSnackbar(
    messageText: Text(pesan, style: const TextStyle(color: Colors.white)),
    icon: Icon(ikon, color: Colors.white),
    backgroundColor: warna,
    margin: const EdgeInsets.all(12),
    borderRadius: 12,
    duration: const Duration(seconds: 3),
  );
}

/// Dialog konfirmasi (mis. mockup 13 "Apakah Anda yakin ingin keluar?").
Future<bool> konfirmasi({
  required String judul,
  required String pesan,
  required String labelYa,
  bool bahaya = false,
  IconData? ikon,
}) async {
  final hasil = await Get.dialog<bool>(
    AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: ikon == null
          ? null
          : CircleAvatar(
              radius: 24,
              backgroundColor: bahaya
                  ? AppColors.dangerSoft
                  : AppColors.primarySoft,
              child: Icon(
                ikon,
                color: bahaya ? AppColors.danger : AppColors.primary,
              ),
            ),
      title: Text(judul, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(pesan, style: const TextStyle(color: AppColors.textMuted)),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton(
              onPressed: () => tutupHalaman(false),
              child: const Text('Batal'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: bahaya ? AppColors.danger : AppColors.primary,
                side: BorderSide(
                  color: bahaya ? const Color(0xFFFCA5A5) : AppColors.primary,
                ),
              ),
              onPressed: () => tutupHalaman(true),
              child: Text(labelYa),
            ),
          ],
        ),
      ],
    ),
  );
  return hasil ?? false;
}

/// Tutup halaman saat ini (dan kirim `result`).
///
/// Jangan pakai `Get.back()` setelah menampilkan snackbar: di GetX 4, `Get.back()` hanya
/// menutup snackbar yang sedang tampil, halaman tetap terbuka (terasa "diam saja").
void tutupHalaman([Object? result]) => Get.key.currentState?.pop(result);
