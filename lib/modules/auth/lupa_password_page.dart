import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories/auth_repository.dart';

class LupaPasswordController extends BaseController {
  @override
  bool get muatOtomatis => false;

  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();

  Future<void> kirim() async {
    if (!validasiForm(formKey)) return;
    final ok = await jalankan(() async {
      await Get.find<AuthRepository>().mintaOtpReset(email.text.trim());
      return true;
    });
    if (ok == true) {
      Get.toNamed('/reset-password', arguments: email.text.trim());
    }
  }

  @override
  void onClose() {
    email.dispose();
    super.onClose();
  }
}

/// Mockup 10 — Lupa password: minta kode OTP lewat email.
class LupaPasswordPage extends GetView<LupaPasswordController> {
  const LupaPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Password')),
      body: Form(
        key: c.formKey,
        child: FormGulir(
          padding: const EdgeInsets.all(20),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.mail_outline,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Atur ulang password',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Masukkan email yang terdaftar. Kami akan mengirim kode OTP 6 digit untuk '
              'membuat password baru.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Kolom(
                    label: 'Email terdaftar',
                    child: TextFormField(
                      controller: c.email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'Masukkan email akun',
                      ),
                      validator: (v) => wajibDiisi(v, 'Email'),
                      onFieldSubmitted: (_) => c.kirim(),
                    ),
                  ),
                  Obx(
                    () => TombolUtama(
                      label: 'Kirim Kode OTP',
                      sibuk: c.sibuk.value,
                      onPressed: c.kirim,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const InfoBox(
              ikon: Icons.mail_outline,
              judul: 'Periksa email Anda',
              pesan:
                  'Kode dikirim ke email yang terdaftar dan berlaku 10 menit. Periksa juga '
                  'folder Spam.',
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Get.toNamed('/reset-password'),
              child: const Text('Sudah punya kode OTP?'),
            ),
            OutlinedButton(
              onPressed: Get.back,
              child: const Text('Kembali ke Login'),
            ),
          ],
        ),
      ),
    );
  }
}
