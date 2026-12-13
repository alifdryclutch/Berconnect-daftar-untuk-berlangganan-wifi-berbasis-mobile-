import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';

class PengaturanAdminController extends BaseController {
  @override
  bool get muatOtomatis => false;

  final session = Get.find<Session>();

  Future<void> keluar() async {
    final ya = await konfirmasi(
      ikon: Icons.logout,
      judul: 'Apakah Anda yakin ingin keluar?',
      pesan: 'Sesi admin akan berakhir dan Anda kembali ke halaman login.',
      labelYa: 'Ya, Keluar',
      bahaya: true,
    );
    if (!ya) return;
    await session.keluar();
    Get.offAllNamed('/login');
  }
}

/// Mockup 33 — Pengaturan & Akun admin.
class PengaturanAdminPage extends GetView<PengaturanAdminController> {
  const PengaturanAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final u = c.session.user.value;
    Widget menu(
      IconData ikon,
      String judul,
      String sub,
      VoidCallback? onTap,
    ) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Icon(
        ikon,
        color: onTap == null ? AppColors.textMuted : AppColors.primary,
      ),
      title: Text(judul, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        sub,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      ),
      trailing: onTap == null
          ? const Text(
              'Segera',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            )
          : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Pengaturan & Akun'),
      ),
      body: IsiLayar(
        children: [
          AppCard(
            child: Row(
              children: [
                AvatarInisial(inisial(u?.nama ?? 'A')),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        u?.nama ?? '-',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        u?.email ?? '',
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const JudulBagian('Akun dan pengelolaan'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                menu(
                  Icons.manage_accounts_outlined,
                  'Kelola Akun Admin',
                  'Tambah & nonaktifkan akun pengelola',
                  () => Get.toNamed('/admin/akun'),
                ),
                const Divider(indent: 16, endIndent: 16),
                menu(
                  Icons.lock_outline,
                  'Ubah Password',
                  'Perbarui password akun Anda',
                  () => Get.toNamed('/ubah-password'),
                ),
                const Divider(indent: 16, endIndent: 16),
                menu(
                  Icons.tune,
                  'Pengaturan Aplikasi',
                  'Rekening, WA admin, teks S&K, mode demo',
                  () => Get.toNamed('/admin/pengaturan-aplikasi'),
                ),
                const Divider(indent: 16, endIndent: 16),
                menu(
                  Icons.wifi_tethering,
                  'Kelola Paket',
                  'Tambah paket & ubah harga',
                  () => Get.toNamed('/admin/paket'),
                ),
                const Divider(indent: 16, endIndent: 16),
                menu(
                  Icons.bar_chart,
                  'Laporan Keuangan',
                  'Rekap tagihan per bulan',
                  () => Get.toNamed('/admin/laporan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const InfoBox(
            ikon: Icons.verified_user_outlined,
            judul: 'Hak akses mengikuti peran',
            pesan:
                'Pelanggan mengelola layanan pribadi, Teknisi menangani tugas, dan Admin mengelola '
                'operasional. Hak akses ditentukan oleh akun yang terdaftar.',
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
            'Konfirmasi diperlukan sebelum sesi diakhiri dan kembali ke login.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
