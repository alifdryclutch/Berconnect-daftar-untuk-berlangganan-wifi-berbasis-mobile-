import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/format.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/models.dart';
import '../../../data/models/status.dart';
import '../../../data/repositories/pelanggan_repository.dart';

class RiwayatController extends BaseController {
  final tagihan = <Tagihan>[].obs;

  @override
  Future<void> load() async =>
      tagihan.value = await Get.find<PelangganRepository>().tagihanSaya();

  Future<void> buka(Tagihan t) async {
    await Get.toNamed('/status-pembayaran', arguments: t.id);
    muat();
  }
}

/// Mockup 17 — Riwayat pembayaran (tab, tanpa tombol back).
class RiwayatPage extends GetView<RiwayatController> {
  const RiwayatPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Riwayat Pembayaran'),
      ),
      body: Muat(
        controller: c,
        builder: () => IsiLayar(
          onRefresh: c.muat,
          children: [
            Text(
              'Tagihan & pembayaran',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            const Text(
              'Pantau status verifikasi pembayaran langganan Anda.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            if (c.tagihan.isEmpty)
              const KosongView(
                ikon: Icons.receipt_long_outlined,
                judul: 'Belum ada tagihan',
                pesan: 'Tagihan akan tampil di sini setelah terbit.',
              )
            else ...[
              _KartuTagihan(
                t: c.tagihan.first,
                besar: true,
                onTap: () => c.buka(c.tagihan.first),
              ),
              const SizedBox(height: 20),
              const JudulBagian('Periode sebelumnya'),
              if (c.tagihan.length == 1)
                const KosongView(
                  ikon: Icons.history,
                  judul: 'Belum ada riwayat pembayaran sebelumnya',
                  pesan: 'Riwayat akan tampil saat tersedia.',
                )
              else
                for (final t in c.tagihan.skip(1)) ...[
                  _KartuTagihan(t: t, onTap: () => c.buka(t)),
                  const SizedBox(height: 10),
                ],
            ],
          ],
        ),
      ),
    );
  }
}

class _KartuTagihan extends StatelessWidget {
  const _KartuTagihan({
    required this.t,
    required this.onTap,
    this.besar = false,
  });

  final Tagihan t;
  final VoidCallback onTap;
  final bool besar;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: besar ? null : onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  bulanTahun(t.periode),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              StatusBadge(statusTagihan(t.status)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            t.nomor,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            rupiah(t.jumlah),
            style: TextStyle(
              fontSize: besar ? 30 : 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (besar) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(),
            ),
            BarisInfo('Paket', t.paket.nama),
            BarisInfo('Jatuh tempo', tanggal(t.jatuhTempo)),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: onTap,
              child: const Text('Lihat Detail Pembayaran'),
            ),
          ],
        ],
      ),
    );
  }
}
