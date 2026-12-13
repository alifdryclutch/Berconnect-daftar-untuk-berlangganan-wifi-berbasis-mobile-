import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/session.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories/auth_repository.dart';

class LoginController extends BaseController {
  @override
  bool get muatOtomatis => false;

  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final sembunyi = true.obs;

  /// Pesan titipan dari layar sebelumnya (mis. setelah reset password berhasil).
  final String? pesanSukses = Get.arguments is String
      ? Get.arguments as String
      : null;

  Future<void> masuk() async {
    if (!validasiForm(formKey)) return;
    final hasil = await jalankan(
      () => Get.find<AuthRepository>().login(email.text.trim(), password.text),
    );
    if (hasil == null) return;
    final session = Get.find<Session>();
    await session.masuk(hasil);
    Get.offAllNamed(session.ruteBeranda);
  }

  @override
  void onClose() {
    email.dispose();
    password.dispose();
    super.onClose();
  }
}

/// Mockup 09 — Login bersama 3 peran.
class LoginPage extends GetView<LoginController> {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: controller.formKey,
          child: FormGulir(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 24),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.wifi,
                    size: 36,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Center(
                child: Text(
                  'Berconnect',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 6),
              const Center(
                child: Text(
                  'Kelola layanan internet Anda dalam satu aplikasi.',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
              const SizedBox(height: 24),
              if (controller.pesanSukses != null) ...[
                InfoBox(nada: Nada.sukses, pesan: controller.pesanSukses!),
                const SizedBox(height: 12),
              ],
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Selamat datang kembali',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Kolom(
                      label: 'Email',
                      child: TextFormField(
                        controller: controller.email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          hintText: 'Masukkan email akun',
                        ),
                        validator: (v) => wajibDiisi(v, 'Email'),
                      ),
                    ),
                    Kolom(
                      label: 'Password',
                      child: Obx(
                        () => TextFormField(
                          controller: controller.password,
                          obscureText: controller.sembunyi.value,
                          decoration: InputDecoration(
                            hintText: 'Masukkan password',
                            suffixIcon: IconButton(
                              onPressed: controller.sembunyi.toggle,
                              icon: Icon(
                                controller.sembunyi.value
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (v) => wajibDiisi(v, 'Password'),
                          onFieldSubmitted: (_) => controller.masuk(),
                        ),
                      ),
                    ),
                    Obx(
                      () => TombolUtama(
                        label: 'Masuk',
                        sibuk: controller.sibuk.value,
                        onPressed: controller.masuk,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.toNamed('/lupa-password'),
                      child: const Text('Lupa Password?'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Belum punya akun?',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                  TextButton(
                    onPressed: () => Get.toNamed('/register'),
                    child: const Text('Daftar Akun'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const InfoBox(
                ikon: Icons.verified_user_outlined,
                judul: 'Akses sesuai akun',
                pesan:
                    'Akses Pelanggan, Teknisi, atau Admin mengikuti akun yang terdaftar, '
                    'bukan pilihan peran saat masuk.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
