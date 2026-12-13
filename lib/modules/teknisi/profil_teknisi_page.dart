import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/status.dart';
import 'teknisi_widgets.dart';

class ProfilTeknisiController extends BaseController {
  @override
  bool get muatOtomatis => false;

  final session = Get.find<Session>();

  Future<void> keluar() async {
    final ya = await konfirmasi(
      ikon: Icons.logout,
      judul: 'Apakah Anda yakin ingin keluar?',
      pesan:
          'Sesi kerja berakhir. Status Anda tetap seperti sekarang — matikan Online jika '
          'shift sudah selesai.',
      labelYa: 'Ya, Keluar',
      bahaya: true,
    );
    if (!ya) return;
    await session.keluar();
    Get.offAllNamed('/login');
  }
}

/// Mockup 26 — Profil teknisi.
class ProfilTeknisiPage extends GetView<ProfilTeknisiController> {
  const ProfilTeknisiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Profil Teknisi'),
      ),
      body: Obx(() {
        final u = c.session.user.value;
        final tk = u?.teknisi;
        if (u == null || tk == null) return const SizedBox.shrink();
        return IsiLayar(
          onRefresh: c.session.muatUlangUser,
          children: [
            AppCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      AvatarInisial(inisial(u.nama), radius: 28),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.nama,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              'Teknisi · ${tk.sektor}',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.star,
                        color: AppColors.warning,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          tk.rating > 0
                              ? '${tk.rating.toStringAsFixed(1)} · Rating teknisi'
                              : 'Belum ada rating',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      StatusBadge(statusTeknisiInfo(tk.status)),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(),
                  ),
                  BarisInfo('WhatsApp', u.noWa ?? 'Belum diisi'),
                  BarisInfo('Email', u.email),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const KartuStatusTeknisi(judul: 'Ketersediaan tugas'),
            const SizedBox(height: 20),
            const JudulBagian('Akun teknisi'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: const Icon(
                      Icons.edit_outlined,
                      color: AppColors.primary,
                    ),
                    title: const Text(
                      'Kelola Profil',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text('Perbarui nama & nomor WhatsApp'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Get.toNamed('/edit-profil'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: const Icon(
                      Icons.lock_outline,
                      color: AppColors.primary,
                    ),
                    title: const Text(
                      'Ubah Password',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text('Keamanan akses akun Anda'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Get.toNamed('/ubah-password'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: Color(0xFFFCA5A5)),
              ),
              onPressed: c.keluar,
              icon: const Icon(Icons.logout),
              label: const Text('Keluar Akun'),
            ),
            const SizedBox(height: 10),
            const Text(
              'Anda akan diminta konfirmasi sebelum keluar.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        );
      }),
    );
  }
}
