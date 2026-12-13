import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/repositories/auth_repository.dart';

/// "rani@gmail.com" -> "r***@gmail.com"
String samarkanEmail(String email) {
  final at = email.indexOf('@');
  if (at < 1) return email;
  return '${email[0]}***${email.substring(at)}';
}

class ResetPasswordController extends BaseController {
  @override
  bool get muatOtomatis => false;

  /// Email dari layar Lupa Password (boleh kosong jika pengguna sudah punya kode).
  final String? emailAwal = Get.arguments as String?;

  final formKey = GlobalKey<FormState>();
  late final email = TextEditingController(text: emailAwal);
  final kode = TextEditingController();
  final baru = TextEditingController();
  final konfirmasi = TextEditingController();
  final sembunyi = true.obs;
  final hitungMundur = 0.obs;
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    if (emailAwal != null) _mulaiHitungMundur();
  }

  void _mulaiHitungMundur() {
    hitungMundur.value = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      hitungMundur.value--;
      if (hitungMundur.value <= 0) t.cancel();
    });
  }

  Future<void> kirimUlang() async {
    if (email.text.trim().isEmpty) {
      tampilError('Isi email terlebih dahulu.');
      return;
    }
    final ok = await jalankan(
      () async {
        await Get.find<AuthRepository>().mintaOtpReset(email.text.trim());
        return true;
      },
      pesanSukses:
          'Kode OTP baru dikirim ke ${samarkanEmail(email.text.trim())}.',
    );
    if (ok == true) _mulaiHitungMundur();
  }

  Future<void> simpan() async {
    if (!validasiForm(formKey)) return;
    final ok = await jalankan(() async {
      await Get.find<AuthRepository>().resetPasswordOtp(
        email.text.trim(),
        kode.text.trim(),
        baru.text,
        konfirmasi.text,
      );
      return true;
    });
    if (ok != true) return;
    // Pesan dititipkan ke layar Login (snackbar ikut hilang bila ditampilkan saat offAllNamed).
    Get.offAllNamed(
      '/login',
      arguments:
          'Password berhasil diubah. Silakan masuk dengan password baru.',
    );
  }

  @override
  void onClose() {
    _timer?.cancel();
    for (final c in [email, kode, baru, konfirmasi]) {
      c.dispose();
    }
    super.onClose();
  }
}

/// Masukkan kode OTP dari email + password baru.
class ResetPasswordPage extends GetView<ResetPasswordController> {
  const ResetPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final emailAwal = c.emailAwal;
    return Scaffold(
      appBar: AppBar(title: const Text('Masukkan Kode OTP')),
      body: Form(
        key: c.formKey,
        child: FormGulir(
          padding: const EdgeInsets.all(20),
          children: [
            if (emailAwal != null)
              InfoBox(
                ikon: Icons.mark_email_read_outlined,
                judul: 'Kode OTP sudah dikirim',
                pesan:
                    'Kode 6 digit dikirim ke ${samarkanEmail(emailAwal)}. '
                    'Berlaku 10 menit — periksa juga folder Spam.',
              )
            else
              Kolom(
                label: 'Email terdaftar',
                child: TextFormField(
                  controller: c.email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => wajibDiisi(v, 'Email'),
                ),
              ),
            const SizedBox(height: 20),
            Kolom(
              label: 'Kode OTP',
              child: TextFormField(
                controller: c.kode,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                textAlign: TextAlign.center,
                autofocus: emailAwal != null,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 10,
                ),
                decoration: const InputDecoration(
                  hintText: '000000',
                  counterText: '',
                ),
                validator: (v) => (v == null || v.length != 6)
                    ? 'Masukkan 6 digit kode OTP'
                    : null,
              ),
            ),
            Obx(
              () => Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: c.hitungMundur.value > 0 || c.sibuk.value
                      ? null
                      : c.kirimUlang,
                  child: Text(
                    c.hitungMundur.value > 0
                        ? 'Kirim ulang dalam ${c.hitungMundur.value} detik'
                        : 'Kirim ulang kode',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Obx(
              () => Kolom(
                label: 'Password Baru',
                child: TextFormField(
                  controller: c.baru,
                  obscureText: c.sembunyi.value,
                  decoration: InputDecoration(
                    hintText: 'Minimal 8 karakter',
                    suffixIcon: IconButton(
                      onPressed: c.sembunyi.toggle,
                      icon: Icon(
                        c.sembunyi.value
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Password minimal 8 karakter'
                      : null,
                ),
              ),
            ),
            Obx(
              () => Kolom(
                label: 'Konfirmasi Password Baru',
                child: TextFormField(
                  controller: c.konfirmasi,
                  obscureText: c.sembunyi.value,
                  validator: (v) => v != c.baru.text
                      ? 'Konfirmasi password tidak sama'
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Obx(
              () => TombolUtama(
                label: 'Simpan Password Baru',
                sibuk: c.sibuk.value,
                onPressed: c.simpan,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Setelah password diganti, perangkat lain yang masih login akan otomatis keluar.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
