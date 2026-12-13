import 'package:image_picker/image_picker.dart';

import '../../core/api/api_client.dart';
import '../../core/format.dart';
import '../models/admin_models.dart';
import '../models/models.dart';
import 'fragments.dart';

/// Semua akses API untuk peran Admin.
class AdminRepository {
  AdminRepository(this._api);

  final ApiClient _api;

  List<T> _daftar<T>(
    Map<String, dynamic> d,
    String kunci,
    T Function(Map<String, dynamic>) f,
  ) => (d[kunci] as List).map((e) => f(e as Map<String, dynamic>)).toList();

  // ---------- overview & pencarian ----------
  Future<RingkasanAdmin> ringkasan() async {
    final d = await _api.query('''
      { ringkasanAdmin { totalPelanggan aktif lunas isolir pause menungguPemasangan
          pendingVerifikasi belumBayar pengajuanMenunggu tiketTerbuka } }
    ''');
    return RingkasanAdmin.fromJson(d['ringkasanAdmin']);
  }

  Future<List<PelangganDetail>> cariPelanggan({
    String? kata,
    String? statusJaringan,
  }) async {
    final d = await _api.query(
      '''
      query(\$k: String, \$s: StatusJaringan) {
        cariPelanggan(kata: \$k, statusJaringan: \$s, limit: 50) {
          email nama noWa data { $pelangganDataF } tagihanBerjalan { $tagihanF }
        }
      }
    ''',
      {'k': kata, 's': statusJaringan},
    );
    return _daftar(d, 'cariPelanggan', PelangganDetail.fromJson);
  }

  Future<PelangganDetail> pelangganDetail(int id) async {
    final d = await _api.query(
      '''
      query(\$i: Int!) {
        pelangganDetail(pelangganId: \$i) {
          email nama noWa data { $pelangganDataF }
          tagihanBerjalan { $tagihanAdminF }
          riwayatTagihan { $tagihanF }
          riwayatPerbaikan { $tiketF }
        }
      }
    ''',
      {'i': id},
    );
    return PelangganDetail.fromJson(d['pelangganDetail']);
  }

  Future<List<LogAktivitas>> logPelanggan(int id) async {
    final d = await _api.query(
      'query(\$i: Int!) { logPelanggan(pelangganId: \$i) { aksi keterangan oleh createdAt } }',
      {'i': id},
    );
    return _daftar(d, 'logPelanggan', LogAktivitas.fromJson);
  }

  // ---------- e-billing ----------
  Future<List<Tagihan>> daftarTagihan({
    String? status,
    String? cari,
    bool hanyaJatuhTempo = false,
  }) async {
    final d = await _api.query(
      '''
      query(\$s: StatusTagihan, \$c: String, \$j: Boolean!) {
        daftarTagihan(status: \$s, cari: \$c, hanyaJatuhTempo: \$j, limit: 100) { $tagihanAdminF }
      }
    ''',
      {'s': status, 'c': cari, 'j': hanyaJatuhTempo},
    );
    return _daftar(d, 'daftarTagihan', Tagihan.fromJson);
  }

  Future<Tagihan> setujuiPembayaran(int id) async {
    final d = await _api.query(
      '''
      mutation(\$i: Int!) { setujuiPembayaran(tagihanId: \$i) { $tagihanAdminF } }
    ''',
      {'i': id},
    );
    return Tagihan.fromJson(d['setujuiPembayaran']);
  }

  Future<Tagihan> tolakPembayaran(int id, String alasan) async {
    final d = await _api.query(
      '''
      mutation(\$i: Int!, \$a: String!) { tolakPembayaran(tagihanId: \$i, alasan: \$a) { $tagihanAdminF } }
    ''',
      {'i': id, 'a': alasan},
    );
    return Tagihan.fromJson(d['tolakPembayaran']);
  }

  // ---------- pengajuan H-3 ----------
  Future<List<Pengajuan>> daftarPengajuan({
    String? status,
    String? jenis,
  }) async {
    final d = await _api.query(
      '''
      query(\$s: StatusPengajuan, \$j: JenisPengajuan) {
        daftarPengajuan(status: \$s, jenis: \$j) { $pengajuanAdminF }
      }
    ''',
      {'s': status, 'j': jenis},
    );
    return _daftar(d, 'daftarPengajuan', Pengajuan.fromJson);
  }

  Future<void> setujuiPengajuan(int id) => _api.query(
    'mutation(\$i: Int!) { setujuiPengajuan(id: \$i) { id } }',
    {'i': id},
  );

  Future<void> tolakPengajuan(int id, String alasan) => _api.query(
    'mutation(\$i: Int!, \$a: String!) { tolakPengajuan(id: \$i, alasan: \$a) { id } }',
    {'i': id, 'a': alasan},
  );

  // ---------- aktivasi pelanggan baru ----------
  Future<List<TiketPemasangan>> tiketPemasangan() async {
    final d = await _api.query(
      '{ semuaTiket(jenis: PEMASANGAN) { $tiketAdminF } }',
    );
    return (d['semuaTiket'] as List).map((e) {
      final t = Tiket.fromJson(e as Map<String, dynamic>);
      return TiketPemasangan(t.pelangganId!, t);
    }).toList();
  }

  Future<List<TeknisiAdmin>> daftarTeknisi() async {
    final d = await _api.query('''
      { daftarTeknisi { teknisi { $teknisiF } email aktif tiketTerbuka } }
    ''');
    return _daftar(d, 'daftarTeknisi', TeknisiAdmin.fromJson);
  }

  Future<void> tugaskanPemasangan(int pelangganId, int teknisiId) => _api.query(
    'mutation(\$p: Int!, \$t: Int!) { tugaskanPemasangan(pelangganId: \$p, teknisiId: \$t) { id } }',
    {'p': pelangganId, 't': teknisiId},
  );

  Future<void> alihkanTiket(int tiketId, int teknisiId) => _api.query(
    'mutation(\$i: Int!, \$t: Int!) { alihkanTiket(id: \$i, teknisiId: \$t) { id } }',
    {'i': tiketId, 't': teknisiId},
  );

  Future<void> aktivasi(int pelangganId, DateTime jatuhTempo) => _api.query(
    'mutation(\$p: Int!, \$j: Date) { aktivasiPelanggan(pelangganId: \$p, jatuhTempoPertama: \$j) { nama } }',
    {'p': pelangganId, 'j': tanggalApi(jatuhTempo)},
  );

  // ---------- kelola pelanggan ----------
  Future<void> updatePelanggan(int id, Map<String, dynamic> input) =>
      _api.query(
        'mutation(\$i: Int!, \$d: AdminUpdatePelangganInput!) { adminUpdatePelanggan(pelangganId: \$i, input: \$d) { nama } }',
        {'i': id, 'd': input},
      );

  Future<void> ubahStatusJaringan(int id, String status, String alasan) =>
      _api.query(
        'mutation(\$i: Int!, \$s: StatusJaringan!, \$a: String!) { ubahStatusJaringan(pelangganId: \$i, status: \$s, alasan: \$a) { nama } }',
        {'i': id, 's': status, 'a': alasan},
      );

  Future<void> verifikasiLokasi(int id) => _api.query(
    'mutation(\$i: Int!) { verifikasiLokasi(pelangganId: \$i) { nama } }',
    {'i': id},
  );

  Future<List<Paket>> semuaPaket() async {
    final d = await _api.query('{ semuaPaket { $paketF aktif } }');
    return _daftar(d, 'semuaPaket', Paket.fromJson);
  }

  Future<void> simpanPaket(Map<String, dynamic> input, {int? id}) => _api.query(
    'mutation(\$d: PaketInput!, \$i: Int) { simpanPaket(input: \$d, id: \$i) { id } }',
    {'d': input, 'i': id},
  );

  // ---------- teknisi & penugasan (mockup 32) ----------
  Future<void> tambahTeknisi(Map<String, dynamic> input) => _api.query(
    'mutation(\$d: AkunBaruInput!) { tambahTeknisi(input: \$d) { id } }',
    {'d': input},
  );

  Future<void> ubahTeknisi(
    int userId, {
    String? nama,
    String? noWa,
    String? sektor,
  }) => _api.query(
    'mutation(\$u: Int!, \$n: String, \$w: String, \$s: String) '
    '{ ubahTeknisi(userId: \$u, nama: \$n, noWa: \$w, sektor: \$s) { userId } }',
    {'u': userId, 'n': nama, 'w': noWa, 's': sektor},
  );

  Future<void> ubahStatusAkun(int userId, bool aktif) => _api.query(
    'mutation(\$u: Int!, \$a: Boolean!) { ubahStatusAkun(userId: \$u, aktif: \$a) { id } }',
    {'u': userId, 'a': aktif},
  );

  /// Tiket yang masih berjalan (MENUNGGU/DIPROSES), termasuk yang ditolak teknisi.
  Future<List<Tiket>> tiketBerjalan() async {
    final r = await Future.wait([
      _api.query('{ semuaTiket(status: MENUNGGU) { $tiketF } }'),
      _api.query('{ semuaTiket(status: DIPROSES) { $tiketF } }'),
    ]);
    return [for (final d in r) ..._daftar(d, 'semuaTiket', Tiket.fromJson)]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<List<Tiket>> semuaTiket() async {
    final d = await _api.query('{ semuaTiket { $tiketF } }');
    return _daftar(d, 'semuaTiket', Tiket.fromJson);
  }

  Future<Tiket> tiket(int id) async {
    final d = await _api.query(
      'query(\$i: Int!) { tiket(id: \$i) { $tiketF } }',
      {'i': id},
    );
    return Tiket.fromJson(d['tiket']);
  }

  Future<void> batalkanTiket(int id) => _api.query(
    'mutation(\$i: Int!) { batalkanTiket(id: \$i) { id } }',
    {'i': id},
  );

  // ---------- akun admin ----------
  Future<List<AkunAdmin>> daftarAdmin() async {
    final d = await _api.query('{ daftarAdmin { id email nama noWa aktif } }');
    return _daftar(d, 'daftarAdmin', AkunAdmin.fromJson);
  }

  Future<void> tambahAdmin(Map<String, dynamic> input) => _api.query(
    'mutation(\$d: AkunBaruInput!) { tambahAdmin(input: \$d) { id } }',
    {'d': input},
  );

  // ---------- broadcast & banner (mockup 31) ----------
  Future<List<BannerAdmin>> semuaBanner() async {
    final d = await _api.query(
      '{ daftarBanner(semua: true) { id judul deskripsi gambarUrl aktif urutan } }',
    );
    return _daftar(d, 'daftarBanner', BannerAdmin.fromJson);
  }

  Future<void> simpanBanner(Map<String, dynamic> input, {int? id}) =>
      _api.query(
        'mutation(\$d: BannerInput!, \$i: Int) { simpanBanner(input: \$d, id: \$i) { id } }',
        {'d': input, 'i': id},
      );

  Future<void> hapusBanner(int id) =>
      _api.query('mutation(\$i: Int!) { hapusBanner(id: \$i) }', {'i': id});

  Future<BroadcastItem> kirimBroadcast(Map<String, dynamic> input) async {
    final d = await _api.query(
      '''
      mutation(\$d: BroadcastInput!) { kirimBroadcast(input: \$d) {
        id judul isi kategori targetOdp jadwalMulai jadwalSelesai jumlahPenerima createdAt } }
    ''',
      {'d': input},
    );
    return BroadcastItem.fromJson(d['kirimBroadcast']);
  }

  Future<List<BroadcastItem>> riwayatBroadcast() async {
    final d = await _api.query('''
      { riwayatBroadcast { id judul isi kategori targetOdp jadwalMulai jadwalSelesai
          jumlahPenerima createdAt } }
    ''');
    return _daftar(d, 'riwayatBroadcast', BroadcastItem.fromJson);
  }

  Future<List<String>> daftarOdp() async {
    final d = await _api.query('{ daftarOdp }');
    return (d['daftarOdp'] as List).cast<String>();
  }

  Future<String> upload(XFile file) => _api.upload(file);

  // ---------- laporan keuangan ----------
  Future<LaporanKeuangan> laporanKeuangan(int tahun) async {
    final d = await _api.query(
      '''
      query(\$t: Int) { laporanKeuangan(tahun: \$t) { tahun totalDitagih totalLunas totalTunggakan
        bulanan { bulan jumlahTagihan totalDitagih totalLunas totalMenungguVerifikasi totalTunggakan } } }
    ''',
      {'t': tahun},
    );
    return LaporanKeuangan.fromJson(d['laporanKeuangan']);
  }

  // ---------- pengaturan aplikasi & mode demo ----------
  Future<void> ubahPengaturan(Map<String, dynamic> input) => _api.query(
    'mutation(\$d: PengaturanInput!) { ubahPengaturan(input: \$d) { namaUsaha } }',
    {'d': input},
  );

  /// Mode demo: majukan "hari ini". null = kembali ke tanggal asli. Mengembalikan ringkasan job.
  Future<Map<String, dynamic>> aturTanggalSimulasi(DateTime? tanggal) async {
    final d = await _api.query(
      'mutation(\$t: Date) { aturTanggalSimulasi(tanggal: \$t) '
      '{ tanggal tagihanTerbit isolir pauseMulai pauseSelesai berhenti } }',
      {'t': tanggal == null ? null : tanggalApi(tanggal)},
    );
    return d['aturTanggalSimulasi'];
  }
}
