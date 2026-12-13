import 'package:image_picker/image_picker.dart';

import '../../core/api/api_client.dart';
import '../../core/api/subscription.dart';
import '../models/models.dart';
import 'fragments.dart';

/// Semua akses API untuk peran Pelanggan.
class PelangganRepository {
  PelangganRepository(this._api);

  final ApiClient _api;

  // ---------- umum ----------
  Future<List<Paket>> daftarPaket() async {
    final d = await _api.query('{ daftarPaket { $paketF } }');
    return (d['daftarPaket'] as List).map((e) => Paket.fromJson(e)).toList();
  }

  Future<Pengaturan> pengaturan() async {
    final d = await _api.query(
      '{ pengaturan { namaUsaha waAdmin teksSyarat hariIni modeDemo tanggalSimulasi '
      'rekening { bank nomor atasNama } } }',
    );
    return Pengaturan.fromJson(d['pengaturan']);
  }

  Future<List<BannerPromo>> daftarBanner() async {
    final d = await _api.query(
      '{ daftarBanner { id judul deskripsi gambarUrl } }',
    );
    return (d['daftarBanner'] as List)
        .map((e) => BannerPromo.fromJson(e))
        .toList();
  }

  Future<String> upload(XFile file) => _api.upload(file);

  // ---------- tagihan ----------
  Future<Tagihan?> tagihanAktif() async {
    final d = await _api.query('{ tagihanAktif { $tagihanF } }');
    return d['tagihanAktif'] == null
        ? null
        : Tagihan.fromJson(d['tagihanAktif']);
  }

  Future<List<Tagihan>> tagihanSaya() async {
    final d = await _api.query('{ tagihanSaya { $tagihanF } }');
    return (d['tagihanSaya'] as List).map((e) => Tagihan.fromJson(e)).toList();
  }

  Future<Tagihan> unggahBukti(int tagihanId, String buktiUrl) async {
    final d = await _api.query(
      '''
      mutation(\$t: Int!, \$u: String!) { unggahBuktiBayar(tagihanId: \$t, buktiUrl: \$u) { $tagihanF } }
    ''',
      {'t': tagihanId, 'u': buktiUrl},
    );
    return Tagihan.fromJson(d['unggahBuktiBayar']);
  }

  // ---------- tiket ----------
  Future<List<Teknisi>> teknisiOnline() async {
    final d = await _api.query('{ teknisiOnline { $teknisiF } }');
    return (d['teknisiOnline'] as List)
        .map((e) => Teknisi.fromJson(e))
        .toList();
  }

  Future<Tiket> buatTiket(
    String jenisKendala,
    String deskripsi,
    int teknisiId,
  ) async {
    final d = await _api.query(
      '''
      mutation(\$i: BuatTiketInput!) { buatTiket(input: \$i) { $tiketF } }
    ''',
      {
        'i': {
          'jenisKendala': jenisKendala,
          'deskripsi': deskripsi,
          'teknisiId': teknisiId,
        },
      },
    );
    return Tiket.fromJson(d['buatTiket']);
  }

  Future<List<Tiket>> tiketSaya() async {
    final d = await _api.query('{ tiketSaya { $tiketF } }');
    return (d['tiketSaya'] as List).map((e) => Tiket.fromJson(e)).toList();
  }

  Future<Tiket> tiket(int id) async {
    final d = await _api.query(
      'query(\$i: Int!) { tiket(id: \$i) { $tiketF } }',
      {'i': id},
    );
    return Tiket.fromJson(d['tiket']);
  }

  Future<Tiket> batalkanTiket(int id) async {
    final d = await _api.query(
      'mutation(\$i: Int!) { batalkanTiket(id: \$i) { $tiketF } }',
      {'i': id},
    );
    return Tiket.fromJson(d['batalkanTiket']);
  }

  Future<Tiket> beriUlasan(int id, int rating, String ulasan) async {
    final d = await _api.query(
      '''
      mutation(\$i: Int!, \$r: Int!, \$u: String!) { beriUlasan(id: \$i, rating: \$r, ulasan: \$u) { $tiketF } }
    ''',
      {'i': id, 'r': rating, 'u': ulasan},
    );
    return Tiket.fromJson(d['beriUlasan']);
  }

  // ---------- chat ----------
  Future<List<PesanChat>> pesanTiket(int tiketId) async {
    final d = await _api.query(
      'query(\$t: Int!) { pesanTiket(tiketId: \$t) { $pesanF } }',
      {'t': tiketId},
    );
    return (d['pesanTiket'] as List).map((e) => PesanChat.fromJson(e)).toList();
  }

  Future<PesanChat> kirimPesan(int tiketId, String isi) async {
    final d = await _api.query(
      '''
      mutation(\$t: Int!, \$i: String!) { kirimPesan(tiketId: \$t, isi: \$i) { $pesanF } }
    ''',
      {'t': tiketId, 'i': isi},
    );
    return PesanChat.fromJson(d['kirimPesan']);
  }

  Stream<PesanChat> pesanBaru(int tiketId) => subscribeGraphql(
    'subscription(\$t: Int!) { pesanBaru(tiketId: \$t) { $pesanF } }',
    {'t': tiketId},
    _api.token,
  ).map((d) => PesanChat.fromJson(d['pesanBaru']));

  // ---------- pengajuan H-3 ----------
  Future<StatusH3> statusPengajuan() async {
    final d = await _api.query('''
      { statusPengajuan { hariIni jatuhTempo batasPengajuan terkunci alasanTerkunci
          pengajuanMenunggu { $pengajuanF } } }
    ''');
    return StatusH3.fromJson(d['statusPengajuan']);
  }

  Future<List<Pengajuan>> pengajuanSaya() async {
    final d = await _api.query('{ pengajuanSaya { $pengajuanF } }');
    return (d['pengajuanSaya'] as List)
        .map((e) => Pengajuan.fromJson(e))
        .toList();
  }

  Future<Pengajuan> ajukan(Map<String, dynamic> input) async {
    final d = await _api.query(
      '''
      mutation(\$i: AjukanInput!) { ajukanPerubahan(input: \$i) { $pengajuanF } }
    ''',
      {'i': input},
    );
    return Pengajuan.fromJson(d['ajukanPerubahan']);
  }

  Future<void> batalkanPengajuan(int id) => _api.query(
    'mutation(\$i: Int!) { batalkanPengajuan(id: \$i) }',
    {'i': id},
  );

  // ---------- notifikasi ----------
  Future<List<Notifikasi>> notifikasiSaya() async {
    final d = await _api.query('''
      { notifikasiSaya { id kategori judul isi dibaca tiketId tagihanId pengajuanId createdAt
          broadcast { jadwalMulai jadwalSelesai targetOdp } } }
    ''');
    return (d['notifikasiSaya'] as List)
        .map((e) => Notifikasi.fromJson(e))
        .toList();
  }

  Future<int> jumlahBelumDibaca() async {
    final d = await _api.query('{ jumlahNotifikasiBelumDibaca }');
    return d['jumlahNotifikasiBelumDibaca'];
  }

  Future<void> tandaiDibaca([int? id]) =>
      _api.query('mutation(\$i: Int) { tandaiDibaca(id: \$i) }', {'i': id});
}
