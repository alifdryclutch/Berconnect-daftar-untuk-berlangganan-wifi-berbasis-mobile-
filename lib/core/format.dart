import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

String rupiah(num n) => _rupiah.format(n);

DateTime? parseTanggal(String? s) => s == null ? null : DateTime.parse(s);

/// 25 Oktober 2026
String tanggal(DateTime? d) =>
    d == null ? '-' : DateFormat('d MMMM y', 'id_ID').format(d.toLocal());

/// 25 Okt
String tanggalPendek(DateTime? d) =>
    d == null ? '-' : DateFormat('d MMM', 'id_ID').format(d.toLocal());

/// Oktober 2026
String bulanTahun(DateTime? d) =>
    d == null ? '-' : DateFormat('MMMM y', 'id_ID').format(d);

/// 25 Okt 2026, 13.05
String tanggalJam(DateTime? d) =>
    d == null ? '-' : DateFormat('d MMM y, HH.mm', 'id_ID').format(d.toLocal());

String jam(DateTime? d) =>
    d == null ? '' : DateFormat('HH.mm', 'id_ID').format(d.toLocal());

/// Format tanggal untuk dikirim ke API (YYYY-MM-DD).
String tanggalApi(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String inisial(String nama) {
  final bagian = nama.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty);
  return bagian.take(2).map((s) => s[0].toUpperCase()).join();
}

/// 45 m · 2 j 15 m · 3 hari
String durasiTeks(Duration d) {
  if (d.inDays >= 1) return '${d.inDays} hari';
  if (d.inHours >= 1) return '${d.inHours} j ${d.inMinutes % 60} m';
  return '${d.inMinutes} m';
}
