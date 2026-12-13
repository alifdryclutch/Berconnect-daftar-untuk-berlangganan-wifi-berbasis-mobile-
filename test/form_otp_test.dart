// Tes interaksi alur OTP lupa password.
import 'package:berconnect/app/routes.dart';
import 'package:berconnect/app/theme.dart';
import 'package:berconnect/core/api/api_client.dart';
import 'package:berconnect/data/repositories/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

class FakeAuth extends AuthRepository {
  FakeAuth() : super(ApiClient());

  final diminta = <String>[];
  String? kodeDipakai;

  @override
  Future<void> mintaOtpReset(String email) async => diminta.add(email);

  @override
  Future<void> resetPasswordOtp(
    String email,
    String kode,
    String baru,
    String konfirmasi,
  ) async {
    if (kode != '482915') {
      throw ApiException('Kode OTP salah. Sisa 4 percobaan.');
    }
    kodeDipakai = kode;
  }
}

void main() {
  late FakeAuth auth;
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('alur OTP: kirim kode -> isi kode -> password baru -> login', (
    t,
  ) async {
    Get.reset();
    t.view.physicalSize = const Size(412 * 2, 915 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    auth = FakeAuth();
    Get.put<AuthRepository>(auth, permanent: true);
    await t.pumpWidget(
      GetMaterialApp(
        theme: buildTheme(),
        getPages: appPages,
        initialRoute: '/login',
      ),
    );
    Get.toNamed('/lupa-password');
    await t.pumpAndSettle();

    // 1. Minta kode
    await t.enterText(find.byType(TextFormField).first, 'rani@gmail.com');
    await t.tap(find.text('Kirim Kode OTP'));
    await t.pumpAndSettle();
    expect(auth.diminta, ['rani@gmail.com']);
    expect(find.text('Masukkan Kode OTP'), findsOneWidget);
    expect(find.textContaining('r***@gmail.com'), findsOneWidget);
    expect(find.text('Kirim ulang dalam 60 detik'), findsOneWidget);

    // 2. Kolom kode: angka saja, maks 6 digit
    final kolomKode = find.byType(TextFormField).at(0);
    await t.enterText(kolomKode, '48a29b15999');
    expect(t.widget<TextFormField>(kolomKode).controller!.text, '482915');

    // 3. Kode salah -> pesan dari server, tetap di layar OTP
    await t.enterText(kolomKode, '111111');
    await t.enterText(find.byType(TextFormField).at(1), 'baru12345');
    await t.enterText(find.byType(TextFormField).at(2), 'baru12345');
    await t.tap(find.text('Simpan Password Baru'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Kode OTP salah. Sisa 4 percobaan.'), findsOneWidget);
    expect(find.text('Masukkan Kode OTP'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 4));

    // 4. Kode benar -> kembali ke Login
    await t.enterText(kolomKode, '482915');
    await t.tap(find.text('Simpan Password Baru'));
    await t.pumpAndSettle();
    expect(auth.kodeDipakai, '482915');
    expect(find.text('Selamat datang kembali'), findsOneWidget); // layar Login
    expect(
      find.text(
        'Password berhasil diubah. Silakan masuk dengan password baru.',
      ),
      findsOneWidget,
    );
  });
}
