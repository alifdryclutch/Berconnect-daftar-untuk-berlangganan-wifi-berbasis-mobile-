// Tes kontrak: semua fungsi repository Pelanggan dijalankan ke backend sungguhan,
// memastikan query GraphQL cocok dengan skema & model bisa mem-parsing respons.
//
// Butuh backend jalan:  docker compose up -d
// Jalankan:             flutter test test/api_kontrak_test.dart
@Tags(['backend'])
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:berconnect/core/api/api_client.dart';
import 'package:berconnect/core/format.dart';
import 'package:berconnect/data/repositories/auth_repository.dart';
import 'package:berconnect/data/repositories/pelanggan_repository.dart';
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
  name: 'bukti.png',
);

Future<ApiClient> _login(String email, String password) async {
  final api = ApiClient();
  api.token = (await AuthRepository(api).login(email, password)).token;
  return api;
}

void main() {
  late ApiClient admin, budi, pelApi;
  late AuthRepository auth;
  late PelangganRepository repo;
  late int userId, budiId;
  final email = 'kontrak${DateTime.now().millisecondsSinceEpoch}@tes.id';

  Future<Map<String, dynamic>> q(
    ApiClient api,
    String query, [
    Map<String, dynamic>? v,
  ]) => api.query(query, v);

  Future<void> simulasi(DateTime? t) => q(
    admin,
    r'mutation($t: Date) { aturTanggalSimulasi(tanggal: $t) { tagihanTerbit } }',
    {'t': t == null ? null : tanggalApi(t)},
  );

  Future<void> selesaikanOlehBudi(
    int tiketId, {
    bool pemasangan = false,
  }) async {
    await q(budi, r'mutation($i: Int!) { terimaTiket(id: $i) { status } }', {
      'i': tiketId,
    });
    final foto = await budi.upload(_foto());
    await q(
      budi,
      r'mutation($i: Int!, $l: LaporanPengerjaanInput!) { selesaikanTiket(id: $i, input: $l) { status } }',
      {
        'i': tiketId,
        'l': {
          'jenisTindakan': pemasangan ? 'Pemasangan baru' : 'Perbaikan kabel',
          'catatanPerbaikan': 'OK',
          'fotoPerangkatUrl': foto,
          'material': [
            {'nama': 'Kabel Dropcore', 'jumlah': 25, 'satuan': 'm'},
          ],
          if (pemasangan) ...{
            'odp': 'ODP-TES-01',
            'port': 2,
            'router': 'ZTE F660',
            'serialNumber': 'SN1',
          },
        },
      },
    );
  }

  setUpAll(() async {
    admin = await _login('admin@berconnect.id', 'admin12345');
    budi = await _login('budi@berconnect.id', 'teknisi123');
    budiId = (await q(budi, '{ me { id } }'))['me']['id'];
    await simulasi(null);
    pelApi = ApiClient();
    auth = AuthRepository(pelApi);
    repo = PelangganRepository(pelApi);
  });

  tearDownAll(() async => simulasi(null));

  test('registrasi + data awal (status Menunggu Pemasangan)', () async {
    final paket = await repo.daftarPaket();
    expect(paket, isNotEmpty);
    final h = await auth.register({
      'nama': 'Tes Kontrak',
      'noWa': '081200001111',
      'email': email,
      'password': 'rahasia123',
      'konfirmasiPassword': 'rahasia123',
      'alamatJalan': 'Jl. Tes 1',
      'rt': '1',
      'rw': '2',
      'kelurahan': 'Sukamaju',
      'patokan': 'Depan masjid',
      'paketId': paket.first.id,
      'setujuSyarat': true,
    });
    pelApi.token = h.token;
    userId = h.user.id;
    expect(h.user.pelanggan!.statusJaringan, 'MENUNGGU_PEMASANGAN');
    expect((await repo.pengaturan()).rekening.bank, isNotEmpty);
    await repo.daftarBanner();
    expect(await repo.tagihanAktif(), isNull);
    expect((await repo.statusPengajuan()).terkunci, isTrue);
    expect(await repo.jumlahBelumDibaca(), greaterThanOrEqualTo(0));
  });

  test('aktivasi (admin + teknisi) lalu tagihan & upload bukti', () async {
    final tk = await q(
      admin,
      r'mutation($p: Int!, $t: Int!) { tugaskanPemasangan(pelangganId: $p, teknisiId: $t) { id } }',
      {'p': userId, 't': budiId},
    );
    await selesaikanOlehBudi(tk['tugaskanPemasangan']['id'], pemasangan: true);
    final hariIni = (await repo.pengaturan()).hariIni;
    final jt = hariIni.add(const Duration(days: 10));
    await q(
      admin,
      r'mutation($p: Int!, $j: Date) { aktivasiPelanggan(pelangganId: $p, jatuhTempoPertama: $j) { nama } }',
      {'p': userId, 'j': tanggalApi(jt)},
    );

    final me = await auth.me();
    expect(me.pelanggan!.statusJaringan, 'AKTIF');
    expect(me.pelanggan!.sisaHari, 10);
    expect(me.pelanggan!.odp, 'ODP-TES-01');

    await simulasi(jt.subtract(const Duration(days: 7)));
    final t = await repo.tagihanAktif();
    expect(t, isNotNull);
    expect(t!.status, 'BELUM_BAYAR');
    expect(await repo.tagihanSaya(), hasLength(1));
    final url = await repo.upload(_foto());
    final t2 = await repo.unggahBukti(t.id, url);
    expect(t2.status, 'MENUNGGU_VERIFIKASI');
    expect(t2.buktiUrl, url);
  });

  test('tiket, chat real-time, batalkan, ulasan', () async {
    await q(budi, 'mutation { ubahStatusTeknisi(status: ONLINE) { status } }');
    final online = await repo.teknisiOnline();
    expect(online.map((x) => x.userId), contains(budiId));

    final t = await repo.buatTiket('LOS_MERAH', 'Lampu LOS merah', budiId);
    expect(t.status, 'MENUNGGU');
    expect(t.teknisi!.nama, 'Budi Santoso');
    expect((await repo.tiketSaya()).map((x) => x.id), contains(t.id));
    expect((await repo.tiket(t.id)).nomor, t.nomor);

    // Subscription: pesan dari teknisi diterima real-time
    final masuk = Completer<String>();
    final sub = repo.pesanBaru(t.id).listen((m) {
      if (!masuk.isCompleted) masuk.complete(m.isi);
    });
    await Future<void>.delayed(const Duration(milliseconds: 800));
    await q(
      budi,
      r'mutation($t: Int!) { kirimPesan(tiketId: $t, isi: "Halo dari teknisi") { id } }',
      {'t': t.id},
    );
    expect(
      await masuk.future.timeout(const Duration(seconds: 5)),
      'Halo dari teknisi',
    );
    await sub.cancel();

    await repo.kirimPesan(t.id, 'Terima kasih Pak');
    final chat = await repo.pesanTiket(t.id);
    expect(chat.map((m) => m.rolePengirim), ['TEKNISI', 'PELANGGAN']);

    expect((await repo.batalkanTiket(t.id)).status, 'DIBATALKAN');

    final t2 = await repo.buatTiket('LAMBAT', 'Internet lambat', budiId);
    await selesaikanOlehBudi(t2.id);
    final selesai = await repo.tiket(t2.id);
    expect(selesai.status, 'SELESAI');
    expect(selesai.material.first.teks, 'Kabel Dropcore 25 m');
    expect((await repo.beriUlasan(t2.id, 5, 'Mantap')).rating, 5);
  });

  test('pengajuan H-3: ajukan, lihat, batalkan', () async {
    final s = await repo.statusPengajuan();
    expect(s.terkunci, isFalse);
    expect(s.batasPengajuan, isNotNull);
    final paket = await repo.daftarPaket();
    final me = await auth.me();
    final tujuan = paket.firstWhere((x) => x.id != me.pelanggan!.paket.id);
    final pg = await repo.ajukan({
      'jenis': 'GANTI_PAKET',
      'alasan': '',
      'paketTujuanId': tujuan.id,
    });
    expect(pg.status, 'MENUNGGU');
    expect((await repo.statusPengajuan()).pengajuanMenunggu?.id, pg.id);
    expect(await repo.pengajuanSaya(), hasLength(1));
    await repo.batalkanPengajuan(pg.id);
    expect((await repo.statusPengajuan()).pengajuanMenunggu, isNull);

    final pause = await repo.ajukan({
      'jenis': 'PAUSE',
      'alasan': 'Mudik',
      'tanggalMulai': tanggalApi(s.hariIni.add(const Duration(days: 1))),
      'tanggalSelesai': tanggalApi(s.hariIni.add(const Duration(days: 10))),
    });
    expect(pause.tanggalMulai, isNotNull);
    await repo.batalkanPengajuan(pause.id);
  });

  test('notifikasi, profil, password', () async {
    final n = await repo.notifikasiSaya();
    expect(n, isNotEmpty);
    await repo.tandaiDibaca(n.first.id);
    await repo.tandaiDibaca();
    expect(await repo.jumlahBelumDibaca(), 0);

    final u = await auth.updateProfil({
      'nama': 'Tes Kontrak Baru',
      'patokan': 'Samping masjid',
    });
    expect(u.nama, 'Tes Kontrak Baru');
    expect(u.pelanggan!.statusVerifikasiLokasi, 'BELUM_DIVERIFIKASI');

    final tokenBaru = await auth.ubahPassword(
      'rahasia123',
      'rahasia456',
      'rahasia456',
    );
    await expectLater(
      auth.me(),
      throwsA(
        isA<ApiException>().having((e) => e.sesiHabis, 'sesiHabis', true),
      ),
    );
    pelApi.token = tokenBaru;
    expect((await auth.me()).email, email);
    await auth.mintaResetPassword(email);
    // OTP lupa password: bentuk query cocok; kode asal-asalan ditolak server
    await auth.mintaOtpReset(email);
    await expectLater(
      auth.resetPasswordOtp(email, '000000', 'otp12345', 'otp12345'),
      throwsA(
        isA<ApiException>().having((e) => e.message, 'm', contains('OTP')),
      ),
    );
    await expectLater(
      auth.login(email, 'salah'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'pesan',
          contains('salah'),
        ),
      ),
    );
  });
}
