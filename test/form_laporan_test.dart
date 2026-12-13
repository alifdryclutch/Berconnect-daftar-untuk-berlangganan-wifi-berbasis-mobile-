// Tes interaksi: form Laporan Pengerjaan (validasi, kolom angka, foto opsional, konfirmasi,
// edit laporan) + regresi "halaman tidak tertutup setelah sukses" (Get.back vs snackbar).
import 'package:berconnect/app/routes.dart';
import 'package:berconnect/app/theme.dart';
import 'package:berconnect/core/api/api_client.dart';
import 'package:berconnect/core/api/token_store.dart';
import 'package:berconnect/core/session.dart';
import 'package:berconnect/data/models/admin_models.dart';
import 'package:berconnect/data/models/models.dart';
import 'package:berconnect/data/repositories/auth_repository.dart';
import 'package:berconnect/data/repositories/teknisi_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

Map<String, dynamic> _tiket({
  String status = 'DIPROSES',
  DateTime? batasEdit,
}) => {
  'id': 7,
  'nomor': 'TKT-20261207-01',
  'jenis': 'PEMASANGAN',
  'jenisKendala': null,
  'deskripsi': 'Pemasangan baru',
  'status': status,
  'pelanggan': {
    'userId': 4,
    'kode': 'CUST-001',
    'nama': 'Rani Anggraini',
    'noWa': '0812',
    'alamat': 'Jl. Mawar',
    'patokan': 'Warung',
    'odp': null,
    'port': null,
  },
  'teknisi': null,
  'jenisTindakan': status == 'SELESAI' ? 'Pemasangan Baru' : null,
  'catatanPerbaikan': status == 'SELESAI' ? 'Catatan lama' : null,
  'fotoRedamanUrl': null,
  'fotoPerangkatUrl': null,
  'material': status == 'SELESAI'
      ? [
          {'nama': 'Kabel Dropcore', 'jumlah': 2.5, 'satuan': 'm'},
        ]
      : [],
  'rating': null,
  'ulasan': null,
  'createdAt': '2026-12-07T08:00:00+07:00',
  'diterimaAt': '2026-12-07T08:10:00+07:00',
  'selesaiAt': status == 'SELESAI' ? '2026-12-07T09:00:00+07:00' : null,
  'bisaDiubahSampai': batasEdit?.toIso8601String(),
};

class FakeTeknisi extends TeknisiRepository {
  FakeTeknisi({this.status = 'DIPROSES', this.batasEdit}) : super(ApiClient());

  final String status;
  final DateTime? batasEdit;
  Map<String, dynamic>? terkirim;
  Map<String, dynamic>? diubah;

  @override
  Future<Tiket> tiket(int id) async =>
      Tiket.fromJson(_tiket(status: status, batasEdit: batasEdit));

  @override
  Future<List<String>> daftarOdp() async => ['ODP-MWR-01'];

  @override
  Future<PelangganDetail> pelangganDetail(int id) async =>
      PelangganDetail.fromJson({
        'email': 'rani@gmail.com',
        'nama': 'Rani Anggraini',
        'noWa': '0812',
        'data': {
          'userId': 4,
          'kode': 'CUST-001',
          'alamatJalan': 'Jl. Mawar',
          'rt': '02',
          'rw': '05',
          'kelurahan': 'Sukamaju',
          'patokan': 'Warung',
          'odp': 'ODP-LAMA',
          'port': 9,
          'router': 'ZTE F660',
          'serialNumber': 'SN-LAMA',
          'statusVerifikasiLokasi': 'TERVERIFIKASI',
          'statusJaringan': 'MENUNGGU_PEMASANGAN',
          'jatuhTempo': null,
          'berhentiPada': null,
          'sisaHari': null,
          'paket': {
            'id': 1,
            'nama': 'Home 20 Mbps',
            'kecepatanMbps': 20,
            'harga': 150000,
          },
          'paketBerikutnya': null,
        },
        'tagihanBerjalan': null,
        'riwayatTagihan': [],
        'riwayatPerbaikan': [],
      });

  @override
  Future<Tiket> selesaikan(int id, Map<String, dynamic> laporan) async {
    terkirim = laporan;
    return Tiket.fromJson(
      _tiket(
        status: 'SELESAI',
        batasEdit: DateTime.now().add(const Duration(hours: 24)),
      ),
    );
  }

  @override
  Future<Tiket> ubahLaporan(int id, Map<String, dynamic> laporan) async {
    diubah = laporan;
    return Tiket.fromJson(_tiket(status: 'SELESAI', batasEdit: batasEdit));
  }
}

class FakeAuth extends AuthRepository {
  FakeAuth() : super(ApiClient());

  @override
  Future<String> ubahPassword(
    String lama,
    String baru,
    String konfirmasi,
  ) async => 'token-baru';
}

TextField _kolom(WidgetTester t, String label) {
  final kolom = find
      .ancestor(of: find.text(label), matching: find.byType(Column))
      .first;
  return t.widget<TextField>(
    find.descendant(of: kolom, matching: find.byType(TextField)).first,
  );
}

TextField _jumlahMaterial(WidgetTester t) => find
    .byType(TextField)
    .evaluate()
    .map((e) => e.widget as TextField)
    .firstWhere((w) => w.decoration?.hintText == '0');

/// Buka halaman `rute` di atas halaman dasar, agar bisa dicek apakah halaman tertutup.
Future<void> _buka(WidgetTester t, String rute, {Object? args}) async {
  t.view.physicalSize = const Size(412 * 2, 915 * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    GetMaterialApp(
      theme: buildTheme(),
      getPages: [
        GetPage(
          name: '/dasar',
          page: () => const Scaffold(body: Text('HALAMAN DASAR')),
        ),
        ...appPages,
      ],
      initialRoute: '/dasar',
    ),
  );
  Get.toNamed(rute, arguments: args);
  await t.pumpAndSettle();
}

void main() {
  late FakeTeknisi repo;

  setUpAll(() => initializeDateFormatting('id_ID'));

  Future<void> bukaLaporan(
    WidgetTester t, {
    String status = 'DIPROSES',
    DateTime? batasEdit,
  }) async {
    Get.reset();
    repo = FakeTeknisi(status: status, batasEdit: batasEdit);
    Get.put<TeknisiRepository>(repo, permanent: true);
    await _buka(t, '/teknisi/laporan', args: 7);
  }

  testWidgets('kolom angka menolak huruf', (t) async {
    await bukaLaporan(t);
    await t.enterText(find.byWidget(_kolom(t, 'Port')), '3a5b');
    expect(_kolom(t, 'Port').controller!.text, '35');
    await t.enterText(find.byWidget(_jumlahMaterial(t)), '2,5x.7');
    expect(_jumlahMaterial(t).controller!.text, '2,5');
  });

  testWidgets('isian kosong: muncul peringatan, tidak terkirim', (t) async {
    await bukaLaporan(t);
    await t.tap(find.text('Selesaikan Pemasangan & Kirim Laporan'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(
      find.text('Ada isian yang belum benar. Periksa kolom bertanda merah.'),
      findsOneWidget,
    );
    expect(find.text('Catatan wajib diisi'), findsOneWidget);
    expect(find.text('Kirim laporan & selesaikan tiket?'), findsNothing);
    expect(repo.terkirim, isNull);
    await t.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('kirim: konfirmasi -> dialog terkirim -> halaman tertutup', (
    t,
  ) async {
    await bukaLaporan(t);
    await t.enterText(
      find.byWidget(_kolom(t, 'Catatan tindakan perbaikan')),
      'Tarik kabel dari ODP',
    );
    await t.enterText(find.byWidget(_kolom(t, 'ODP')), 'ODP-MWR-01');
    await t.enterText(find.byWidget(_kolom(t, 'Port')), '3');
    await t.enterText(find.byWidget(_kolom(t, 'Router / ONT')), 'ZTE F660');
    await t.enterText(find.byWidget(_kolom(t, 'Serial Number')), 'ZTEG123');
    await t.enterText(find.byWidget(_jumlahMaterial(t)), '2,5');
    await t.tap(find.text('Selesaikan Pemasangan & Kirim Laporan'));
    await t.pumpAndSettle();

    // 1. Konfirmasi berisi ringkasan; belum terkirim
    expect(find.text('Kirim laporan & selesaikan tiket?'), findsOneWidget);
    expect(find.textContaining('ODP ODP-MWR-01 · Port 3'), findsOneWidget);
    expect(repo.terkirim, isNull);
    await t.tap(find.text('Ya, Kirim'));
    await t.pumpAndSettle();

    // 2. Dialog sukses yang jelas
    expect(find.text('Laporan terkirim'), findsOneWidget);
    expect(find.textContaining('admin sudah diberi tahu'), findsOneWidget);
    expect(find.textContaining('masih bisa diedit'), findsOneWidget);
    final l = repo.terkirim!;
    expect(l['fotoPerangkatUrl'], isNull);
    expect(l['port'], 3);
    expect((l['material'] as List).first['jumlah'], 2.5);

    // 3. Kembali -> halaman laporan tertutup
    await t.tap(find.text('Kembali ke Tugas Saya'));
    await t.pumpAndSettle();
    expect(find.text('HALAMAN DASAR'), findsOneWidget);
    expect(find.text('Laporan Pengerjaan'), findsNothing);
  });

  testWidgets(
    'edit laporan dalam batas waktu: terisi data lama, terkirim sebagai ubahLaporan',
    (t) async {
      await bukaLaporan(
        t,
        status: 'SELESAI',
        batasEdit: DateTime.now().add(const Duration(hours: 5)),
      );
      expect(find.text('Edit Laporan'), findsOneWidget);
      expect(find.text('Mengedit laporan yang sudah terkirim'), findsOneWidget);
      expect(
        _kolom(t, 'Catatan tindakan perbaikan').controller!.text,
        'Catatan lama',
      );
      expect(_kolom(t, 'Router / ONT').controller!.text, 'ZTE F660');
      expect(_jumlahMaterial(t).controller!.text, '2,5');

      await t.enterText(find.byWidget(_kolom(t, 'Port')), '4');
      await t.tap(find.text('Simpan Perubahan Laporan'));
      await t.pumpAndSettle();
      await t.tap(find.text('Ya, Simpan'));
      await t.pumpAndSettle();
      expect(find.text('Laporan diperbarui'), findsOneWidget);
      expect(repo.diubah!['port'], 4);
      expect(repo.diubah!['serialNumber'], 'SN-LAMA');
      expect(repo.terkirim, isNull);
      await t.tap(find.text('Kembali ke Tugas Saya'));
      await t.pumpAndSettle();
      expect(find.text('HALAMAN DASAR'), findsOneWidget);
    },
  );

  testWidgets('batas edit lewat: tombol simpan nonaktif', (t) async {
    await bukaLaporan(
      t,
      status: 'SELESAI',
      batasEdit: DateTime.now().subtract(const Duration(hours: 1)),
    );
    expect(find.text('Batas waktu edit sudah lewat'), findsOneWidget);
    final tombol = t.widget<FilledButton>(
      find.ancestor(
        of: find.text('Simpan Perubahan Laporan'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(tombol.onPressed, isNull);
  });

  testWidgets(
    'regresi: halaman tertutup setelah sukses walau snackbar tampil (Ubah Password)',
    (t) async {
      Get.reset();
      final api = ApiClient();
      Get.put(api, permanent: true);
      final auth = Get.put<AuthRepository>(FakeAuth(), permanent: true);
      Get.put(Session(api, MemoryTokenStore(), auth), permanent: true);
      await _buka(t, '/ubah-password');
      final kolom = find.byType(TextField);
      await t.enterText(kolom.at(0), 'lama12345');
      await t.enterText(kolom.at(1), 'baru12345');
      await t.enterText(kolom.at(2), 'baru12345');
      await t.tap(find.text('Simpan Password'));
      await t.pumpAndSettle(const Duration(seconds: 4));
      expect(find.text('HALAMAN DASAR'), findsOneWidget);
      expect(find.text('Keamanan akun'), findsNothing);
    },
  );
}
