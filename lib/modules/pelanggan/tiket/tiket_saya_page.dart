import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/models.dart';
import '../../../data/models/status.dart';
import '../../../data/repositories/pelanggan_repository.dart';

class TiketSayaController extends BaseController {
  final tiket = <Tiket>[].obs;
  final tabSelesai = false.obs;

  List<Tiket> get berjalan => tiket.where((t) => t.terbuka).toList();
  List<Tiket> get selesai => tiket.where((t) => !t.terbuka).toList();

  @override
  Future<void> load() async =>
      tiket.value = await Get.find<PelangganRepository>().tiketSaya();

  Future<void> buka(String rute, Tiket t) async {
    await Get.toNamed(rute, arguments: t.id);
    muat();
  }
}

/// Mockup 14 — Tiket Saya (tab, tanpa tombol back).
class TiketSayaPage extends GetView<TiketSayaController> {
  const TiketSayaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Tiket Saya'),
      ),
      body: Muat(
        controller: c,
        builder: () {
          final daftar = c.tabSelesai.value ? c.selesai : c.berjalan;
          return IsiLayar(
            onRefresh: c.muat,
            children: [
              Text(
                'Pantau kendala Anda',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              const Text(
                'Lihat perkembangan penanganan dan hubungi teknisi yang bertugas.',
                style: TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text('Diproses (${c.berjalan.length})'),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Selesai (${c.selesai.length})'),
                  ),
                ],
                selected: {c.tabSelesai.value},
                onSelectionChanged: (s) => c.tabSelesai.value = s.first,
              ),
              const SizedBox(height: 16),
              if (daftar.isEmpty)
                KosongView(
                  ikon: Icons.confirmation_number_outlined,
                  judul: c.tabSelesai.value
                      ? 'Belum ada tiket selesai'
                      : 'Tidak ada tiket berjalan',
                  pesan: c.tabSelesai.value
                      ? 'Tiket yang telah selesai akan ditampilkan di sini.'
                      : 'Ada kendala jaringan? Laporkan lewat menu Lapor Kendala di Beranda.',
                )
              else
                for (final t in daftar) ...[
                  _KartuTiket(t: t, c: c),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _KartuTiket extends StatelessWidget {
  const _KartuTiket({required this.t, required this.c});

  final Tiket t;
  final TiketSayaController c;

  @override
  Widget build(BuildContext context) {
    return AppCard(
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
          const SizedBox(height: 10),
          Text(
            labelKendala(t.jenisKendala),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(t.alamat, style: const TextStyle(color: AppColors.textMuted)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          BarisInfo('Teknisi', t.teknisi?.nama ?? 'Menunggu penugasan'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: () => c.buka('/tiket', t),
                  child: const Text('Detail Tiket'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: t.teknisi == null || t.status == 'DIBATALKAN'
                      ? null
                      : () => c.buka('/chat', t),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: const Text('Chat'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
