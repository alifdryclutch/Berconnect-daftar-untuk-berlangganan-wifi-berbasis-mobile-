// Tes kontrak AdminRepository ke backend sungguhan (backend harus jalan).
//   flutter test --tags backend
@Tags(['backend'])
library;

import 'dart:typed_data';

import 'package:berconnect/core/api/api_client.dart';
import 'package:berconnect/core/format.dart';
import 'package:berconnect/data/repositories/admin_repository.dart';
import 'package:berconnect/data/repositories/auth_repository.dart';
import 'package:berconnect/data/repositories/pelanggan_repository.dart';
import 'package:berconnect/modules/admin/notifikasi_admin.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

XFile _foto() => XFile.fromData(
  Uint8List.fromList([
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    ...List.filled(64, 0),
  ]),
  name: 'f.png',
);

Future<ApiClient> _login(String email, String pw) async {
  final api = ApiClient();
  api.token = (await AuthRepository(api).login(email, pw)).token;
  return api;
}

void main() {
  late ApiClient adminApi, budi, pelApi;
  late AdminRepository admin;
  late PelangganRepository pel;
  late int pid, budiId;
  late DateTime hariIni;
  final kode = DateTime.now().millisecondsSinceEpoch;
  final email = 'admin-kontrak$kode@tes.id';
  final nama = 'Admin Kontrak $kode';

  Future<void> simulasi(DateTime? t) => adminApi.query(
    r'mutation($t: Date) { aturTanggalSimulasi(tanggal: $t) { tagihanTerbit } }',
    {'t': t == null ? null : tanggalApi(t)},
  );

  setUpAll(() async {
    adminApi = await _login('admin@berconnect.id', 'admin12345');
    admin = AdminRepository(adminApi);
    budi = await _login('budi@berconnect.id', 'teknisi123');
    budiId = (await budi.query('{ me { id } }'))['me']['id'];
    await simulasi(null);
    pelApi = ApiClient();
    pel = PelangganRepository(pelApi);
    final paket = await pel.daftarPaket();
    final h = await AuthRepository(pelApi).register({
      'nama': nama,
      'noWa': '081200002222',
      'email': email,
      'password': 'rahasia123',
      'konfirmasiPassword': 'rahasia123',
      'alamatJalan': 'Jl. Uji 2',
      'rt': '3',
      'rw': '4',
      'kelurahan': 'Sukamaju',
      'patokan': 'Pos ronda',
      'paketId': paket.first.id,
      'setujuSyarat': true,
    });
    pelApi.token = h.token;
    pid = h.user.id;
    hariIni = (await pel.pengaturan()).hariIni;
  });

  tearDownAll(() => simulasi(null));

  test('overview: ringkasan, pencarian, detail, paket', () async {
    final k = await admin.ringkasan();
    expect(k.menungguPemasangan, greaterThan(0));
    final hasil = await admin.cariPelanggan(
      statusJaringan: 'MENUNGGU_PEMASANGAN',
    );
    expect(hasil.map((x) => x.userId), contains(pid));
    expect((await admin.cariPelanggan(kata: nama)).single.email, email);
    final d = await admin.pelangganDetail(pid);
    expect(d.data.statusJaringan, 'MENUNGGU_PEMASANGAN');
    expect(d.tagihanBerjalan, isNull);
    expect(await admin.semuaPaket(), isNotEmpty);
  });

  test('aktivasi: tugaskan, alihkan, pemasangan selesai, aktivasi', () async {
    final teknisi = await admin.daftarTeknisi();
    expect(teknisi.map((t) => t.teknisi.userId), contains(budiId));
    final ahmad = teknisi.firstWhere((t) => t.teknisi.userId != budiId);

    await admin.tugaskanPemasangan(pid, ahmad.teknisi.userId);
    var tk = (await admin.tiketPemasangan())
        .firstWhere((x) => x.pelangganId == pid)
        .tiket;
    expect(tk.teknisi!.nama, ahmad.teknisi.nama);
    await admin.alihkanTiket(tk.id, budiId);
    tk = (await admin.tiketPemasangan())
        .firstWhere((x) => x.pelangganId == pid)
        .tiket;
    expect(tk.teknisi!.userId, budiId);

    await expectLater(
      admin.aktivasi(pid, hariIni.add(const Duration(days: 30))),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'm',
          contains('belum selesai'),
        ),
      ),
    );

    await budi.query(r'mutation($i: Int!) { terimaTiket(id: $i) { id } }', {
      'i': tk.id,
    });
    await budi.query(
      r'mutation($i: Int!, $l: LaporanPengerjaanInput!) { selesaikanTiket(id: $i, input: $l) { id } }',
      {
        'i': tk.id,
        'l': {
          'jenisTindakan': 'Pemasangan',
          'catatanPerbaikan': 'OK',
          'fotoPerangkatUrl': await budi.upload(_foto()),
          'odp': 'ODP-UJI-02',
          'port': 5,
          'router': 'Huawei HG8245',
          'serialNumber': 'HW123',
        },
      },
    );
    await admin.aktivasi(pid, hariIni.add(const Duration(days: 10)));
    final d = await admin.pelangganDetail(pid);
    expect(d.data.statusJaringan, 'AKTIF');
    expect(d.data.serialNumber, 'HW123');
    expect(d.riwayatPerbaikan.single.jenis, 'PEMASANGAN');
  });

  test('e-billing: tolak lalu setujui pembayaran', () async {
    await simulasi(
      hariIni.add(const Duration(days: 3)),
    ); // H-7 -> tagihan terbit
    final t = (await pel.tagihanAktif())!;
    await pel.unggahBukti(t.id, await pel.upload(_foto()));

    final antre = await admin.daftarTagihan(status: 'MENUNGGU_VERIFIKASI');
    final x = antre.firstWhere((a) => a.id == t.id);
    expect(x.pelanggan!.userId, pid);
    expect(
      (await admin.tolakPembayaran(t.id, 'Bukti buram')).status,
      'DITOLAK',
    );
    expect(
      (await admin.daftarTagihan(cari: nama)).first.alasanTolak,
      'Bukti buram',
    );

    await pel.unggahBukti(t.id, await pel.upload(_foto()));
    expect((await admin.setujuiPembayaran(t.id)).status, 'LUNAS');
    final d = await admin.pelangganDetail(pid);
    expect(d.riwayatTagihan.single.status, 'LUNAS');
    expect(await admin.daftarTagihan(hanyaJatuhTempo: true), isA<List>());
  });

  test(
    'lonceng admin: notifikasi masuk & diarahkan ke layar yang tepat',
    () async {
      final notif = await PelangganRepository(adminApi).notifikasiSaya();
      // Dari alur sebelumnya: pemasangan selesai (Budi) & bukti bayar diunggah pelanggan
      final pasang = notif.firstWhere(
        (n) => n.judul == 'Pemasangan selesai',
        orElse: () => throw StateError('notifikasi pemasangan tidak ada'),
      );
      final tujuanPasang = await tujuanNotifikasiAdmin(pasang, admin);
      expect(tujuanPasang!.rute, '/admin/pelanggan');
      expect(tujuanPasang.args, isA<int>());

      final bukti = notif.firstWhere((n) => n.judul == 'Bukti bayar baru');
      expect(bukti.tagihanId, isNotNull);
      expect((await tujuanNotifikasiAdmin(bukti, admin))!.tab, 1);

      expect(
        await PelangganRepository(adminApi).jumlahBelumDibaca(),
        greaterThan(0),
      );
    },
  );

  test('pengajuan H-3: tolak & setujui', () async {
    final paket = await pel.daftarPaket();
    final me = await AuthRepository(pelApi).me();
    final tujuan = paket.firstWhere((p) => p.id != me.pelanggan!.paket.id);
    final pg = await pel.ajukan({
      'jenis': 'GANTI_PAKET',
      'alasan': '',
      'paketTujuanId': tujuan.id,
    });

    final daftar = await admin.daftarPengajuan(
      status: 'MENUNGGU',
      jenis: 'GANTI_PAKET',
    );
    final x = daftar.firstWhere((a) => a.id == pg.id);
    expect(x.validH3, isTrue);
    expect(x.paketSaatIni!.id, me.pelanggan!.paket.id);
    expect(x.pelanggan!.userId, pid);
    final notifPg = (await PelangganRepository(
      adminApi,
    ).notifikasiSaya()).firstWhere((n) => n.pengajuanId == pg.id);
    expect(notifPg.judul, 'Pengajuan baru');
    expect(
      (await tujuanNotifikasiAdmin(notifPg, admin))!.rute,
      '/admin/pengajuan',
    );
    await admin.tolakPengajuan(pg.id, 'Coba lagi bulan depan');
    expect(
      (await admin.daftarPengajuan())
          .firstWhere((a) => a.id == pg.id)
          .alasanTolak,
      'Coba lagi bulan depan',
    );

    final pg2 = await pel.ajukan({
      'jenis': 'GANTI_PAKET',
      'alasan': '',
      'paketTujuanId': tujuan.id,
    });
    await admin.setujuiPengajuan(pg2.id);
    expect(
      (await admin.pelangganDetail(pid)).data.paketBerikutnya!.id,
      tujuan.id,
    );
  });

  test(
    'kelola pelanggan: edit, verifikasi lokasi, isolir/aktifkan, log',
    () async {
      await admin.updatePelanggan(pid, {
        'patokan': 'Samping pos ronda',
        'port': 6,
        'router': 'ZTE F670',
      });
      await pel.pengaturan();
      var d = await admin.pelangganDetail(pid);
      expect(d.data.port, 6);
      expect(d.data.router, 'ZTE F670');

      await AuthRepository(pelApi).updateProfil({'alamatJalan': 'Jl. Uji 3'});
      expect(
        (await admin.pelangganDetail(pid)).data.statusVerifikasiLokasi,
        'BELUM_DIVERIFIKASI',
      );
      await admin.verifikasiLokasi(pid);
      expect(
        (await admin.pelangganDetail(pid)).data.statusVerifikasiLokasi,
        'TERVERIFIKASI',
      );

      await admin.ubahStatusJaringan(pid, 'ISOLIR', 'Uji isolir');
      expect((await admin.pelangganDetail(pid)).data.statusJaringan, 'ISOLIR');
      await admin.ubahStatusJaringan(pid, 'AKTIF', 'Janji bayar');
      d = await admin.pelangganDetail(pid);
      expect(d.data.statusJaringan, 'AKTIF');

      final log = await admin.logPelanggan(pid);
      expect(
        log.map((l) => l.aksi),
        containsAll(['AKTIVASI', 'MANUAL_ISOLIR', 'MANUAL_AKTIF']),
      );
      expect(log.first.oleh, isNotNull);
    },
  );
}
