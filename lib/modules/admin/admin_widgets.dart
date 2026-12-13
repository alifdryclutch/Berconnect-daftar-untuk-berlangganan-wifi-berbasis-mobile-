import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models/admin_models.dart';
import '../../data/models/status.dart';

/// Kotak angka KPI (mockup 27).
class KotakKpi extends StatelessWidget {
  const KotakKpi(
    this.angka,
    this.label, {
    super.key,
    this.warna = AppColors.text,
    this.onTap,
  });

  final int angka;
  final String label;
  final Color warna;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$angka',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: warna,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu ringkas pelanggan hasil pencarian (mockup 27).
class KartuPelangganAdmin extends StatelessWidget {
  const KartuPelangganAdmin({
    super.key,
    required this.p,
    required this.onDetail,
    required this.onEdit,
    required this.onStatus,
  });

  final PelangganDetail p;
  final VoidCallback onDetail;
  final VoidCallback onEdit;
  final VoidCallback? onStatus;

  @override
  Widget build(BuildContext context) {
    final d = p.data;
    final t = p.tagihanBerjalan;
    final isolir = d.statusJaringan == 'ISOLIR';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  d.kode,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
              StatusBadge(statusJaringan(d.statusJaringan)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            p.nama,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${d.paket.nama} · ${d.odp ?? 'ODP belum diisi'}',
            style: const TextStyle(color: AppColors.textMuted),
          ),
          if (t != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${rupiah(t.jumlah)} • ${t.nomor}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                StatusBadge(statusTagihan(t.status)),
              ],
            ),
          ],
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
            onPressed: onDetail,
            child: const Text('Detail Finansial'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: onEdit,
                  child: const Text('Edit Profil'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    foregroundColor: isolir
                        ? AppColors.success
                        : AppColors.danger,
                    side: BorderSide(
                      color: isolir
                          ? const Color(0xFF86EFAC)
                          : const Color(0xFFFCA5A5),
                    ),
                  ),
                  onPressed: onStatus,
                  child: Text(isolir ? 'Aktifkan' : 'Suspend / Isolir'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Lencana angka kecil (mis. jumlah pengajuan menunggu).
class LencanaAngka extends StatelessWidget {
  const LencanaAngka(this.angka, {super.key});

  final int angka;

  @override
  Widget build(BuildContext context) {
    if (angka <= 0) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$angka',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
