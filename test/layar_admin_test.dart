// Tangkapan layar modul Admin dengan data contoh -> build/layar/admin_*.png
//   flutter test --tags layar --update-goldens
@Tags(['layar'])
library;

import 'dart:io';

import 'package:berconnect/core/api/api_client.dart';
import 'package:berconnect/core/api/token_store.dart';
import 'package:berconnect/core/session.dart';
import 'package:berconnect/data/models/admin_models.dart';
import 'package:berconnect/data/models/models.dart';
import 'package:berconnect/data/repositories/admin_repository.dart';
import 'package:berconnect/data/repositories/auth_repository.dart';
import 'package:berconnect/data/repositories/pelanggan_repository.dart';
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
final paket50 = {
  'id': 2,
  'nama': 'Home 50 Mbps',
  'kecepatanMbps': 50,
  'harga': 170000,
};

Map<String, dynamic> ringkas(int id, String nama, String status) => {
  'userId': id,
  'kode': 'CUST-${id.toString().padLeft(3, '0')}',
  'nama': nama,
  'noWa': '081234567890',
  'alamat': 'Jl. Mawar No. 12, RT 02/RW 05, Sukamaju',
  'patokan': 'Depan Warung Bu Sri',
  'odp': 'ODP-MWR-01',
  'port': 3,
  'statusJaringan': status,
};

Map<String, dynamic> tagihan(
  int id,
  String nama,
  String status, {
  int sisa = 5,
  String jt = '2026-10-25',
}) => {
  'id': id,
  'nomor': 'INV-202610-${id.toString().padLeft(3, '0')}',
  'periode': '2026-10-01',
  'jumlah': 150000,
  'jatuhTempo': jt,
  'sisaHari': sisa,
  'status': status,
  'buktiUrl': status == 'BELUM_BAYAR' ? null : '/uploads/x.jpg',
  'alasanTolak': null,
  'diunggahAt': null,
  'diverifikasiAt': null,
  'paket': paket20,
  'pelanggan': ringkas(id, nama, sisa < 0 ? 'ISOLIR' : 'AKTIF'),
};

Map<String, dynamic> pelanggan(
  int id,
  String nama,
  String status, {
  bool teknis = true,
  Map? tagihanJ,
}) => {
  'email': '${nama.split(' ').first.toLowerCase()}@gmail.com',
  'nama': nama,
  'noWa': '081234567890',
  'data': {
    'userId': id,
    'kode': 'CUST-${id.toString().padLeft(3, '0')}',
    'alamatJalan': 'Jl. Mawar No. 12',
    'rt': '02',
    'rw': '05',
    'kelurahan': 'Sukamaju',
    'patokan': 'Depan Warung Bu Sri',
    'odp': teknis ? 'ODP-MWR-01' : null,
    'port': teknis ? 3 : null,
    'router': teknis ? 'ZTE F660' : null,
    'serialNumber': teknis ? 'ZTEG12345678' : null,
    'statusVerifikasiLokasi': 'TERVERIFIKASI',
    'statusJaringan': status,
    'jatuhTempo': status == 'MENUNGGU_PEMASANGAN' ? null : '2026-10-25',
    'berhentiPada': null,
    'sisaHari': status == 'MENUNGGU_PEMASANGAN' ? null : 5,
    'paket': paket20,
    'paketBerikutnya': null,
  },
  'tagihanBerjalan': tagihanJ,
  'riwayatTagihan': tagihanJ == null
      ? []
      : [
          tagihanJ,
          {
            ...tagihan(0, nama, 'LUNAS'),
            'periode': '2026-09-01',
            'nomor': 'INV-202609-082',
          },
        ],
  'riwayatPerbaikan': [],
};

class FakeAdmin extends AdminRepository {
  FakeAdmin() : super(ApiClient());

  @override
  Future<RingkasanAdmin> ringkasan() async => RingkasanAdmin.fromJson({
    'totalPelanggan': 150,
    'aktif': 133,
    'lunas': 130,
    'isolir': 15,
    'pause': 2,
    'menungguPemasangan': 3,
    'pendingVerifikasi': 5,
    'belumBayar': 9,
    'pengajuanMenunggu': 1,
    'tiketTerbuka': 4,
  });

  @override
  Future<List<PelangganDetail>> cariPelanggan({
    String? kata,
    String? statusJaringan,
  }) async {
    if (statusJaringan == 'MENUNGGU_PEMASANGAN') {
      return [
        PelangganDetail.fromJson(
          pelanggan(90, 'Siti Rahma', 'MENUNGGU_PEMASANGAN', teknis: false),
        ),
        PelangganDetail.fromJson(
          pelanggan(91, 'Joko Susilo', 'MENUNGGU_PEMASANGAN', teknis: false),
        ),
        PelangganDetail.fromJson(
          pelanggan(92, 'Dian Pratama', 'MENUNGGU_PEMASANGAN'),
        ),
      ];
    }
    return [
      PelangganDetail.fromJson(
        pelanggan(
          82,
          'Rani Anggraini',
          'AKTIF',
          tagihanJ: tagihan(82, 'Rani Anggraini', 'MENUNGGU_VERIFIKASI'),
        ),
      ),
      PelangganDetail.fromJson(
        pelanggan(
          15,
          'Ahmad Fauzi',
          'ISOLIR',
          tagihanJ: tagihan(15, 'Ahmad Fauzi', 'BELUM_BAYAR', sisa: -2),
        ),
      ),
    ];
  }

  @override
  Future<PelangganDetail> pelangganDetail(int id) async => id == 90
      ? PelangganDetail.fromJson(
          pelanggan(90, 'Siti Rahma', 'MENUNGGU_PEMASANGAN', teknis: false),
        )
      : PelangganDetail.fromJson(
          pelanggan(
            82,
            'Rani Anggraini',
            'AKTIF',
            tagihanJ: tagihan(82, 'Rani Anggraini', 'MENUNGGU_VERIFIKASI'),
          ),
        );

  @override
  Future<List<LogAktivitas>> logPelanggan(int id) async => [
    LogAktivitas.fromJson({
      'aksi': 'AKTIVASI',
      'keterangan': 'Jatuh tempo pertama 25-09-2026',
      'oleh': 'Dewi',
      'createdAt': '2026-08-25T10:00:00+07:00',
    }),
  ];

  @override
  Future<List<Tagihan>> daftarTagihan({
    String? status,
    String? cari,
    bool hanyaJatuhTempo = false,
  }) async => [
    Tagihan.fromJson(tagihan(82, 'Rani Anggraini', 'MENUNGGU_VERIFIKASI')),
    Tagihan.fromJson(
      tagihan(41, 'Budi Hartono', 'MENUNGGU_VERIFIKASI', sisa: 2),
    ),
  ];

  @override
  Future<List<Pengajuan>> daftarPengajuan({
    String? status,
    String? jenis,
  }) async => [
    Pengajuan.fromJson({
      'id': 1,
      'jenis': 'GANTI_PAKET',
      'status': 'MENUNGGU',
      'tanggalPengajuan': '2026-10-20',
      'tanggalMulai': null,
      'tanggalSelesai': null,
      'alasan': '',
      'alasanTolak': null,
      'paketTujuan': paket50,
      'jatuhTempoSaatPengajuan': '2026-10-25',
      'batasH3': '2026-10-22',
      'validH3': true,
      'pelanggan': ringkas(82, 'Rani Anggraini', 'AKTIF'),
      'paketSaatIni': paket20,
    }),
    Pengajuan.fromJson({
      'id': 2,
      'jenis': 'PAUSE',
      'status': 'MENUNGGU',
      'tanggalPengajuan': '2026-10-18',
      'tanggalMulai': '2026-10-26',
      'tanggalSelesai': '2026-11-09',
      'alasan': 'Mudik ke kampung',
      'alasanTolak': null,
      'paketTujuan': null,
      'jatuhTempoSaatPengajuan': '2026-10-27',
      'batasH3': '2026-10-24',
      'validH3': true,
      'pelanggan': ringkas(41, 'Budi Hartono', 'AKTIF'),
      'paketSaatIni': paket20,
    }),
  ];

  @override
  Future<List<TiketPemasangan>> tiketPemasangan() async => [
    TiketPemasangan(
      91,
      Tiket.fromJson({
        'id': 9,
        'nomor': 'TKT-20261020-02',
        'jenis': 'PEMASANGAN',
        'jenisKendala': null,
        'deskripsi': 'Pemasangan baru',
        'status': 'DIPROSES',
        'pelanggan': {'userId': 91, 'alamat': 'x', 'patokan': 'y'},
        'teknisi': {
          'userId': 3,
          'nama': 'Budi Santoso',
          'noWa': null,
          'sektor': 'Sektor 1',
          'status': 'ONLINE',
          'rating': 4.8,
        },
        'jenisTindakan': null,
        'catatanPerbaikan': null,
        'fotoRedamanUrl': null,
        'fotoPerangkatUrl': null,
        'material': [],
        'rating': null,
        'ulasan': null,
        'createdAt': '2026-10-20T08:00:00+07:00',
        'diterimaAt': '2026-10-20T08:30:00+07:00',
        'selesaiAt': null,
      }),
    ),
  ];

  @override
  Future<List<Paket>> semuaPaket() async => [
    Paket.fromJson(paket20),
    Paket.fromJson(paket50),
    Paket.fromJson({
      'id': 3,
      'nama': 'Home 10 Mbps',
      'kecepatanMbps': 10,
      'harga': 100000,
      'aktif': false,
    }),
  ];

  static Map<String, dynamic> _tek(
    int id,
    String nama,
    String sektor,
    String status,
    double rating,
  ) => {
    'userId': id,
    'nama': nama,
    'noWa': '081300000000',
    'sektor': sektor,
    'status': status,
    'rating': rating,
  };

  @override
  Future<List<TeknisiAdmin>> daftarTeknisi() async => [
    TeknisiAdmin.fromJson({
      'teknisi': _tek(2, 'Budi Santoso', 'Sektor 1', 'ONLINE', 4.8),
      'email': 'budi@berconnect.id',
      'aktif': true,
      'tiketTerbuka': 1,
    }),
    TeknisiAdmin.fromJson({
      'teknisi': _tek(3, 'Ahmad Rizky', 'Sektor 2', 'ONLINE', 4.9),
      'email': 'ahmad@berconnect.id',
      'aktif': true,
      'tiketTerbuka': 0,
    }),
    TeknisiAdmin.fromJson({
      'teknisi': _tek(5, 'Citra Lestari', 'Sektor 3', 'OFFLINE', 0),
      'email': 'citra@berconnect.id',
      'aktif': false,
      'tiketTerbuka': 0,
    }),
  ];

  static Map<String, dynamic> _tiket(
    int id,
    String status, {
    bool ditolak = false,
  }) => {
    'id': id,
    'nomor': 'TKT-20261020-0$id',
    'jenis': 'PERBAIKAN',
    'jenisKendala': 'LOS_MERAH',
    'deskripsi': 'Lampu LOS merah sejak pagi',
    'status': status,
    'pelanggan': {
      'userId': 82,
      'kode': 'CUST-082',
      'nama': id == 1 ? 'Rani Anggraini' : 'Budi Hartono',
      'noWa': '081234567890',
      'alamat': 'Jl. Mawar No. 12, RT 02/RW 05, Sukamaju',
      'patokan': 'Depan Warung Bu Sri',
      'odp': 'ODP-MWR-01',
      'port': 3,
    },
    'teknisi': ditolak
        ? null
        : _tek(2, 'Budi Santoso', 'Sektor 1', 'ONLINE', 4.8),
    'jenisTindakan': null,
    'catatanPerbaikan': null,
    'fotoRedamanUrl': null,
    'fotoPerangkatUrl': null,
    'material': [],
    'rating': null,
    'ulasan': null,
    'createdAt': '2026-10-20T08:00:00+07:00',
    'diterimaAt': status == 'DIPROSES' ? '2026-10-20T08:20:00+07:00' : null,
    'selesaiAt': null,
  };

  @override
  Future<List<Tiket>> tiketBerjalan() async => [
    Tiket.fromJson(_tiket(1, 'DIPROSES')),
    Tiket.fromJson(_tiket(2, 'MENUNGGU', ditolak: true)),
  ];

  @override
  Future<Tiket> tiket(int id) async => id == 9
      ? Tiket.fromJson({
          ..._tiket(9, 'SELESAI'),
          'jenis': 'PEMASANGAN',
          'pelanggan': {
            'userId': 90,
            'kode': 'CUST-090',
            'nama': 'Siti Rahma',
            'noWa': null,
            'alamat': 'Jl. Mawar',
            'patokan': 'Warung',
            'odp': null,
            'port': null,
          },
        })
      : Tiket.fromJson(_tiket(1, 'DIPROSES'));

  @override
  Future<List<BannerAdmin>> semuaBanner() async => [
    BannerAdmin.fromJson({
      'id': 1,
      'judul': 'Promo Hari Raya',
      'deskripsi': 'Upgrade ke 50 Mbps cuma nambah Rp20rb/bln!',
      'gambarUrl': null,
      'aktif': true,
      'urutan': 0,
    }),
    BannerAdmin.fromJson({
      'id': 2,
      'judul': 'Gratis Pasang Agustus',
      'deskripsi': 'Khusus pelanggan baru',
      'gambarUrl': null,
      'aktif': false,
      'urutan': 1,
    }),
  ];

  @override
  Future<List<BroadcastItem>> riwayatBroadcast() async => [
    BroadcastItem.fromJson({
      'id': 1,
      'judul': 'Maintenance ODP Mawar',
      'isi': 'Jaringan mati 13.00-15.00 WIB',
      'kategori': 'MAINTENANCE',
      'targetOdp': 'ODP-MWR-01',
      'jadwalMulai': '2026-10-21T13:00:00+07:00',
      'jadwalSelesai': null,
      'jumlahPenerima': 24,
      'createdAt': '2026-10-19T10:00:00+07:00',
    }),
  ];

  @override
  Future<List<String>> daftarOdp() async => ['ODP-MWR-01', 'ODP-MLT-02'];

  @override
  Future<LaporanKeuangan> laporanKeuangan(int tahun) async =>
      LaporanKeuangan.fromJson({
        'tahun': tahun,
        'totalDitagih': 4650000,
        'totalLunas': 3900000,
        'totalTunggakan': 300000,
        'bulanan': [
          {
            'bulan': 8,
            'jumlahTagihan': 9,
            'totalDitagih': 1350000,
            'totalLunas': 1350000,
            'totalMenungguVerifikasi': 0,
            'totalTunggakan': 0,
          },
          {
            'bulan': 9,
            'jumlahTagihan': 10,
            'totalDitagih': 1500000,
            'totalLunas': 1350000,
            'totalMenungguVerifikasi': 0,
            'totalTunggakan': 150000,
          },
          {
            'bulan': 10,
            'jumlahTagihan': 12,
            'totalDitagih': 1800000,
            'totalLunas': 1200000,
            'totalMenungguVerifikasi': 300000,
            'totalTunggakan': 150000,
          },
        ],
      });

  @override
  Future<List<AkunAdmin>> daftarAdmin() async => [
    AkunAdmin.fromJson({
      'id': 1,
      'email': 'admin@berconnect.id',
      'nama': 'Dewi',
      'noWa': null,
      'aktif': true,
    }),
    AkunAdmin.fromJson({
      'id': 9,
      'email': 'sari@berconnect.id',
      'nama': 'Sari',
      'noWa': null,
      'aktif': true,
    }),
  ];
}

class FakePel extends PelangganRepository {
  FakePel() : super(ApiClient());

  @override
  Future<Pengaturan> pengaturan() async => Pengaturan.fromJson({
    'namaUsaha': 'Berconnect',
    'waAdmin': '081200000000',
    'teksSyarat': '',
    'hariIni': '2026-10-20',
    'modeDemo': true,
    'tanggalSimulasi': null,
    'rekening': {
      'bank': 'BCA',
      'nomor': '123-456-7890',
      'atasNama': 'WiFi Lokal Admin',
    },
  });

  @override
  Future<int> jumlahBelumDibaca() async => 3;

  static Map<String, dynamic> _n(
    int id,
    String kat,
    String judul,
    String isi, {
    int? tiket,
    int? tagihan,
    int? pengajuan,
    bool dibaca = false,
  }) => {
    'id': id,
    'kategori': kat,
    'judul': judul,
    'isi': isi,
    'dibaca': dibaca,
    'tiketId': tiket,
    'tagihanId': tagihan,
    'pengajuanId': pengajuan,
    'createdAt': '2026-10-20T1$id:00:00+07:00',
    'broadcast': null,
  };

  @override
  Future<List<Notifikasi>> notifikasiSaya() async => [
    Notifikasi.fromJson(
      _n(
        4,
        'TAGIHAN',
        'Bukti bayar baru',
        'Rani Anggraini mengunggah bukti untuk INV-202610-082.',
        tagihan: 82,
      ),
    ),
    Notifikasi.fromJson(
      _n(
        3,
        'TIKET',
        'Pemasangan selesai',
        'CUST-090 siap diaktivasi.',
        tiket: 9,
      ),
    ),
    Notifikasi.fromJson(
      _n(
        2,
        'PENGAJUAN',
        'Pengajuan baru',
        'Budi Hartono (CUST-041) mengajukan pause.',
        pengajuan: 2,
      ),
    ),
    Notifikasi.fromJson(
      _n(
        1,
        'TIKET',
        'Tiket perlu dialihkan',
        'Ahmad menolak TKT-20261020-02: sedang di Sektor 3',
        tiket: 2,
        dibaca: true,
      ),
    ),
  ];

  @override
  Future<void> tandaiDibaca([int? id]) async {}
}

class _Sesi extends Session {
  _Sesi() : super(ApiClient(), MemoryTokenStore(), AuthRepository(ApiClient()));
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
  Get.put<AdminRepository>(FakeAdmin(), permanent: true);
  final s = Get.put<Session>(_Sesi(), permanent: true);
  s.user.value = UserModel.fromJson({
    'id': 1,
    'email': 'admin@berconnect.id',
    'nama': 'Dewi',
    'noWa': null,
    'role': 'ADMIN',
    'pelanggan': null,
    'teknisi': null,
  });
  await t.pumpWidget(const BerconnectApp(ruteAwal: '/admin'));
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

  testWidgets('27 overview', (t) => foto(t, 'admin_27_overview', tinggi: 1500));
  testWidgets(
    '07 e-billing',
    (t) => foto(t, 'admin_07_ebilling', tab: 1, tinggi: 1150),
  );
  testWidgets(
    '28 detail finansial',
    (t) => foto(
      t,
      'admin_28_detail',
      rute: '/admin/pelanggan',
      args: 82,
      tinggi: 1500,
    ),
  );
  testWidgets(
    '28b detail pendaftar',
    (t) => foto(
      t,
      'admin_28b_detail_pendaftar',
      rute: '/admin/pelanggan',
      args: 90,
      tinggi: 1150,
    ),
  );
  testWidgets(
    '29 edit pelanggan',
    (t) => foto(
      t,
      'admin_29_edit',
      rute: '/admin/pelanggan/edit',
      args: 82,
      tinggi: 1500,
    ),
  );
  testWidgets(
    '30 pengajuan',
    (t) =>
        foto(t, 'admin_30_pengajuan', rute: '/admin/pengajuan', tinggi: 1250),
  );
  testWidgets(
    'pendaftar baru',
    (t) => foto(t, 'admin_pendaftar', rute: '/admin/pendaftar', tinggi: 1150),
  );
  testWidgets('33 pengaturan', (t) => foto(t, 'admin_33_pengaturan', tab: 4));
  testWidgets(
    '32 teknisi & penugasan',
    (t) => foto(t, 'admin_32_teknisi', tab: 2, tinggi: 1350),
  );
  testWidgets(
    '31 broadcast',
    (t) => foto(t, 'admin_31_broadcast', tab: 3, tinggi: 1600),
  );
  testWidgets(
    'pantau tiket',
    (t) => foto(t, 'admin_pantau_tiket', rute: '/admin/tiket', args: 1),
  );
  testWidgets(
    'tambah teknisi',
    (t) => foto(t, 'admin_tambah_teknisi', rute: '/admin/teknisi/form'),
  );
  testWidgets(
    'kelola paket',
    (t) => foto(t, 'admin_paket', rute: '/admin/paket'),
  );
  testWidgets(
    'laporan keuangan',
    (t) => foto(t, 'admin_laporan', rute: '/admin/laporan'),
  );
  testWidgets('akun admin', (t) => foto(t, 'admin_akun', rute: '/admin/akun'));
  testWidgets(
    'pengaturan aplikasi',
    (t) => foto(
      t,
      'admin_pengaturan_aplikasi',
      rute: '/admin/pengaturan-aplikasi',
      tinggi: 1450,
    ),
  );
  testWidgets(
    'banner form',
    (t) => foto(t, 'admin_banner', rute: '/admin/banner'),
  );

  // ---------- lonceng notifikasi admin ----------
  testWidgets('lonceng admin: badge di overview', (t) async {
    await foto(t, 'admin_27_overview', tinggi: 1500);
    expect(find.byType(Badge), findsOneWidget);
    expect(find.text('3'), findsWidgets);
  });
  testWidgets('lonceng admin: bukti bayar membuka tab E-Billing', (t) async {
    await foto(t, 'admin_notifikasi', rute: '/notifikasi');
    await t.tap(find.text('Bukti bayar baru'));
    await t.pumpAndSettle();
    expect(find.text('Verifikasi E-Billing'), findsOneWidget);
    expect(find.text('Info untuk Anda'), findsNothing);
  });
  testWidgets('lonceng admin: pengajuan membuka Persetujuan H-3', (t) async {
    await foto(t, 'admin_notifikasi', rute: '/notifikasi');
    await t.tap(find.text('Pengajuan baru'));
    await t.pumpAndSettle();
    expect(find.text('Persetujuan Langganan H-3'), findsOneWidget);
  });
  testWidgets('lonceng admin: pemasangan selesai membuka detail pelanggan', (
    t,
  ) async {
    await foto(t, 'admin_notifikasi', rute: '/notifikasi');
    await t.tap(find.text('Pemasangan selesai'));
    await t.pumpAndSettle();
    expect(find.text('Detail Finansial Pelanggan'), findsOneWidget);
    expect(find.text('Siti Rahma'), findsOneWidget);
  });
}
