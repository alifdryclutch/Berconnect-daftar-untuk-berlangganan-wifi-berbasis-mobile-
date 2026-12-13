// Tangkapan layar modul Teknisi dengan data contoh -> build/layar/teknisi_*.png
//   flutter test --tags layar --update-goldens
@Tags(['layar'])
library;

import 'dart:io';

import 'package:berconnect/core/api/api_client.dart';
import 'package:berconnect/core/api/token_store.dart';
import 'package:berconnect/core/session.dart';
import 'package:berconnect/data/models/admin_models.dart';
import 'package:berconnect/data/models/models.dart';
import 'package:berconnect/data/repositories/auth_repository.dart';
import 'package:berconnect/data/repositories/pelanggan_repository.dart';
import 'package:berconnect/data/repositories/teknisi_repository.dart';
import 'package:berconnect/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

final paket20 = {
  'id': 1,
  'nama': 'Home 20 Mbps',
  'kecepatanMbps': 20,
  'harga': 150000,
};
final budiJ = {
  'userId': 2,
  'nama': 'Budi Santoso',
  'noWa': '081300000000',
  'sektor': 'Sektor 1',
  'status': 'ONLINE',
  'rating': 4.8,
};

Map<String, dynamic> tiketJ(
  int id,
  String status, {
  String jenis = 'PERBAIKAN',
  String? kendala = 'LOS_MERAH',
  String nama = 'Rani Anggraini',
  bool odp = true,
}) => {
  'id': id,
  'nomor': 'TKT-20261025-0$id',
  'jenis': jenis,
  'jenisKendala': jenis == 'PEMASANGAN' ? null : kendala,
  'deskripsi': jenis == 'PEMASANGAN'
      ? 'Pemasangan baru paket Home 20 Mbps'
      : 'Lampu router indikator LOS kedip merah dari jam 8 pagi.',
  'status': status,
  'pelanggan': {
    'userId': 4,
    'kode': 'CUST-08$id',
    'nama': nama,
    'noWa': '081234567890',
    'alamat': 'Jl. Mawar No. 12, RT 02/RW 05, Sukamaju',
    'patokan': 'Depan Warung Bu Sri',
    'odp': odp ? 'ODP-MWR-01' : null,
    'port': odp ? 3 : null,
  },
  'teknisi': budiJ,
  'jenisTindakan': status == 'SELESAI' ? 'Perbaikan Kabel Putus' : null,
  'catatanPerbaikan': status == 'SELESAI'
      ? 'Sambung ulang kabel dropcore'
      : null,
  'fotoRedamanUrl': null,
  'fotoPerangkatUrl': null,
  'material': status == 'SELESAI'
      ? [
          {'nama': 'Kabel Dropcore', 'jumlah': 25, 'satuan': 'm'},
        ]
      : [],
  'rating': status == 'SELESAI' ? 5 : null,
  'ulasan': status == 'SELESAI' ? 'Cepat' : null,
  'createdAt': '2026-10-25T08:10:00+07:00',
  'diterimaAt': status == 'MENUNGGU' ? null : '2026-10-25T08:20:00+07:00',
  'selesaiAt': status == 'SELESAI' ? '2026-10-25T09:05:00+07:00' : null,
};

Map<String, dynamic> pelangganJ({bool verif = true}) => {
  'email': 'rani@gmail.com',
  'nama': 'Rani Anggraini',
  'noWa': '081234567890',
  'data': {
    'userId': 4,
    'kode': 'CUST-082',
    'alamatJalan': 'Jl. Mawar No. 12',
    'rt': '02',
    'rw': '05',
    'kelurahan': 'Sukamaju',
    'patokan': 'Depan Warung Bu Sri',
    'odp': 'ODP-MWR-01',
    'port': 3,
    'router': 'ZTE F660',
    'serialNumber': 'ZTEG12345678',
    'statusVerifikasiLokasi': verif ? 'TERVERIFIKASI' : 'BELUM_DIVERIFIKASI',
    'statusJaringan': 'AKTIF',
    'jatuhTempo': '2026-10-25',
    'berhentiPada': null,
    'sisaHari': 5,
    'paket': paket20,
    'paketBerikutnya': null,
  },
  'tagihanBerjalan': null,
  'riwayatTagihan': [],
  'riwayatPerbaikan': [
    tiketJ(1, 'SELESAI'),
    tiketJ(2, 'SELESAI', jenis: 'PEMASANGAN'),
  ],
};

class FakeTeknisi extends TeknisiRepository {
  FakeTeknisi() : super(ApiClient());

  @override
  Future<RingkasanTugas> ringkasan() async => RingkasanTugas(2, 4);

  @override
  Future<List<Tiket>> tiketSaya() async => [
    Tiket.fromJson(tiketJ(1, 'DIPROSES')),
    Tiket.fromJson(
      tiketJ(
        2,
        'MENUNGGU',
        jenis: 'PEMASANGAN',
        nama: 'Siti Rahma',
        odp: false,
      ),
    ),
    Tiket.fromJson(tiketJ(3, 'SELESAI')),
  ];

  @override
  Future<Tiket> tiket(int id) async => id == 2
      ? Tiket.fromJson(
          tiketJ(
            2,
            'DIPROSES',
            jenis: 'PEMASANGAN',
            nama: 'Siti Rahma',
            odp: false,
          ),
        )
      : id == 5
      ? Tiket.fromJson(tiketJ(5, 'MENUNGGU'))
      : Tiket.fromJson(tiketJ(1, 'DIPROSES'));

  @override
  Future<List<String>> daftarOdp() async => ['ODP-MWR-01', 'ODP-MLT-02'];

  @override
  Future<List<PelangganDetail>> cariPelanggan({
    String? kata,
    String? statusJaringan,
    String? odp,
  }) async => [
    PelangganDetail.fromJson(pelangganJ()),
    PelangganDetail.fromJson(pelangganJ(verif: false)),
  ];

  @override
  Future<PelangganDetail> pelangganDetail(int id) async =>
      PelangganDetail.fromJson(pelangganJ(verif: false));
}

class FakePel extends PelangganRepository {
  FakePel() : super(ApiClient());

  @override
  Future<int> jumlahBelumDibaca() async => 3;

  @override
  Future<Tiket> tiket(int id) async => Tiket.fromJson(tiketJ(1, 'DIPROSES'));

  @override
  Future<List<PesanChat>> pesanTiket(int tiketId) async => [
    for (final (i, peng, nama, role, isi) in [
      (
        1,
        4,
        'Rani',
        'PELANGGAN',
        'Pak, WiFi LOS merah. Koneksi internet tidak bisa digunakan.',
      ),
      (
        2,
        2,
        'Budi',
        'TEKNISI',
        'Baik, Bu Rani. Saya menuju lokasi sekitar 15 menit lagi.',
      ),
    ])
      PesanChat.fromJson({
        'id': i,
        'pengirimId': peng,
        'namaPengirim': nama,
        'rolePengirim': role,
        'isi': isi,
        'createdAt': '2026-10-25T08:3$i:00+07:00',
      }),
  ];

  @override
  Stream<PesanChat> pesanBaru(int tiketId) => const Stream.empty();
}

class _Sesi extends Session {
  _Sesi() : super(ApiClient(), MemoryTokenStore(), AuthRepository(ApiClient()));

  @override
  Future<void> muatUlangUser() async {}
}

Future<void> _font() async {
  final cache =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<ByteData> f(String n) async =>
      ByteData.sublistView(await File('$cache/$n').readAsBytes());
  await (FontLoader('Roboto')
        ..addFont(f('Roboto-Regular.ttf'))
        ..addFont(f('Roboto-Medium.ttf'))
        ..addFont(f('Roboto-Bold.ttf'))
        ..addFont(f('Roboto-Black.ttf')))
      .load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(f('MaterialIcons-Regular.otf'))).load();
}

Future<void> foto(
  WidgetTester t,
  String nama, {
  String? rute,
  Object? args,
  int tab = 0,
  double tinggi = 915,
}) async {
  Get.reset();
  t.view.physicalSize = Size(412 * 2, tinggi * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  final api = ApiClient();
  Get.put(api, permanent: true);
  Get.put(AuthRepository(api), permanent: true);
  Get.put<PelangganRepository>(FakePel(), permanent: true);
  Get.put<TeknisiRepository>(FakeTeknisi(), permanent: true);
  final s = Get.put<Session>(_Sesi(), permanent: true);
  s.user.value = UserModel.fromJson({
    'id': 2,
    'email': 'budi@berconnect.id',
    'nama': 'Budi Santoso',
    'noWa': '081300000000',
    'role': 'TEKNISI',
    'pelanggan': null,
    'teknisi': budiJ,
  });
  await t.pumpWidget(const BerconnectApp(ruteAwal: '/teknisi'));
  await t.pumpAndSettle();
  if (tab != 0) {
    await t.tap(find.byType(NavigationDestination).at(tab));
    await t.pumpAndSettle();
  }
  if (rute != null) {
    Get.toNamed(rute, arguments: args);
    await t.pumpAndSettle();
  }
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../build/layar/$nama.png'),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    await _font();
  });

  testWidgets(
    '25 tugas saya',
    (t) => foto(t, 'teknisi_25_tugas', tinggi: 1400),
  );
  testWidgets(
    'detail tiket menunggu',
    (t) => foto(t, 'teknisi_detail_menunggu', rute: '/teknisi/tiket', args: 5),
  );
  testWidgets(
    '06 laporan perbaikan',
    (t) => foto(
      t,
      'teknisi_06_laporan',
      rute: '/teknisi/laporan',
      args: 1,
      tinggi: 1500,
    ),
  );
  testWidgets(
    '06b laporan pemasangan',
    (t) => foto(
      t,
      'teknisi_06b_laporan_pemasangan',
      rute: '/teknisi/laporan',
      args: 2,
      tinggi: 1800,
    ),
  );
  testWidgets(
    '05 cari',
    (t) => foto(t, 'teknisi_05_cari', tab: 1, tinggi: 1300),
  );
  testWidgets(
    'riwayat perbaikan',
    (t) => foto(
      t,
      'teknisi_riwayat',
      rute: '/teknisi/riwayat',
      args: 4,
      tinggi: 1200,
    ),
  );
  testWidgets('26 profil', (t) => foto(t, 'teknisi_26_profil', tab: 2));
  testWidgets(
    '16 chat sisi teknisi',
    (t) => foto(t, 'teknisi_16_chat', rute: '/chat', args: 1),
  );
}
