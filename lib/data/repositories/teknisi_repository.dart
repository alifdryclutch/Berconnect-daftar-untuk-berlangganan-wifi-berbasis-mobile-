import 'package:image_picker/image_picker.dart';

import '../../core/api/api_client.dart';
import '../models/admin_models.dart';
import '../models/models.dart';
import 'fragments.dart';

class RingkasanTugas {
  RingkasanTugas(this.tiketAktif, this.selesaiHariIni);

  final int tiketAktif;
  final int selesaiHariIni;
}

/// Semua akses API untuk peran Teknisi (PRD 6.2, US-11, US-12).
/// Chat memakai fungsi di PelangganRepository (operasinya sama untuk kedua peran).
class TeknisiRepository {
  TeknisiRepository(this._api);

  final ApiClient _api;

  Future<RingkasanTugas> ringkasan() async {
    final d = await _api.query(
      '{ ringkasanTugas { tiketAktif selesaiHariIni } }',
    );
    final r = d['ringkasanTugas'];
    return RingkasanTugas(r['tiketAktif'], r['selesaiHariIni']);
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

  Future<String> ubahStatus(bool online) async {
    final d = await _api.query(
      'mutation(\$s: StatusTeknisi!) { ubahStatusTeknisi(status: \$s) { status } }',
      {'s': online ? 'ONLINE' : 'OFFLINE'},
    );
    return d['ubahStatusTeknisi']['status'];
  }

  Future<Tiket> terima(int id) async {
    final d = await _api.query(
      'mutation(\$i: Int!) { terimaTiket(id: \$i) { $tiketF } }',
      {'i': id},
    );
    return Tiket.fromJson(d['terimaTiket']);
  }

  Future<void> tolak(int id, String alasan) => _api.query(
    'mutation(\$i: Int!, \$a: String!) { tolakTiket(id: \$i, alasan: \$a) }',
    {'i': id, 'a': alasan},
  );

  Future<Tiket> selesaikan(int id, Map<String, dynamic> laporan) async {
    final d = await _api.query(
      '''
      mutation(\$i: Int!, \$l: LaporanPengerjaanInput!) { selesaikanTiket(id: \$i, input: \$l) { $tiketF } }
    ''',
      {'i': id, 'l': laporan},
    );
    return Tiket.fromJson(d['selesaikanTiket']);
  }

  /// Koreksi laporan tiket yang sudah selesai (maks. 24 jam setelah selesai).
  Future<Tiket> ubahLaporan(int id, Map<String, dynamic> laporan) async {
    final d = await _api.query(
      '''
      mutation(\$i: Int!, \$l: LaporanPengerjaanInput!) { ubahLaporan(id: \$i, input: \$l) { $tiketF } }
    ''',
      {'i': id, 'l': laporan},
    );
    return Tiket.fromJson(d['ubahLaporan']);
  }

  Future<String> upload(XFile file) => _api.upload(file);

  // ---------- pencarian pelanggan & ODP (FR-08) ----------
  Future<List<PelangganDetail>> cariPelanggan({
    String? kata,
    String? statusJaringan,
    String? odp,
  }) async {
    final d = await _api.query(
      '''
      query(\$k: String, \$s: StatusJaringan, \$o: String) {
        cariPelanggan(kata: \$k, statusJaringan: \$s, odp: \$o, limit: 50) {
          email nama noWa data { $pelangganDataF }
        }
      }
    ''',
      {'k': kata, 's': statusJaringan, 'o': odp},
    );
    return (d['cariPelanggan'] as List)
        .map((e) => PelangganDetail.fromJson(e))
        .toList();
  }

  Future<PelangganDetail> pelangganDetail(int id) async {
    final d = await _api.query(
      '''
      query(\$i: Int!) {
        pelangganDetail(pelangganId: \$i) {
          email nama noWa data { $pelangganDataF } riwayatPerbaikan { $tiketF }
        }
      }
    ''',
      {'i': id},
    );
    return PelangganDetail.fromJson(d['pelangganDetail']);
  }

  Future<List<String>> daftarOdp() async {
    final d = await _api.query('{ daftarOdp }');
    return (d['daftarOdp'] as List).cast<String>();
  }

  Future<void> verifikasiLokasi(int pelangganId) => _api.query(
    'mutation(\$i: Int!) { verifikasiLokasi(pelangganId: \$i) { nama } }',
    {'i': pelangganId},
  );
}
