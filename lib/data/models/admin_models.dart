import '../../core/format.dart';
import 'models.dart';

List<T> _list<T>(dynamic j, T Function(Map<String, dynamic>) f) =>
    (j as List? ?? []).map((e) => f(e as Map<String, dynamic>)).toList();

/// Metrik monitoring dashboard admin (PRD 6.3.1, mockup 27).
class RingkasanAdmin {
  RingkasanAdmin.fromJson(Map<String, dynamic> j)
    : totalPelanggan = j['totalPelanggan'],
      aktif = j['aktif'],
      lunas = j['lunas'],
      isolir = j['isolir'],
      pause = j['pause'],
      menungguPemasangan = j['menungguPemasangan'],
      pendingVerifikasi = j['pendingVerifikasi'],
      belumBayar = j['belumBayar'],
      pengajuanMenunggu = j['pengajuanMenunggu'],
      tiketTerbuka = j['tiketTerbuka'];

  final int totalPelanggan;
  final int aktif;
  final int lunas;
  final int isolir;
  final int pause;
  final int menungguPemasangan;
  final int pendingVerifikasi;
  final int belumBayar;
  final int pengajuanMenunggu;
  final int tiketTerbuka;
}

/// Hasil pencarian / detail pelanggan untuk admin.
class PelangganDetail {
  PelangganDetail.fromJson(Map<String, dynamic> j)
    : email = j['email'],
      nama = j['nama'],
      noWa = j['noWa'],
      data = Pelanggan.fromJson(j['data']),
      tagihanBerjalan = j['tagihanBerjalan'] == null
          ? null
          : Tagihan.fromJson(j['tagihanBerjalan']),
      riwayatTagihan = _list(j['riwayatTagihan'], Tagihan.fromJson),
      riwayatPerbaikan = _list(j['riwayatPerbaikan'], Tiket.fromJson);

  final String email;
  final String nama;
  final String? noWa;
  final Pelanggan data;
  final Tagihan? tagihanBerjalan;
  final List<Tagihan> riwayatTagihan;
  final List<Tiket> riwayatPerbaikan;

  int get userId => data.userId!;
}

class TeknisiAdmin {
  TeknisiAdmin.fromJson(Map<String, dynamic> j)
    : teknisi = Teknisi.fromJson(j['teknisi']),
      email = j['email'],
      aktif = j['aktif'],
      tiketTerbuka = j['tiketTerbuka'];

  final Teknisi teknisi;
  final String email;
  final bool aktif;
  final int tiketTerbuka;
}

class LogAktivitas {
  LogAktivitas.fromJson(Map<String, dynamic> j)
    : aksi = j['aksi'],
      keterangan = j['keterangan'],
      oleh = j['oleh'],
      waktu = parseTanggal(j['createdAt'])!;

  final String aksi;
  final String keterangan;
  final String? oleh;
  final DateTime waktu;
}

/// Tiket pemasangan beserta id pelanggannya (untuk daftar Pendaftar Baru).
class TiketPemasangan {
  TiketPemasangan(this.pelangganId, this.tiket);

  final int pelangganId;
  final Tiket tiket;
}

class LaporanBulanan {
  LaporanBulanan.fromJson(Map<String, dynamic> j)
    : bulan = j['bulan'],
      jumlahTagihan = j['jumlahTagihan'],
      ditagih = j['totalDitagih'],
      lunas = j['totalLunas'],
      menunggu = j['totalMenungguVerifikasi'],
      tunggakan = j['totalTunggakan'];

  final int bulan;
  final int jumlahTagihan;
  final int ditagih;
  final int lunas;
  final int menunggu;
  final int tunggakan;

  /// Belum lunas tapi belum jatuh tempo.
  int get belumJatuhTempo =>
      (ditagih - lunas - menunggu - tunggakan).clamp(0, ditagih);
}

class LaporanKeuangan {
  LaporanKeuangan.fromJson(Map<String, dynamic> j)
    : tahun = j['tahun'],
      bulanan = _list(j['bulanan'], LaporanBulanan.fromJson),
      ditagih = j['totalDitagih'],
      lunas = j['totalLunas'],
      tunggakan = j['totalTunggakan'];

  final int tahun;
  final List<LaporanBulanan> bulanan;
  final int ditagih;
  final int lunas;
  final int tunggakan;
}

class BroadcastItem {
  BroadcastItem.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      judul = j['judul'],
      isi = j['isi'],
      kategori = j['kategori'],
      targetOdp = j['targetOdp'],
      jadwalMulai = parseTanggal(j['jadwalMulai']),
      jadwalSelesai = parseTanggal(j['jadwalSelesai']),
      jumlahPenerima = j['jumlahPenerima'],
      dibuat = parseTanggal(j['createdAt'])!;

  final int id;
  final String judul;
  final String isi;
  final String kategori;
  final String? targetOdp;
  final DateTime? jadwalMulai;
  final DateTime? jadwalSelesai;
  final int jumlahPenerima;
  final DateTime dibuat;
}

class BannerAdmin {
  BannerAdmin.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      judul = j['judul'],
      deskripsi = j['deskripsi'],
      gambarUrl = j['gambarUrl'],
      aktif = j['aktif'],
      urutan = j['urutan'];

  final int id;
  final String judul;
  final String deskripsi;
  final String? gambarUrl;
  final bool aktif;
  final int urutan;
}

class AkunAdmin {
  AkunAdmin.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      email = j['email'],
      nama = j['nama'],
      noWa = j['noWa'],
      aktif = j['aktif'];

  final int id;
  final String email;
  final String nama;
  final String? noWa;
  final bool aktif;
}
