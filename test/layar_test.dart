// Membuat tangkapan layar (PNG) semua layar Pelanggan dengan data contoh,
// tanpa HP/emulator. Hasil: build/layar/*.png
//
//   flutter test --tags layar --update-goldens
@Tags(['layar'])
library;

import 'dart:io';

import 'package:berconnect/core/api/api_client.dart';
import 'package:berconnect/core/api/token_store.dart';
import 'package:berconnect/core/session.dart';
import 'package:berconnect/data/models/models.dart';
import 'package:berconnect/data/repositories/auth_repository.dart';
import 'package:berconnect/data/repositories/pelanggan_repository.dart';
import 'package:berconnect/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

// ---------------- data contoh (bentuk JSON sama dengan backend) ----------------

final hariIni = DateTime(2026, 10, 20);
String d(DateTime t) => t.toIso8601String().substring(0, 10);

Map<String, dynamic> paket20 = {
  'id': 1,
  'nama': 'Home 20 Mbps',
  'kecepatanMbps': 20,
  'harga': 150000,
};
Map<String, dynamic> paket50 = {
  'id': 2,
  'nama': 'Home 50 Mbps',
  'kecepatanMbps': 50,
  'harga': 170000,
};

Map<String, dynamic> userJson({String status = 'AKTIF', int? sisa = 5}) => {
  'id': 7,
  'email': 'rani@gmail.com',
  'nama': 'Rani Anggraini',
  'noWa': '081234567890',
  'role': 'PELANGGAN',
  'teknisi': null,
  'pelanggan': {
    'kode': 'CUST-082',
    'alamatJalan': 'Jl. Mawar No. 12',
    'rt': '02',
    'rw': '05',
    'kelurahan': 'Sukamaju',
    'patokan': 'Depan Warung Bu Sri',
    'odp': status == 'MENUNGGU_PEMASANGAN' ? null : 'ODP-MWR-01',
    'port': status == 'MENUNGGU_PEMASANGAN' ? null : 3,
    'router': 'ZTE F660',
    'statusVerifikasiLokasi': 'TERVERIFIKASI',
    'statusJaringan': status,
    'jatuhTempo': status == 'MENUNGGU_PEMASANGAN' ? null : '2026-10-25',
    'berhentiPada': null,
    'sisaHari': status == 'MENUNGGU_PEMASANGAN' ? null : sisa,
    'paket': paket20,
    'paketBerikutnya': null,
  },
};

Map<String, dynamic> tagihanJson({
  String status = 'BELUM_BAYAR',
  int id = 1,
  String periode = '2026-10-01',
}) => {
  'id': id,
  'nomor': 'INV-${periode.substring(0, 4)}${periode.substring(5, 7)}-082',
  'periode': periode,
  'jumlah': 150000,
  'jatuhTempo': '${periode.substring(0, 8)}25',
  'sisaHari': 5,
  'status': status,
  'buktiUrl': status == 'BELUM_BAYAR' ? null : '/uploads/x.jpg',
  'alasanTolak': status == 'DITOLAK'
      ? 'Nominal pada bukti tidak terbaca'
      : null,
  'diunggahAt': status == 'BELUM_BAYAR' ? null : '2026-10-20T09:15:00+07:00',
  'diverifikasiAt': status == 'LUNAS' ? '2026-10-20T13:00:00+07:00' : null,
  'paket': paket20,
};

Map<String, dynamic> teknisiJson(
  int id,
  String nama,
  String sektor,
  double rating,
) => {
  'userId': id,
  'nama': nama,
  'noWa': '081300000000',
  'sektor': sektor,
  'status': 'ONLINE',
  'rating': rating,
};

Map<String, dynamic> tiketJson({String status = 'DIPROSES', int? rating}) => {
  'id': 1,
  'nomor': 'TKT-20261025-01',
  'jenis': 'PERBAIKAN',
  'jenisKendala': 'LOS_MERAH',
  'deskripsi': 'Lampu router indikator LOS kedip merah dari jam 8 pagi.',
  'status': status,
  'pelanggan': {
    'alamat': 'Jl. Mawar No. 12, RT 02/RW 05, Sukamaju',
    'patokan': 'Depan Warung Bu Sri',
  },
  'teknisi': teknisiJson(3, 'Budi Santoso', 'Sektor 1', 4.8),
  'jenisTindakan': status == 'SELESAI' ? 'Perbaikan kabel' : null,
  'catatanPerbaikan': status == 'SELESAI'
      ? 'Sambung ulang kabel dropcore'
      : null,
  'fotoRedamanUrl': null,
  'fotoPerangkatUrl': status == 'SELESAI' ? '/uploads/f.jpg' : null,
  'material': status == 'SELESAI'
      ? [
          {'nama': 'Kabel Dropcore', 'jumlah': 25, 'satuan': 'm'},
          {'nama': 'SOC Fast Connector', 'jumlah': 2, 'satuan': 'pcs'},
        ]
      : [],
  'rating': rating,
  'ulasan': rating == null ? null : 'Cepat dan ramah',
  'createdAt': '2026-10-25T08:10:00+07:00',
  'diterimaAt': '2026-10-25T08:20:00+07:00',
  'selesaiAt': status == 'SELESAI' ? '2026-10-25T09:05:00+07:00' : null,
};

// ---------------- repository palsu ----------------

class FakeRepo extends PelangganRepository {
  FakeRepo() : super(ApiClient());

  String tagihanStatus = 'BELUM_BAYAR';
  bool adaTagihan = true;
  bool terkunci = false;
  bool adaTeknisi = true;

  @override
  Future<List<Paket>> daftarPaket() async => [
    Paket.fromJson(paket20),
    Paket.fromJson(paket50),
  ];

  @override
  Future<Pengaturan> pengaturan() async => Pengaturan.fromJson({
    'namaUsaha': 'Berconnect',
    'waAdmin': '081200000000',
    'hariIni': d(hariIni),
    'teksSyarat':
        '1. Tagihan terbit 7 hari sebelum jatuh tempo.\n'
        '2. Pembayaran dianggap lunas setelah bukti transfer diverifikasi admin.\n'
        '3. Layanan diisolir jika tagihan belum lunas setelah jatuh tempo.',
    'rekening': {
      'bank': 'BCA',
      'nomor': '123-456-7890',
      'atasNama': 'WiFi Lokal Admin',
    },
  });

  @override
  Future<List<BannerPromo>> daftarBanner() async => [
    BannerPromo.fromJson({
      'id': 1,
      'judul': 'Promo Hari Raya',
      'gambarUrl': null,
      'deskripsi': 'Upgrade ke 50 Mbps Cuma Nambah Rp20rb/bln!',
    }),
    BannerPromo.fromJson({
      'id': 2,
      'judul': 'Info',
      'gambarUrl': null,
      'deskripsi': 'x',
    }),
  ];

  @override
  Future<int> jumlahBelumDibaca() async => 2;

  @override
  Future<Tagihan?> tagihanAktif() async =>
      adaTagihan ? Tagihan.fromJson(tagihanJson(status: tagihanStatus)) : null;

  @override
  Future<List<Tagihan>> tagihanSaya() async => [
    Tagihan.fromJson(tagihanJson(status: tagihanStatus)),
    Tagihan.fromJson(
      tagihanJson(status: 'LUNAS', id: 0, periode: '2026-09-01'),
    ),
  ];

  @override
  Future<List<Teknisi>> teknisiOnline() async => adaTeknisi
      ? [
          Teknisi.fromJson(teknisiJson(3, 'Budi Santoso', 'Sektor 1', 4.8)),
          Teknisi.fromJson(teknisiJson(4, 'Ahmad Rizky', 'Sektor 2', 4.9)),
        ]
      : [];

  @override
  Future<List<Tiket>> tiketSaya() async => [Tiket.fromJson(tiketJson())];

  String tiketStatus = 'SELESAI';

  @override
  Future<Tiket> tiket(int id) async =>
      Tiket.fromJson(tiketJson(status: tiketStatus));

  @override
  Future<List<PesanChat>> pesanTiket(int tiketId) async => [
    for (final (i, peng, nama, role, isi) in [
      (
        1,
        7,
        'Rani',
        'PELANGGAN',
        'Pak, WiFi LOS merah. Koneksi internet tidak bisa digunakan.',
      ),
      (
        2,
        3,
        'Budi',
        'TEKNISI',
        'Baik, Bu Rani. Saya akan memeriksa kendala pada tiket ini.',
      ),
      (
        3,
        7,
        'Rani',
        'PELANGGAN',
        'Alamat saya Jl. Mawar No. 12. Patokannya depan Warung Bu Sri.',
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

  @override
  Future<StatusH3> statusPengajuan() async => StatusH3.fromJson({
    'hariIni': terkunci ? '2026-10-23' : d(hariIni),
    'jatuhTempo': '2026-10-25',
    'batasPengajuan': '2026-10-22',
    'terkunci': terkunci,
    'alasanTerkunci': terkunci
        ? 'Batas pengajuan H-3 (22-10-2026) sudah lewat.'
        : null,
    'pengajuanMenunggu': null,
  });

  @override
  Future<List<Pengajuan>> pengajuanSaya() async => [];

  @override
  Future<List<Notifikasi>> notifikasiSaya() async => [
    Notifikasi.fromJson({
      'id': 1,
      'kategori': 'PROMO',
      'judul': 'Promo Hari Raya',
      'isi': 'Upgrade ke 50 Mbps Cuma Nambah Rp20rb/bln!',
      'dibaca': false,
      'tiketId': null,
      'tagihanId': null,
      'createdAt': '2026-10-19T10:00:00+07:00',
      'broadcast': null,
    }),
    Notifikasi.fromJson({
      'id': 2,
      'kategori': 'MAINTENANCE',
      'judul': 'Maintenance ODP Mawar',
      'isi': 'Jaringan akan mati sementara.',
      'dibaca': false,
      'tiketId': null,
      'tagihanId': null,
      'createdAt': '2026-10-18T10:00:00+07:00',
      'broadcast': {
        'jadwalMulai': '2026-10-21T13:00:00+07:00',
        'jadwalSelesai': '2026-10-21T15:00:00+07:00',
        'targetOdp': 'ODP-MWR-01',
      },
    }),
    Notifikasi.fromJson({
      'id': 3,
      'kategori': 'TAGIHAN',
      'judul': 'Tagihan baru terbit',
      'isi': 'Tagihan INV-202610-082 sebesar Rp150.000 jatuh tempo 25-10-2026.',
      'dibaca': true,
      'tiketId': null,
      'tagihanId': 1,
      'createdAt': '2026-10-18T00:05:00+07:00',
      'broadcast': null,
    }),
  ];
}

// ---------------- kerangka tes ----------------

Future<void> _muatFont() async {
  final cache =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<ByteData> f(String n) async =>
      ByteData.sublistView(await File('$cache/$n').readAsBytes());
  for (final family in ['Roboto']) {
    await (FontLoader(family)
          ..addFont(f('Roboto-Regular.ttf'))
          ..addFont(f('Roboto-Medium.ttf'))
          ..addFont(f('Roboto-Bold.ttf'))
          ..addFont(f('Roboto-Black.ttf')))
        .load();
  }
  await (FontLoader(
    'MaterialIcons',
  )..addFont(f('MaterialIcons-Regular.otf'))).load();
}

late FakeRepo repo;

Future<void> foto(
  WidgetTester tester,
  String nama, {
  String rute = '/pelanggan',
  Object? args,
  String status = 'AKTIF',
  int? sisa = 5,
  int tab = 0,
  Future<void> Function()? aksi,
}) async {
  Get.reset();
  tester.view.physicalSize = const Size(412 * 2, 915 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  final api = ApiClient();
  Get.put(api, permanent: true);
  Get.put(AuthRepository(api), permanent: true);
  Get.put<PelangganRepository>(repo, permanent: true);
  final session = Get.put<Session>(_SessionStub(), permanent: true);
  session.user.value = UserModel.fromJson(userJson(status: status, sisa: sisa));

  await tester.pumpWidget(const BerconnectApp(ruteAwal: '/pelanggan'));
  await tester.pumpAndSettle();
  if (tab != 0) {
    await tester.tap(find.byType(NavigationDestination).at(tab));
    await tester.pumpAndSettle();
  }
  if (rute != '/pelanggan') {
    Get.toNamed(rute, arguments: args);
    await tester.pumpAndSettle();
  }
  if (aksi != null) {
    await aksi();
    await tester.pumpAndSettle();
  }
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../build/layar/$nama.png'),
  );
}

class _SessionStub extends Session {
  _SessionStub()
    : super(ApiClient(), MemoryTokenStore(), AuthRepository(ApiClient()));

  @override
  Future<void> muatUlangUser() async {}
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    await _muatFont();
  });

  setUp(() => repo = FakeRepo());

  // Beranda memanggil muatUlangUser() — ganti Session agar tidak memanggil API.
  Future<void> fotoBeranda(
    WidgetTester t,
    String nama, {
    String status = 'AKTIF',
    int? sisa = 5,
  }) async {
    Get.reset();
    t.view.physicalSize = const Size(412 * 2, 915 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final api = ApiClient();
    Get.put(api, permanent: true);
    Get.put(AuthRepository(api), permanent: true);
    Get.put<PelangganRepository>(repo, permanent: true);
    final s = Get.put<Session>(_SessionStub(), permanent: true);
    s.user.value = UserModel.fromJson(userJson(status: status, sisa: sisa));
    await t.pumpWidget(const BerconnectApp(ruteAwal: '/pelanggan'));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/layar/$nama.png'),
    );
  }

  testWidgets('02 beranda aktif', (t) => fotoBeranda(t, '02_beranda_aktif'));
  testWidgets('02b beranda menunggu pemasangan', (t) {
    repo.adaTagihan = false;
    return fotoBeranda(
      t,
      '02b_beranda_menunggu_pemasangan',
      status: 'MENUNGGU_PEMASANGAN',
    );
  });
  testWidgets(
    '02c beranda isolir',
    (t) => fotoBeranda(t, '02c_beranda_isolir', status: 'ISOLIR', sisa: -2),
  );
  testWidgets('02d beranda verifikasi', (t) {
    repo.tagihanStatus = 'MENUNGGU_VERIFIKASI';
    return fotoBeranda(t, '02d_beranda_menunggu_verifikasi');
  });

  testWidgets('09 login', (t) => foto(t, '09_login', rute: '/login'));
  testWidgets(
    '01 registrasi',
    (t) => foto(t, '01_registrasi', rute: '/register'),
  );
  testWidgets(
    '10 lupa password',
    (t) => foto(t, '10_lupa_password', rute: '/lupa-password'),
  );
  testWidgets(
    '10b masukkan kode otp',
    (t) => foto(
      t,
      '10b_kode_otp',
      rute: '/reset-password',
      args: 'rani@gmail.com',
    ),
  );
  testWidgets(
    '09b login setelah reset password',
    (t) => foto(t, '09b_login_setelah_reset', rute: '/login',
        args: 'Password berhasil diubah. Silakan masuk dengan password baru.'),
  );
  testWidgets(
    '04 pembayaran',
    (t) => foto(t, '04_pembayaran', rute: '/pembayaran', args: 1),
  );
  testWidgets('22 status menunggu', (t) {
    repo.tagihanStatus = 'MENUNGGU_VERIFIKASI';
    return foto(t, '22_status_menunggu', rute: '/status-pembayaran', args: 1);
  });
  testWidgets('22b status ditolak', (t) {
    repo.tagihanStatus = 'DITOLAK';
    return foto(t, '22b_status_ditolak', rute: '/status-pembayaran', args: 1);
  });
  testWidgets('17 riwayat', (t) => foto(t, '17_riwayat', tab: 2));
  testWidgets(
    '03 lapor kendala',
    (t) => foto(t, '03_lapor_kendala', rute: '/lapor-kendala'),
  );
  testWidgets('03b lapor kendala tanpa teknisi', (t) {
    repo.adaTeknisi = false;
    return foto(t, '03b_lapor_tanpa_teknisi', rute: '/lapor-kendala');
  });
  testWidgets('14 tiket saya', (t) => foto(t, '14_tiket_saya', tab: 1));
  testWidgets(
    '15 detail tiket',
    (t) => foto(t, '15_detail_tiket', rute: '/tiket', args: 1),
  );
  testWidgets('16 chat', (t) => foto(t, '16_chat', rute: '/chat', args: 1));
  testWidgets(
    '18 ganti paket',
    (t) => foto(t, '18_ganti_paket', rute: '/ganti-paket'),
  );
  testWidgets('19 pause', (t) => foto(t, '19_pause', rute: '/pause'));
  testWidgets('20 berhenti', (t) => foto(t, '20_berhenti', rute: '/berhenti'));
  testWidgets('21 terkunci', (t) {
    repo.terkunci = true;
    return foto(t, '21_terkunci', rute: '/pause');
  });
  testWidgets(
    '23 notifikasi',
    (t) => foto(t, '23_notifikasi', rute: '/notifikasi'),
  );
  testWidgets('24 syarat', (t) => foto(t, '24_syarat', rute: '/syarat'));
  testWidgets('08 akun', (t) => foto(t, '08_akun', tab: 3));
  testWidgets(
    '13 dialog logout',
    (t) => foto(
      t,
      '13_logout',
      tab: 3,
      aksi: () async {
        await t.tap(find.text('Keluar Akun'));
      },
    ),
  );
  testWidgets(
    '11 edit profil',
    (t) => foto(t, '11_edit_profil', rute: '/edit-profil'),
  );
  testWidgets(
    '12 ubah password',
    (t) => foto(t, '12_ubah_password', rute: '/ubah-password'),
  );
}
