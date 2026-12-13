import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/api/api_client.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../../data/repositories/pelanggan_repository.dart';
import '../../core/widgets/feedback.dart';
import '../../data/repositories/admin_repository.dart';
import '../admin/admin_shell_page.dart';
import '../admin/notifikasi_admin.dart';
import 'kontak_admin.dart';

class NotifikasiController extends BaseController {
  final _repo = Get.find<PelangganRepository>();
  final daftar = <Notifikasi>[].obs;

  @override
  Future<void> load() async => daftar.value = await _repo.notifikasiSaya();

  @override
  Future<void> saatNotifikasiBaru() => load();

  Future<void> bacaSemua() async {
    await jalankan(() => _repo.tandaiDibaca());
    for (final n in daftar) {
      n.dibaca = true;
    }
    daftar.refresh();
  }

  Future<void> buka(Notifikasi n) async {
    if (!n.dibaca) {
      n.dibaca = true;
      daftar.refresh();
      _repo.tandaiDibaca(n.id).ignore();
    }
    final role = Get.find<Session>().user.value?.role;
    if (role == 'ADMIN') {
      await _bukaAdmin(n);
      return;
    }
    if (role == 'PELANGGAN' && n.tagihanId != null) {
      await Get.toNamed('/status-pembayaran', arguments: n.tagihanId);
    } else if (n.tiketId != null && role != 'ADMIN') {
      await Get.toNamed(
        role == 'TEKNISI' ? '/teknisi/tiket' : '/tiket',
        arguments: n.tiketId,
      );
    } else if (role == 'PELANGGAN' && n.kategori == 'PROMO') {
      await Get.toNamed('/ganti-paket');
    }
  }

  Future<void> _bukaAdmin(Notifikasi n) async {
    final TujuanNotifikasi? tujuan;
    try {
      tujuan = await tujuanNotifikasiAdmin(n, Get.find<AdminRepository>());
    } on ApiException {
      tampilError('Data terkait notifikasi ini sudah tidak tersedia.');
      return;
    }
    if (tujuan == null) return;
    if (tujuan.tab != null) {
      // Kembali ke shell Admin lalu buka tab tujuan (mis. E-Billing).
      Get.until((r) => r.settings.name == '/admin');
      Get.find<AdminShellController>().pindah(tujuan.tab!);
    } else {
      await Get.toNamed(tujuan.rute!, arguments: tujuan.args);
    }
  }
}

/// Mockup 23 — Notifikasi (promo, maintenance, tagihan, tiket, pengajuan).
class NotifikasiPage extends GetView<NotifikasiController> {
  const NotifikasiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          TextButton(
            onPressed: c.bacaSemua,
            child: const Text('Tandai dibaca'),
          ),
        ],
      ),
      body: Muat(
        controller: c,
        builder: () => IsiLayar(
          onRefresh: c.muat,
          children: [
            Text(
              'Info untuk Anda',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              '${c.daftar.length} pesan · ${c.daftar.where((n) => !n.dibaca).length} belum dibaca',
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            if (c.daftar.isEmpty)
              const KosongView(
                ikon: Icons.notifications_none,
                judul: 'Belum ada notifikasi',
                pesan: 'Promo, info jaringan, dan status tagihan akan tampil di sini.',
              )
            else
              for (final n in c.daftar) ...[
                _KartuNotifikasi(n: n, onTap: () => c.buka(n)),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _KartuNotifikasi extends StatelessWidget {
  const _KartuNotifikasi({required this.n, required this.onTap});

  final Notifikasi n;
  final VoidCallback onTap;

  static const _gaya = {
    'PROMO': (Icons.card_giftcard, AppColors.info, AppColors.infoSoft, 'Promo'),
    'MAINTENANCE': (
      Icons.lan_outlined,
      AppColors.warning,
      AppColors.warningSoft,
      'Maintenance',
    ),
    'TAGIHAN': (
      Icons.receipt_long_outlined,
      AppColors.primary,
      AppColors.primarySoft,
      'Tagihan',
    ),
    'TIKET': (
      Icons.build_outlined,
      AppColors.success,
      AppColors.successSoft,
      'Tiket',
    ),
    'PENGAJUAN': (
      Icons.assignment_outlined,
      AppColors.neutral,
      AppColors.neutralSoft,
      'Pengajuan',
    ),
    'INFO': (
      Icons.info_outline,
      AppColors.neutral,
      AppColors.neutralSoft,
      'Info',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (ikon, warna, latar, label) = _gaya[n.kategori] ?? _gaya['INFO']!;
    return AppCard(
      warna: n.dibaca ? AppColors.surface : const Color(0xFFF8FAFF),
      garis: n.dibaca ? AppColors.border : const Color(0xFFBFD3FE),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(ikon, color: warna),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: latar,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: warna,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            n.judul,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          if (n.targetOdp != null) ...[
            const SizedBox(height: 4),
            Text(
              n.targetOdp!,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 6),
          Text(n.isi),
          if (n.jadwalMulai != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.schedule, size: 16, color: AppColors.warning),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    n.jadwalSelesai == null
                        ? tanggalJam(n.jadwalMulai)
                        : '${tanggalJam(n.jadwalMulai)} – ${jam(n.jadwalSelesai)}',
                    style: const TextStyle(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            tanggalJam(n.createdAt),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (n.kategori == 'MAINTENANCE') ...[
            const SizedBox(height: 10),
            const SizedBox(
              width: double.infinity,
              child: TombolHubungiAdmin(label: 'Detail / Bantuan Admin'),
            ),
          ],
        ],
      ),
    );
  }
}
