import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/session.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/repositories/auth_repository.dart';

class UbahPasswordController extends BaseController {
  @override
  bool get muatOtomatis => false;

  final formKey = GlobalKey<FormState>();
  final lama = TextEditingController();
  final baru = TextEditingController();
  final konfirmasi = TextEditingController();
  final sembunyi = true.obs;

  Future<void> simpan() async {
    if (!validasiForm(formKey)) return;
    final token = await jalankan(
      () => Get.find<AuthRepository>().ubahPassword(
        lama.text,
        baru.text,
        konfirmasi.text,
      ),
      pesanSukses: 'Password berhasil diubah.',
    );
    if (token == null) return;
    await Get.find<Session>().gantiToken(token);
    tutupHalaman();
  }

  @override
  void onClose() {
    lama.dispose();
    baru.dispose();
    konfirmasi.dispose();
    super.onClose();
  }
}

/// Mockup 12 — Ubah password (semua peran).
class UbahPasswordPage extends GetView<UbahPasswordController> {
  const UbahPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    Widget kolom(
      String label,
      String hint,
      TextEditingController tc,
      String? Function(String?) validator,
    ) => Kolom(
      label: label,
      child: Obx(
        () => TextFormField(
          controller: tc,
          obscureText: c.sembunyi.value,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: IconButton(
              onPressed: c.sembunyi.toggle,
              icon: Icon(
                c.sembunyi.value
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
          ),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Password')),
      body: Form(
        key: c.formKey,
        child: FormGulir(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Keamanan akun',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            const Text(
              'Perbarui password untuk menjaga keamanan akses akun Anda.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                children: [
                  kolom(
                    'Password Lama',
                    'Masukkan password lama',
                    c.lama,
                    (v) => wajibDiisi(v, 'Password lama'),
                  ),
                  kolom(
                    'Password Baru',
                    'Minimal 8 karakter',
                    c.baru,
                    (v) => (v == null || v.length < 8)
                        ? 'Password minimal 8 karakter'
                        : null,
                  ),
                  kolom(
                    'Konfirmasi Password Baru',
                    'Ulangi password baru',
                    c.konfirmasi,
                    (v) => v != c.baru.text
                        ? 'Konfirmasi password tidak sama'
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const InfoBox(
              ikon: Icons.lock_outline,
              judul: 'Pastikan konfirmasi sama',
              pesan:
                  'Password baru digunakan pada login berikutnya. Perangkat lain yang masih '
                  'login akan otomatis keluar.',
            ),
          ],
        ),
      ),
      bottomNavigationBar: Obx(
        () => AreaTombolBawah(
          children: [
            TombolUtama(
              label: 'Simpan Password',
              sibuk: c.sibuk.value,
              onPressed: c.simpan,
            ),
            OutlinedButton(onPressed: Get.back, child: const Text('Batal')),
          ],
        ),
      ),
    );
  }
}
