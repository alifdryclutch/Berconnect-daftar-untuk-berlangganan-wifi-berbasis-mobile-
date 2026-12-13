import '../../core/format.dart';
import 'titik_gps.dart';

T? _opt<T>(dynamic j, T Function(Map<String, dynamic>) f) =>
    j == null ? null : f(j as Map<String, dynamic>);

List<T> _list<T>(dynamic j, T Function(Map<String, dynamic>) f) =>
    (j as List? ?? []).map((e) => f(e as Map<String, dynamic>)).toList();

double _num(dynamic v) => (v as num?)?.toDouble() ?? 0;

class Paket {
  Paket({
    required this.id,
    required this.nama,
    required this.kecepatanMbps,
    required this.harga,
    this.aktif = true,
  });

  factory Paket.fromJson(Map<String, dynamic> j) => Paket(
    id: j['id'],
    nama: j['nama'],
    kecepatanMbps: j['kecepatanMbps'],
    harga: j['harga'],
    aktif: j['aktif'] ?? true,
  );

  final int id;
  final String nama;
  final int kecepatanMbps;
  final int harga;
  final bool aktif;
}

class Pelanggan {
  Pelanggan.fromJson(Map<String, dynamic> j)
    : userId = j['userId'],
      kode = j['kode'],
      alamatJalan = j['alamatJalan'],
      rt = j['rt'],
      rw = j['rw'],
      kelurahan = j['kelurahan'],
      patokan = j['patokan'],
      latitude = (j['latitude'] as num?)?.toDouble(),
      longitude = (j['longitude'] as num?)?.toDouble(),
      odp = j['odp'],
      port = j['port'],
      router = j['router'],
      serialNumber = j['serialNumber'],
      statusVerifikasiLokasi = j['statusVerifikasiLokasi'],
      statusJaringan = j['statusJaringan'],
      jatuhTempo = parseTanggal(j['jatuhTempo']),
      berhentiPada = parseTanggal(j['berhentiPada']),
      sisaHari = j['sisaHari'],
      paket = Paket.fromJson(j['paket']),
      paketBerikutnya = _opt(j['paketBerikutnya'], Paket.fromJson);

  final int? userId;
  final String kode;
  final String alamatJalan;
  final String rt;
  final String rw;
  final String kelurahan;
  final String patokan;
  final double? latitude;
  final double? longitude;
  TitikGps? get titik => TitikGps.dari(latitude, longitude);
  final String? odp;
  final int? port;
  final String? router;
  final String? serialNumber;
  final String statusVerifikasiLokasi;
  final String statusJaringan;
  final DateTime? jatuhTempo;
  final DateTime? berhentiPada;
  final int? sisaHari;
  final Paket paket;
  final Paket? paketBerikutnya;

  String get alamatLengkap => '$alamatJalan, RT $rt/RW $rw, $kelurahan';
}

class Teknisi {
  Teknisi.fromJson(Map<String, dynamic> j)
    : userId = j['userId'],
      nama = j['nama'],
      noWa = j['noWa'],
      sektor = j['sektor'],
      status = j['status'],
      rating = _num(j['rating']);

  final int userId;
  final String nama;
  final String? noWa;
  final String sektor;
  final String status;
  final double rating;
}

class UserModel {
  UserModel.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      email = j['email'],
      nama = j['nama'],
      noWa = j['noWa'],
      role = j['role'],
      pelanggan = _opt(j['pelanggan'], Pelanggan.fromJson),
      teknisi = _opt(j['teknisi'], Teknisi.fromJson);

  final int id;
  final String email;
  final String nama;
  final String? noWa;
  final String role;
  final Pelanggan? pelanggan;
  final Teknisi? teknisi;
}

class Tagihan {
  Tagihan.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      nomor = j['nomor'],
      periode = DateTime.parse(j['periode']),
      jumlah = j['jumlah'],
      jatuhTempo = DateTime.parse(j['jatuhTempo']),
      sisaHari = j['sisaHari'],
      status = j['status'],
      buktiUrl = j['buktiUrl'],
      alasanTolak = j['alasanTolak'],
      diunggahAt = parseTanggal(j['diunggahAt']),
      diverifikasiAt = parseTanggal(j['diverifikasiAt']),
      paket = Paket.fromJson(j['paket']),
      pelanggan = _opt(j['pelanggan'], PelangganRingkas.fromJson);

  final int id;
  final String nomor;
  final DateTime periode;
  final int jumlah;
  final DateTime jatuhTempo;
  final int sisaHari;
  final String status;
  final String? buktiUrl;
  final String? alasanTolak;
  final DateTime? diunggahAt;
  final DateTime? diverifikasiAt;
  final Paket paket;
  final PelangganRingkas? pelanggan;

  bool get bisaDibayar => status == 'BELUM_BAYAR' || status == 'DITOLAK';
}

class Rekening {
  Rekening.fromJson(Map<String, dynamic> j)
    : bank = j['bank'],
      nomor = j['nomor'],
      atasNama = j['atasNama'];

  final String bank;
  final String nomor;
  final String atasNama;
}

class Pengaturan {
  Pengaturan.fromJson(Map<String, dynamic> j)
    : namaUsaha = j['namaUsaha'],
      rekening = Rekening.fromJson(j['rekening']),
      waAdmin = j['waAdmin'],
      teksSyarat = j['teksSyarat'],
      hariIni = DateTime.parse(j['hariIni']),
      modeDemo = j['modeDemo'] ?? false,
      tanggalSimulasi = parseTanggal(j['tanggalSimulasi']);

  final String namaUsaha;
  final Rekening rekening;
  final String waAdmin;
  final String teksSyarat;
  final DateTime hariIni;
  final bool modeDemo;
  final DateTime? tanggalSimulasi;
}

class MaterialTerpakai {
  MaterialTerpakai.fromJson(Map<String, dynamic> j)
    : nama = j['nama'],
      jumlah = _num(j['jumlah']),
      satuan = j['satuan'];

  final String nama;
  final double jumlah;
  final String satuan;

  String get teks =>
      '$nama ${jumlah == jumlah.roundToDouble() ? jumlah.toInt() : jumlah} $satuan';
}

class Tiket {
  Tiket.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      nomor = j['nomor'],
      jenis = j['jenis'],
      jenisKendala = j['jenisKendala'],
      deskripsi = j['deskripsi'],
      status = j['status'],
      pelangganId = (j['pelanggan'] as Map)['userId'],
      namaPelanggan = (j['pelanggan'] as Map)['nama'],
      kodePelanggan = (j['pelanggan'] as Map)['kode'],
      noWaPelanggan = (j['pelanggan'] as Map)['noWa'],
      odpPelanggan = (j['pelanggan'] as Map)['odp'],
      portPelanggan = (j['pelanggan'] as Map)['port'],
      alamat = (j['pelanggan'] as Map)['alamat'],
      patokan = (j['pelanggan'] as Map)['patokan'],
      latitude = ((j['pelanggan'] as Map)['latitude'] as num?)?.toDouble(),
      longitude = ((j['pelanggan'] as Map)['longitude'] as num?)?.toDouble(),
      teknisi = _opt(j['teknisi'], Teknisi.fromJson),
      jenisTindakan = j['jenisTindakan'],
      catatanPerbaikan = j['catatanPerbaikan'],
      fotoRedamanUrl = j['fotoRedamanUrl'],
      fotoPerangkatUrl = j['fotoPerangkatUrl'],
      material = _list(j['material'], MaterialTerpakai.fromJson),
      rating = j['rating'],
      ulasan = j['ulasan'],
      createdAt = DateTime.parse(j['createdAt']),
      diterimaAt = parseTanggal(j['diterimaAt']),
      selesaiAt = parseTanggal(j['selesaiAt']),
      bisaDiubahSampai = parseTanggal(j['bisaDiubahSampai']);

  final int id;
  final String nomor;
  final String jenis;
  final String? jenisKendala;
  final String deskripsi;
  final String status;
  final int? pelangganId;
  final String? namaPelanggan;
  final String? kodePelanggan;
  final String? noWaPelanggan;
  final String? odpPelanggan;
  final int? portPelanggan;
  final String alamat;
  final String patokan;
  final double? latitude;
  final double? longitude;
  TitikGps? get titik => TitikGps.dari(latitude, longitude);
  final Teknisi? teknisi;
  final String? jenisTindakan;
  final String? catatanPerbaikan;
  final String? fotoRedamanUrl;
  final String? fotoPerangkatUrl;
  final List<MaterialTerpakai> material;
  final int? rating;
  final String? ulasan;
  final DateTime createdAt;
  final DateTime? diterimaAt;
  final DateTime? selesaiAt;

  /// Batas teknisi boleh mengedit laporan (dari server).
  final DateTime? bisaDiubahSampai;

  bool get terbuka => status == 'MENUNGGU' || status == 'DIPROSES';
  bool get pemasangan => jenis == 'PEMASANGAN';

  /// Lama pengerjaan sejak tiket diterima teknisi.
  Duration? get durasi => diterimaAt == null
      ? null
      : (selesaiAt ?? DateTime.now()).difference(diterimaAt!);
}

class PesanChat {
  PesanChat.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      pengirimId = j['pengirimId'],
      namaPengirim = j['namaPengirim'],
      rolePengirim = j['rolePengirim'],
      isi = j['isi'],
      createdAt = DateTime.parse(j['createdAt']);

  final int id;
  final int pengirimId;
  final String namaPengirim;
  final String rolePengirim;
  final String isi;
  final DateTime createdAt;
}

class Pengajuan {
  Pengajuan.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      jenis = j['jenis'],
      status = j['status'],
      tanggalPengajuan = DateTime.parse(j['tanggalPengajuan']),
      tanggalMulai = parseTanggal(j['tanggalMulai']),
      tanggalSelesai = parseTanggal(j['tanggalSelesai']),
      paketTujuan = _opt(j['paketTujuan'], Paket.fromJson),
      alasan = j['alasan'],
      alasanTolak = j['alasanTolak'],
      jatuhTempoSaatPengajuan = parseTanggal(j['jatuhTempoSaatPengajuan']),
      batasH3 = parseTanggal(j['batasH3']),
      validH3 = j['validH3'],
      pelanggan = _opt(j['pelanggan'], PelangganRingkas.fromJson),
      paketSaatIni = _opt(j['paketSaatIni'], Paket.fromJson);

  final int id;
  final String jenis;
  final String status;
  final DateTime tanggalPengajuan;
  final DateTime? tanggalMulai;
  final DateTime? tanggalSelesai;
  final Paket? paketTujuan;
  final String alasan;
  final String? alasanTolak;
  final DateTime? jatuhTempoSaatPengajuan;
  final DateTime? batasH3;
  final bool? validH3;
  final PelangganRingkas? pelanggan;
  final Paket? paketSaatIni;
}

/// Ringkasan pelanggan yang menempel di tagihan/pengajuan/tiket (layar admin & teknisi).
class PelangganRingkas {
  PelangganRingkas.fromJson(Map<String, dynamic> j)
    : userId = j['userId'],
      kode = j['kode'],
      nama = j['nama'],
      noWa = j['noWa'],
      alamat = j['alamat'],
      odp = j['odp'],
      port = j['port'],
      statusJaringan = j['statusJaringan'];

  final int userId;
  final String kode;
  final String nama;
  final String? noWa;
  final String alamat;
  final String? odp;
  final int? port;
  final String statusJaringan;
}

class StatusH3 {
  StatusH3.fromJson(Map<String, dynamic> j)
    : hariIni = DateTime.parse(j['hariIni']),
      jatuhTempo = parseTanggal(j['jatuhTempo']),
      batasPengajuan = parseTanggal(j['batasPengajuan']),
      terkunci = j['terkunci'],
      alasanTerkunci = j['alasanTerkunci'],
      pengajuanMenunggu = _opt(j['pengajuanMenunggu'], Pengajuan.fromJson);

  final DateTime hariIni;
  final DateTime? jatuhTempo;
  final DateTime? batasPengajuan;
  final bool terkunci;
  final String? alasanTerkunci;
  final Pengajuan? pengajuanMenunggu;
}

class BannerPromo {
  BannerPromo.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      judul = j['judul'],
      deskripsi = j['deskripsi'],
      gambarUrl = j['gambarUrl'];

  final int id;
  final String judul;
  final String deskripsi;
  final String? gambarUrl;
}

class Notifikasi {
  Notifikasi.fromJson(Map<String, dynamic> j)
    : id = j['id'],
      kategori = j['kategori'],
      judul = j['judul'],
      isi = j['isi'],
      dibaca = j['dibaca'],
      tiketId = j['tiketId'],
      tagihanId = j['tagihanId'],
      pengajuanId = j['pengajuanId'],
      jadwalMulai = parseTanggal((j['broadcast'] as Map?)?['jadwalMulai']),
      jadwalSelesai = parseTanggal((j['broadcast'] as Map?)?['jadwalSelesai']),
      targetOdp = (j['broadcast'] as Map?)?['targetOdp'],
      createdAt = DateTime.parse(j['createdAt']);

  final int id;
  final String kategori;
  final String judul;
  final String isi;
  bool dibaca;
  final int? tiketId;
  final int? tagihanId;
  final int? pengajuanId;
  final DateTime? jadwalMulai;
  final DateTime? jadwalSelesai;
  final String? targetOdp;
  final DateTime createdAt;
}
