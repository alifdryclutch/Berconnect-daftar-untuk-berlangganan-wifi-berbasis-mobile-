import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Label + warna badge untuk setiap status (kamus status PERBAIKAN_MOCKUP.md 1.1).
class InfoStatus {
  const InfoStatus(this.label, this.warna, this.latar);

  final String label;
  final Color warna;
  final Color latar;
}

const _abu = InfoStatus('-', AppColors.neutral, AppColors.neutralSoft);

InfoStatus statusJaringan(String s) => switch (s) {
  'MENUNGGU_PEMASANGAN' => const InfoStatus(
    'Menunggu Pemasangan',
    AppColors.neutral,
    AppColors.neutralSoft,
  ),
  'AKTIF' => const InfoStatus(
    'Aktif',
    AppColors.success,
    AppColors.successSoft,
  ),
  'ISOLIR' => const InfoStatus(
    'Isolir',
    AppColors.danger,
    AppColors.dangerSoft,
  ),
  'PAUSE' => const InfoStatus('Pause', AppColors.info, AppColors.infoSoft),
  'BERHENTI' => const InfoStatus(
    'Berhenti',
    AppColors.text,
    AppColors.neutralSoft,
  ),
  _ => _abu,
};

InfoStatus statusTagihan(String s) => switch (s) {
  'BELUM_BAYAR' => const InfoStatus(
    'Belum Bayar',
    AppColors.neutral,
    AppColors.neutralSoft,
  ),
  'MENUNGGU_VERIFIKASI' => const InfoStatus(
    'Menunggu Verifikasi',
    AppColors.warning,
    AppColors.warningSoft,
  ),
  'LUNAS' => const InfoStatus(
    'Lunas',
    AppColors.success,
    AppColors.successSoft,
  ),
  'DITOLAK' => const InfoStatus(
    'Ditolak',
    AppColors.danger,
    AppColors.dangerSoft,
  ),
  _ => _abu,
};

InfoStatus statusTiket(String s) => switch (s) {
  'MENUNGGU' => const InfoStatus(
    'Menunggu Teknisi',
    AppColors.warning,
    AppColors.warningSoft,
  ),
  'DIPROSES' => const InfoStatus(
    'Diproses',
    AppColors.info,
    AppColors.infoSoft,
  ),
  'SELESAI' => const InfoStatus(
    'Selesai',
    AppColors.success,
    AppColors.successSoft,
  ),
  'DIBATALKAN' => const InfoStatus(
    'Dibatalkan',
    AppColors.neutral,
    AppColors.neutralSoft,
  ),
  _ => _abu,
};

InfoStatus statusPengajuan(String s) => switch (s) {
  'MENUNGGU' => const InfoStatus(
    'Menunggu',
    AppColors.warning,
    AppColors.warningSoft,
  ),
  'DISETUJUI' => const InfoStatus(
    'Disetujui',
    AppColors.success,
    AppColors.successSoft,
  ),
  'DITOLAK' => const InfoStatus(
    'Ditolak',
    AppColors.danger,
    AppColors.dangerSoft,
  ),
  _ => _abu,
};

const jenisKendalaLabel = {
  'LOS_MERAH': 'Lampu LOS Merah / Internet Mati',
  'LAMBAT': 'Internet Lambat',
  'PUTUS_PUTUS': 'Internet Putus-putus',
  'LAINNYA': 'Lainnya',
};

const jenisPengajuanLabel = {
  'GANTI_PAKET': 'Ganti Paket',
  'PAUSE': 'Pause / Libur',
  'BERHENTI': 'Berhenti Langganan',
};

String labelKendala(String? jenis) =>
    jenisKendalaLabel[jenis] ?? 'Pemasangan Baru';

InfoStatus statusTeknisiInfo(String s) => s == 'ONLINE'
    ? const InfoStatus('Online', AppColors.success, AppColors.successSoft)
    : const InfoStatus('Offline', AppColors.neutral, AppColors.neutralSoft);
