/// Titik GPS alamat pemasangan (PRD: Form Edit Profil "titik GPS").
class TitikGps {
  const TitikGps(this.lat, this.lng);

  final double lat;
  final double lng;

  String get teks => '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';

  static TitikGps? dari(double? lat, double? lng) =>
      lat == null || lng == null ? null : TitikGps(lat, lng);
}
