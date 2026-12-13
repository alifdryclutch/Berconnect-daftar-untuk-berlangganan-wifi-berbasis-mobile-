// Tes kontrak fitur Admin lanjutan: paket, akun, teknisi, tiket, banner, broadcast,
// laporan keuangan, pengaturan & mode demo. Bersihkan sesudahnya:
//   docker compose exec -T db psql -U berconnect -d berconnect < backend/tests/bersihkan_data_uji.sql
@Tags(['backend'])
library;

import 'package:berconnect/core/api/api_client.dart';
import 'package:berconnect/data/repositories/admin_repository.dart';
import 'package:berconnect/data/repositories/auth_repository.dart';
import 'package:berconnect/data/repositories/pelanggan_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AdminRepository admin;
  late PelangganRepository publik;
  final kode = DateTime.now().millisecondsSinceEpoch;

  setUpAll(() async {
    final api = ApiClient();
    api.token = (await AuthRepository(
      api,
    ).login('admin@berconnect.id', 'admin12345')).token;
    admin = AdminRepository(api);
    publik = PelangganRepository(ApiClient());
  });

  test('kelola paket: tambah, ubah, nonaktifkan', () async {
    await admin.simpanPaket({
      'nama': 'Paket Uji $kode',
      'kecepatanMbps': 75,
      'harga': 210000,
    });
    var p = (await admin.semuaPaket()).firstWhere(
      (x) => x.nama == 'Paket Uji $kode',
    );
    expect(p.aktif, isTrue);
    expect((await publik.daftarPaket()).map((x) => x.id), contains(p.id));
    await admin.simpanPaket({
      'nama': 'Paket Uji $kode',
      'kecepatanMbps': 75,
      'harga': 220000,
      'aktif': false,
    }, id: p.id);
    p = (await admin.semuaPaket()).firstWhere((x) => x.id == p.id);
    expect(p.harga, 220000);
    expect(p.aktif, isFalse);
    expect(
      (await publik.daftarPaket()).map((x) => x.id),
      isNot(contains(p.id)),
    );
  });

  test('akun teknisi & admin: tambah, ubah, nonaktifkan', () async {
    await admin.tambahTeknisi({
      'nama': 'Teknisi Uji',
      'email': 'tek$kode@tes.id',
      'noWa': '081211110000',
      'password': 'rahasia123',
      'sektor': 'Sektor Uji',
    });
    var t = (await admin.daftarTeknisi()).firstWhere(
      (x) => x.email == 'tek$kode@tes.id',
    );
    await admin.ubahTeknisi(
      t.teknisi.userId,
      sektor: 'Sektor 9',
      nama: 'Teknisi Uji Baru',
    );
    t = (await admin.daftarTeknisi()).firstWhere(
      (x) => x.email == 'tek$kode@tes.id',
    );
    expect(t.teknisi.sektor, 'Sektor 9');
    expect(t.teknisi.nama, 'Teknisi Uji Baru');
    await admin.ubahStatusAkun(t.teknisi.userId, false);
    expect(
      (await admin.daftarTeknisi())
          .firstWhere((x) => x.email == 'tek$kode@tes.id')
          .aktif,
      isFalse,
    );
    await expectLater(
      AuthRepository(ApiClient()).login('tek$kode@tes.id', 'rahasia123'),
      throwsA(isA<ApiException>()),
    );

    await admin.tambahAdmin({
      'nama': 'Admin Uji',
      'email': 'adm$kode@tes.id',
      'noWa': '081211112222',
      'password': 'rahasia123',
    });
    expect(
      (await admin.daftarAdmin()).map((a) => a.email),
      contains('adm$kode@tes.id'),
    );
  });

  test('tiket berjalan: pantau, alihkan, batalkan', () async {
    final api = ApiClient();
    final h = await AuthRepository(api).register({
      'nama': 'Tiket Uji $kode',
      'noWa': '081211113333',
      'email': 'tiket$kode@tes.id',
      'password': 'rahasia123',
      'konfirmasiPassword': 'rahasia123',
      'alamatJalan': 'Jl. Uji',
      'rt': '1',
      'rw': '1',
      'kelurahan': 'Uji',
      'patokan': 'Uji',
      'paketId': (await publik.daftarPaket()).first.id,
      'setujuSyarat': true,
    });
    final teknisi = (await admin.daftarTeknisi())
        .where((t) => t.aktif)
        .toList();
    await admin.tugaskanPemasangan(h.user.id, teknisi.first.teknisi.userId);
    final berjalan = await admin.tiketBerjalan();
    final t = berjalan.firstWhere((x) => x.pelangganId == h.user.id);
    expect(t.status, 'MENUNGGU');
    await admin.alihkanTiket(t.id, teknisi.last.teknisi.userId);
    expect(
      (await admin.tiket(t.id)).teknisi!.userId,
      teknisi.last.teknisi.userId,
    );
    await admin.batalkanTiket(t.id);
    expect((await admin.tiket(t.id)).status, 'DIBATALKAN');
    expect((await admin.tiketBerjalan()).any((x) => x.id == t.id), isFalse);

    // ODP khusus uji untuk tes broadcast (agar pelanggan demo tidak menerima notifikasi)
    await admin.updatePelanggan(h.user.id, {'odp': 'ODP-UJI-$kode'});
  });

  test('banner & broadcast', () async {
    await admin.simpanBanner({
      'judul': 'Banner Uji $kode',
      'deskripsi': 'tes',
      'aktif': false,
      'urutan': 9,
    });
    final b = (await admin.semuaBanner()).firstWhere(
      (x) => x.judul == 'Banner Uji $kode',
    );
    expect((await publik.daftarBanner()).any((x) => x.id == b.id), isFalse);
    await admin.simpanBanner({
      'judul': b.judul,
      'deskripsi': 'tes',
      'aktif': true,
      'urutan': 9,
    }, id: b.id);
    expect((await publik.daftarBanner()).any((x) => x.id == b.id), isTrue);
    await admin.hapusBanner(b.id);
    expect((await admin.semuaBanner()).any((x) => x.id == b.id), isFalse);

    expect(await admin.daftarOdp(), contains('ODP-UJI-$kode'));
    await expectLater(
      admin.kirimBroadcast({
        'judul': 'x',
        'isi': 'y',
        'kategori': 'MAINTENANCE',
        'targetOdp': 'ODP-UJI-$kode',
      }),
      throwsA(isA<ApiException>()),
    );
    final kirim = await admin.kirimBroadcast({
      'judul': 'Maintenance Uji',
      'isi': 'Mati sebentar',
      'kategori': 'MAINTENANCE',
      'targetOdp': 'ODP-UJI-$kode',
      'jadwalMulai': DateTime.now().toUtc().toIso8601String(),
    });
    expect(kirim.jumlahPenerima, 1);
    expect((await admin.riwayatBroadcast()).first.id, kirim.id);
  });

  test('laporan keuangan, pengaturan & mode demo', () async {
    final hariIni = (await publik.pengaturan()).hariIni;
    final l = await admin.laporanKeuangan(hariIni.year);
    expect(l.tahun, hariIni.year);
    expect(l.ditagih, greaterThanOrEqualTo(l.lunas));

    final asli = await publik.pengaturan();
    await admin.ubahPengaturan({'bankNama': 'BRI'});
    expect((await publik.pengaturan()).rekening.bank, 'BRI');
    await admin.ubahPengaturan({'bankNama': asli.rekening.bank});
    expect((await publik.pengaturan()).rekening.bank, asli.rekening.bank);

    expect(asli.modeDemo, isTrue);
    final h = await admin.aturTanggalSimulasi(
      hariIni.add(const Duration(days: 1)),
    );
    expect(DateTime.parse(h['tanggal']), hariIni.add(const Duration(days: 1)));
    expect((await publik.pengaturan()).tanggalSimulasi, isNotNull);
    await admin.aturTanggalSimulasi(null);
    expect((await publik.pengaturan()).tanggalSimulasi, isNull);
  });
}
