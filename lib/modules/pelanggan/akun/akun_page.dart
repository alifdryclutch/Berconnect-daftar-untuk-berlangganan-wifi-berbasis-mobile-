import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/format.dart';
import '../../../core/session.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/status.dart';
import '../../umum/kontak_admin.dart';

class AkunController extends BaseController {
  final session = Get.find<Session>();

  @override
  bool get muatOtomatis => false;

  Future<void> keluar() async {
    final ya = await konfirmasi(
      ikon: Icons.logout,
      judul: 'Apakah Anda yakin ingin keluar?',
      pesan: 'Sesi Anda akan berakhir. Anda perlu login kembali untuk mengakses akun.',
      labelYa: 'Ya, Keluar',
      bahaya: true,
    );
    if (!ya) return;
    await session.keluar();
    Get.offAllNamed('/login');
  }
}

/// Mockup 08 — Dashboard akun (tab, tanpa tombol back) + dialog logout (mockup 13).
class AkunPage extends GetView<AkunController> {
  const AkunPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Row(
          children: [
            Icon(Icons.wifi, color: AppColors.primary),
            SizedBox(width: 10),
            Text('Berconnect'),
          ],
        ),
      ),
      body: Obx(() {
        final u = c.session.user.value;
        if (u == null) return const SizedBox.shrink();
        final p = u.pelanggan;
        return IsiLayar(
          onRefresh: c.session.muatUlangUser,
          children: [
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AvatarInisial(inisial(u.nama), radius: 30),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.nama,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            if (p != null) _kecil('ID ${p.kode}'),
                            _kecil('WhatsApp ${u.noWa ?? '-'}'),
                            _kecil(u.email),
                            if (p != null) ...[
                              _kecil('Alamat: ${p.alamatLengkap}'),
                              _kecil('Patokan: ${p.patokan}'),
                              if (p.odp != null) _kecil('ODP: ${p.odp}'),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (p != null) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Divider(),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Paket ${p.paket.nama}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        StatusBadge(statusJaringan(p.statusJaringan)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            const JudulBagian('Akun & data pribadi'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _Menu(
                    ikon: Icons.edit_outlined,
                    judul: 'Edit Data Pribadi & Alamat',
                    sub: 'Nama, no. WhatsApp, alamat lengkap, RT/RW & patokan',
                    onTap: () => Get.toNamed('/edit-profil'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _Menu(
                    ikon: Icons.lock_outline,
                    judul: 'Ubah Kata Sandi / Password',
                    sub: 'Ganti password lama dengan yang baru',
                    onTap: () => Get.toNamed('/ubah-password'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _Menu(
                    ikon: Icons.description_outlined,
                    judul: 'Syarat & Ketentuan Layanan',
                    sub: 'Baca ketentuan penggunaan layanan',
                    onTap: () => Get.toNamed('/syarat'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  const _Menu(
                    ikon: Icons.chat_bubble_outline,
                    judul: 'Pusat Bantuan / Chat Admin',
                    sub: 'Hubungi admin melalui WhatsApp',
                    onTap: hubungiAdmin,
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
              'Konfirmasi keluar sebelum kembali ke halaman login.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        );
      }),
    );
  }

  Widget _kecil(String teks) => Padding(
    padding: const EdgeInsets.only(top: 3),
    child: Text(
      teks,
      style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
    ),
  );
}

class _Menu extends StatelessWidget {
  const _Menu({
    required this.ikon,
    required this.judul,
    required this.sub,
    required this.onTap,
  });

  final IconData ikon;
  final String judul;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Icon(ikon, color: AppColors.primary),
      title: Text(judul, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        sub,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
