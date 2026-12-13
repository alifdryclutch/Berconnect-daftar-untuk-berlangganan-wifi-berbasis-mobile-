import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models/admin_models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/teknisi_repository.dart';
import '../../core/widgets/feedback.dart';
import 'teknisi_widgets.dart';

class RiwayatPerbaikanController extends BaseController {
  final _repo = Get.find<TeknisiRepository>();
  final int id = Get.arguments as int;
  final detail = Rxn<PelangganDetail>();

  @override
  Future<void> load() async => detail.value = await _repo.pelangganDetail(id);

  Future<void> verifikasi() async {
    final ya = await konfirmasi(
      ikon: Icons.where_to_vote_outlined,
      judul: 'Tandai lokasi terverifikasi?',
      pesan:
          'Pastikan alamat & patokan sesuai dengan lokasi yang Anda kunjungi.',
      labelYa: 'Ya, Sesuai',
    );
    if (!ya) return;
    final ok = await jalankan(() async {
      await _repo.verifikasiLokasi(id);
      return true;
    }, pesanSukses: 'Lokasi terverifikasi.');
    if (ok == true) muat();
  }
}

/// Riwayat perbaikan pelanggan (tombol "Riwayat Perbaikan" mockup 05).
class RiwayatPerbaikanPage extends GetView<RiwayatPerbaikanController> {
  const RiwayatPerbaikanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Perbaikan')),
      body: Muat(
        controller: c,
        builder: () {
          final p = c.detail.value!;
          final d = p.data;
          return IsiLayar(
            onRefresh: c.muat,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.nama, style: Theme.of(context).textTheme.titleLarge),
                    Text(
                      '${d.kode} · ${d.paket.nama}',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 8),
                    BarisInfo(
                      'ODP / Port',
                      d.odp == null ? '-' : '${d.odp} · Port ${d.port ?? '-'}',
                    ),
                    BarisInfo(
                      'Router',
                      d.router == null
                          ? '-'
                          : '${d.router} (SN ${d.serialNumber ?? '-'})',
                    ),
                    BarisInfo(
                      'Lokasi',
                      d.statusVerifikasiLokasi == 'TERVERIFIKASI'
                          ? 'Terverifikasi'
                          : 'Belum diverifikasi',
                    ),
                    if (d.statusVerifikasiLokasi != 'TERVERIFIKASI') ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: c.verifikasi,
                        icon: const Icon(Icons.where_to_vote_outlined),
                        label: const Text('Tandai Lokasi Terverifikasi'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              JudulBagian('Riwayat tiket (${p.riwayatPerbaikan.length})'),
              if (p.riwayatPerbaikan.isEmpty)
                const KosongView(
                  ikon: Icons.build_outlined,
                  judul: 'Belum ada riwayat',
                  pesan: 'Pelanggan ini belum pernah melapor kendala.',
                )
              else
                for (final t in p.riwayatPerbaikan) ...[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                judulTiket(t),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            StatusBadge(statusTiket(t.status)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${t.nomor} · ${tanggal(t.createdAt)}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                        BarisInfo('Teknisi', t.teknisi?.nama ?? '-'),
                        if (t.jenisTindakan != null)
                          BarisInfo('Tindakan', t.jenisTindakan!),
                        if (t.catatanPerbaikan != null)
                          BarisInfo('Catatan', t.catatanPerbaikan!),
                        if (t.material.isNotEmpty)
                          BarisInfo(
                            'Material',
                            t.material.map((m) => m.teks).join(' · '),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
      ),
    );
  }
}
