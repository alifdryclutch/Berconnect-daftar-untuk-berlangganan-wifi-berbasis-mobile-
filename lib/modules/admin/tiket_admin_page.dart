import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/admin_repository.dart';
import '../teknisi/teknisi_widgets.dart' show judulTiket;
import 'admin_dialogs.dart';

class TiketAdminController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final int id = Get.arguments as int;
  final tiket = Rxn<Tiket>();

  @override
  Future<void> load() async => tiket.value = await _repo.tiket(id);

  Future<void> alihkan() async {
    final tk = await pilihTeknisi();
    if (tk == null) return;
    final ok = await jalankan(() async {
      await _repo.alihkanTiket(id, tk.teknisi.userId);
      return true;
    }, pesanSukses: 'Tiket dialihkan ke ${tk.teknisi.nama}.');
    if (ok == true) muat();
  }

  Future<void> batalkan() async {
    final ya = await konfirmasi(
      judul: 'Batalkan tiket?',
      pesan: 'Tiket yang belum diterima teknisi akan dibatalkan.',
      labelYa: 'Ya, Batalkan',
      bahaya: true,
    );
    if (!ya) return;
    final ok = await jalankan(() async {
      await _repo.batalkanTiket(id);
      return true;
    }, pesanSukses: 'Tiket dibatalkan.');
    if (ok == true) muat();
  }
}

/// "Pantau Tiket" / "Perbarui Penugasan" (mockup 32).
class TiketAdminPage extends GetView<TiketAdminController> {
  const TiketAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Pantau Tiket')),
      body: Muat(
        controller: c,
        builder: () {
          final t = c.tiket.value!;
          final langkah = [
            ('Tiket dibuat', t.createdAt),
            ('Diterima ${t.teknisi?.nama ?? 'teknisi'}', t.diterimaAt),
            ('Selesai', t.selesaiAt),
          ];
          return IsiLayar(
            onRefresh: c.muat,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.nomor,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        StatusBadge(statusTiket(t.status)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      judulTiket(t),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (t.deskripsi.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(t.deskripsi),
                    ],
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(),
                    ),
                    BarisInfo(
                      'Pelanggan',
                      '${t.namaPelanggan ?? '-'} · ${t.kodePelanggan ?? ''}',
                    ),
                    BarisInfo('Alamat', '${t.alamat} · ${t.patokan}'),
                    BarisInfo('WhatsApp', t.noWaPelanggan ?? '-'),
                    BarisInfo(
                      'Teknisi',
                      t.teknisi == null
                          ? 'Belum ada (ditolak)'
                          : '${t.teknisi!.nama} · ${t.teknisi!.sektor}',
                    ),
                    if (t.durasi != null)
                      BarisInfo('Lama pengerjaan', durasiTeks(t.durasi!)),
                    const SizedBox(height: 10),
                    for (final (label, waktu) in langkah)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Icon(
                              waktu != null
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 18,
                              color: waktu != null
                                  ? AppColors.success
                                  : AppColors.border,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(label)),
                            Text(
                              waktu == null ? '' : tanggalJam(waktu),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (t.status == 'SELESAI') ...[
                const SizedBox(height: 16),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Laporan pengerjaan',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      if (t.jenisTindakan != null)
                        BarisInfo('Tindakan', t.jenisTindakan!),
                      if (t.catatanPerbaikan != null)
                        BarisInfo('Catatan', t.catatanPerbaikan!),
                      if (t.material.isNotEmpty)
                        BarisInfo(
                          'Material',
                          t.material.map((m) => m.teks).join(' · '),
                        ),
                      if (t.rating != null)
                        BarisInfo('Rating', '${t.rating} dari 5'),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
      bottomNavigationBar: Obx(() {
        final t = c.tiket.value;
        if (t == null || !t.terbuka) return const SizedBox.shrink();
        return AreaTombolBawah(
          children: [
            TombolUtama(
              label: t.teknisi == null
                  ? 'Tugaskan Teknisi'
                  : 'Perbarui Penugasan',
              ikon: Icons.swap_horiz,
              sibuk: c.sibuk.value,
              onPressed: c.alihkan,
            ),
            if (t.status == 'MENUNGGU')
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                ),
                onPressed: c.batalkan,
                child: const Text('Batalkan Tiket'),
              ),
          ],
        );
      }),
    );
  }
}
