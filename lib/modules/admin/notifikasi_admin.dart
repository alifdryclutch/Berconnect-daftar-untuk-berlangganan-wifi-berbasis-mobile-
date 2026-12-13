import '../../data/models/models.dart';
import '../../data/repositories/admin_repository.dart';

/// Layar tujuan saat admin mengetuk notifikasi.
class TujuanNotifikasi {
  const TujuanNotifikasi.rute(this.rute, [this.args]) : tab = null;
  const TujuanNotifikasi.tab(this.tab) : rute = null, args = null;

  final String? rute;
  final Object? args;

  /// Indeks tab di bottom nav Admin (1 = E-Billing).
  final int? tab;
}

/// - bukti bayar baru → tab E-Billing (antrean verifikasi)
/// - pengajuan H-3 → Persetujuan H-3
/// - tiket pemasangan (selesai / laporan dikoreksi) → Detail pelanggan (untuk aktivasi)
/// - tiket lain (ditolak teknisi, belum direspons) → Pantau Tiket
///
/// Melempar ApiException bila tiket terkait sudah tidak ada.
Future<TujuanNotifikasi?> tujuanNotifikasiAdmin(
  Notifikasi n,
  AdminRepository repo,
) async {
  if (n.tagihanId != null) return const TujuanNotifikasi.tab(1);
  if (n.pengajuanId != null) {
    return const TujuanNotifikasi.rute('/admin/pengajuan');
  }
  if (n.tiketId != null) {
    final t = await repo.tiket(n.tiketId!);
    if (t.pemasangan && t.pelangganId != null) {
      return TujuanNotifikasi.rute('/admin/pelanggan', t.pelangganId);
    }
    return TujuanNotifikasi.rute('/admin/tiket', t.id);
  }
  return null;
}
