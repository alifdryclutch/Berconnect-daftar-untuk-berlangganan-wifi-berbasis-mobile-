// Regresi bug "tombol sukses terasa diam": di GetX 4, Get.back() yang dipanggil langsung
// setelah snackbar tampil hanya menutup snackbar. tutupHalaman() harus tetap menutup halaman.
import 'package:berconnect/core/widgets/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Future<void> _bukaForm(WidgetTester t) async {
  await t.pumpWidget(
    GetMaterialApp(
      getPages: [
        GetPage(
          name: '/dasar',
          page: () => const Scaffold(body: Text('DASAR')),
        ),
        GetPage(
          name: '/form',
          page: () => const Scaffold(body: Text('FORM')),
        ),
      ],
      initialRoute: '/dasar',
    ),
  );
  Get.toNamed('/form');
  await t.pumpAndSettle();
}

void main() {
  testWidgets('tutupHalaman langsung setelah pesan sukses menutup halaman', (
    t,
  ) async {
    await _bukaForm(t);
    tampilSukses('Tersimpan');
    expect(Get.isSnackbarOpen, isTrue); // kondisi pemicu bug
    tutupHalaman(true);
    await t.pumpAndSettle(const Duration(seconds: 4));
    expect(find.text('FORM'), findsNothing);
    expect(find.text('DASAR'), findsOneWidget);
  });

  testWidgets(
    'dialog konfirmasi tetap bisa dibatalkan walau ada pesan error tampil',
    (t) async {
      await _bukaForm(t);
      late Future<bool> hasil;
      tampilError('Error sebelumnya');
      hasil = konfirmasi(judul: 'Yakin?', pesan: 'x', labelYa: 'Ya');
      await t.pumpAndSettle();
      tampilError('Error lain');
      await t.tap(find.text('Batal'));
      await t.pumpAndSettle(const Duration(seconds: 4));
      expect(await hasil, isFalse);
      expect(find.text('Yakin?'), findsNothing);
      expect(find.text('FORM'), findsOneWidget);
    },
  );
}
