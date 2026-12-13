// Tes kontrak TeknisiRepository ke backend sungguhan (backend harus jalan).
//   flutter test --tags backend
// Membuat akun uji @tes.id — bersihkan dengan backend/tests/bersihkan_data_uji.sql
@Tags(['backend'])
library;

import 'dart:typed_data';

import 'package:berconnect/core/api/api_client.dart';
import 'package:berconnect/data/repositories/admin_repository.dart';
import 'package:berconnect/data/repositories/auth_repository.dart';
import 'package:berconnect/data/repositories/pelanggan_repository.dart';
import 'package:berconnect/data/repositories/teknisi_repository.dart';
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
  late AdminRepository admin;
  late TeknisiRepository budi;
  late PelangganRepository pel;
  late ApiClient pelApi;
  late int pid, budiId;
  final kode = DateTime.now().millisecondsSinceEpoch;
  final nama = 'Teknisi Kontrak $kode';
  final odp = 'ODP-TK-$kode';

  Map<String, dynamic> laporan(String? url, {bool pasang = false}) => {
    'jenisTindakan': pasang ? 'Pemasangan Baru' : 'Perbaikan Kabel Putus',
    'catatanPerbaikan': 'Selesai dikerjakan',
    'fotoPerangkatUrl': url,
    'fotoRedamanUrl': null,
    'material': [
      {'nama': 'Kabel Dropcore', 'jumlah': 30.0, 'satuan': 'm'},
    ],
    if (pasang) ...{
      'odp': odp,
      'port': 7,
      'router': 'ZTE F660',
      'serialNumber': 'SN-$kode',
    },
  };

  setUpAll(() async {
    final adminApi = await _login('admin@berconnect.id', 'admin12345');
    admin = AdminRepository(adminApi);
    await adminApi.query(
      'mutation { aturTanggalSimulasi(tanggal: null) { tagihanTerbit } }',
    );
    final budiApi = await _login('budi@berconnect.id', 'teknisi123');
    budi = TeknisiRepository(budiApi);
    budiId = (await budiApi.query('{ me { id } }'))['me']['id'];
    pelApi = ApiClient();
    pel = PelangganRepository(pelApi);
    final h = await AuthRepository(pelApi).register({
      'nama': nama,
      'noWa': '081200003333',
      'email': 'teknisi-kontrak$kode@tes.id',
      'password': 'rahasia123',
      'konfirmasiPassword': 'rahasia123',
      'alamatJalan': 'Jl. Uji 9',
      'rt': '1',
      'rw': '1',
      'kelurahan': 'Sukamaju',
      'patokan': 'Dekat lapangan',
      'paketId': (await pel.daftarPaket()).first.id,
      'setujuSyarat': true,
    });
    pelApi.token = h.token;
    pid = h.user.id;
  });

  test('status online/offline & ringkasan', () async {
    expect(await budi.ubahStatus(false), 'OFFLINE');
    expect(await budi.ubahStatus(true), 'ONLINE');
    final r = await budi.ringkasan();
    expect(r.tiketAktif, greaterThanOrEqualTo(0));
  });

  test(
    'pemasangan: terima, laporan dengan data teknis -> admin aktivasi',
    () async {
      await admin.tugaskanPemasangan(pid, budiId);
      final tugas = (await budi.tiketSaya()).firstWhere(
        (t) => t.pelangganId == pid,
      );
      expect(tugas.pemasangan, isTrue);
      expect(tugas.status, 'MENUNGGU');
      expect(tugas.namaPelanggan, nama);
      expect(tugas.noWaPelanggan, '081200003333');

      final diterima = await budi.terima(tugas.id);
      expect(diterima.status, 'DIPROSES');
      expect(diterima.durasi, isNotNull);

      final url = await budi.upload(_foto());
      await expectLater(
        budi.selesaikan(tugas.id, laporan(url)..remove('odp')),
        throwsA(isA<ApiException>()),
      );
      final selesai = await budi.selesaikan(
        tugas.id,
        laporan(url, pasang: true),
      );
      expect(selesai.status, 'SELESAI');
      expect(selesai.material.single.teks, 'Kabel Dropcore 30 m');
      expect(selesai.odpPelanggan, odp);
      expect(selesai.bisaDiubahSampai, isNotNull);

      // Kirim ulang tiket yang sudah selesai ditolak, diarahkan ke Edit Laporan
      await expectLater(
        budi.selesaikan(tugas.id, laporan(url, pasang: true)),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'm',
            contains('Edit Laporan'),
          ),
        ),
      );
      // Koreksi laporan: port salah ketik 7 -> 8, foto lama dipertahankan
      final dikoreksi = await budi.ubahLaporan(tugas.id, {
        ...laporan(null, pasang: true),
        'port': 8,
        'catatanPerbaikan': 'Port dikoreksi',
      });
      expect(dikoreksi.catatanPerbaikan, 'Port dikoreksi');
      expect(dikoreksi.portPelanggan, 8);
      expect(dikoreksi.fotoPerangkatUrl, url);
      expect((await admin.pelangganDetail(pid)).data.port, 8);
      expect(
        (await admin.logPelanggan(pid)).map((l) => l.aksi),
        contains('LAPORAN_DIUBAH'),
      );
      // Teknisi lain tidak bisa mengedit
      final ahmadApi = await _login('ahmad@berconnect.id', 'teknisi123');
      await expectLater(
        TeknisiRepository(ahmadApi)
            .ubahLaporan(tugas.id, laporan(null, pasang: true)),
        throwsA(isA<ApiException>()),
      );

      await admin.aktivasi(
        pid,
        (await pel.pengaturan()).hariIni.add(const Duration(days: 20)),
      );
    },
  );

  test('perbaikan: tolak lalu terima & selesaikan', () async {
    final t1 = await pel.buatTiket('LOS_MERAH', 'LOS merah', budiId);
    await budi.tolak(t1.id, 'Sedang di lokasi lain');
    expect((await budi.tiketSaya()).any((t) => t.id == t1.id), isFalse);
    await pel.batalkanTiket(t1.id);

    final t2 = await pel.buatTiket('LAMBAT', 'Lambat sejak pagi', budiId);
    final detail = await budi.tiket(t2.id);
    expect(detail.odpPelanggan, odp);
    expect(detail.portPelanggan, 8); // sudah dikoreksi lewat Edit Laporan
    await budi.terima(t2.id);
    expect((await budi.ringkasan()).tiketAktif, greaterThanOrEqualTo(1));
    // Foto boleh dikosongkan (keputusan user 2026-12-07)
    final s = await budi.selesaikan(t2.id, laporan(null));
    expect(s.jenisTindakan, 'Perbaikan Kabel Putus');
    expect(s.fotoPerangkatUrl, isNull);
    expect((await budi.ringkasan()).selesaiHariIni, greaterThanOrEqualTo(2));
  });

  test('cari pelanggan & ODP, riwayat perbaikan, verifikasi lokasi', () async {
    expect(await budi.daftarOdp(), contains(odp));
    final hasil = await budi.cariPelanggan(odp: odp);
    expect(hasil.single.nama, nama);
    expect(hasil.single.data.router, 'ZTE F660');
    expect((await budi.cariPelanggan(kata: nama)).single.data.port, 8);

    await AuthRepository(pelApi)
        .updateProfil({'patokan': 'Dekat lapangan bola'});
    final d = await budi.pelangganDetail(pid);
    expect(d.data.statusVerifikasiLokasi, 'BELUM_DIVERIFIKASI');
    expect(d.riwayatPerbaikan.length, 3);
    expect(d.tagihanBerjalan, isNull); // data finansial tidak untuk teknisi
    await budi.verifikasiLokasi(pid);
    expect(
      (await budi.pelangganDetail(pid)).data.statusVerifikasiLokasi,
      'TERVERIFIKASI',
    );
  });
}
