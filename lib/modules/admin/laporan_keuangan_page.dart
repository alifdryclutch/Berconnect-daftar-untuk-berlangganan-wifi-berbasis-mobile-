import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/pelanggan_repository.dart';

// Palet kategorikal tervalidasi (slot 1-3 palet referensi dataviz: aman CVD untuk semua pasangan).
const warnaLunas = Color(0xFF257DE0);
const warnaMenunggu = Color(0xFFF47230);
const warnaTunggakan = Color(0xFF00B894);
const warnaTrek = Color(0xFFE8EDF3); // belum jatuh tempo

class LaporanKeuanganController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final tahun = 0.obs;
  final laporan = Rxn<LaporanKeuangan>();

  @override
  Future<void> load() async {
    if (tahun.value == 0) {
      final p = await Get.find<PelangganRepository>().pengaturan();
      tahun.value = p.hariIni.year;
    }
    laporan.value = await _repo.laporanKeuangan(tahun.value);
  }

  void geser(int n) {
    tahun.value += n;
    muat();
  }
}

/// Use case BRD "Melihat Laporan Keuangan".
class LaporanKeuanganPage extends GetView<LaporanKeuanganController> {
  const LaporanKeuanganPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Keuangan')),
      body: Muat(
        controller: c,
        builder: () {
          final l = c.laporan.value!;
          final maks = l.bulanan.fold<int>(
            0,
            (m, b) => b.ditagih > m ? b.ditagih : m,
          );
          final persen = l.ditagih == 0
              ? 0
              : (l.lunas * 100 / l.ditagih).round();
          return IsiLayar(
            onRefresh: c.muat,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () => c.geser(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(
                    'Tahun ${l.tahun}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    onPressed: () => c.geser(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total terbayar',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    Text(
                      rupiah(l.lunas),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$persen% dari ${rupiah(l.ditagih)} yang ditagih',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(),
                    ),
                    Row(
                      children: [
                        Expanded(child: _Angka('Ditagih', rupiah(l.ditagih))),
                        Expanded(
                          child: _Angka('Tunggakan', rupiah(l.tunggakan)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const JudulBagian('Per bulan'),
              const _Legenda(),
              const SizedBox(height: 12),
              if (l.bulanan.isEmpty)
                const KosongView(
                  ikon: Icons.bar_chart,
                  judul: 'Belum ada tagihan di tahun ini',
                  pesan: 'Tagihan terbit otomatis 7 hari sebelum jatuh tempo pelanggan.',
                )
              else
                for (final b in l.bulanan) ...[
                  _BarisBulan(b: b, maks: maks, tahun: l.tahun),
                  const SizedBox(height: 14),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka(this.label, this.nilai);

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
      ),
      Text(
        nilai,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ],
  );
}

class _Legenda extends StatelessWidget {
  const _Legenda();

  @override
  Widget build(BuildContext context) {
    Widget item(Color w, String t) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: w,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          t,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    );
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        item(warnaLunas, 'Lunas'),
        item(warnaMenunggu, 'Menunggu verifikasi'),
        item(warnaTunggakan, 'Tunggakan'),
        item(warnaTrek, 'Belum jatuh tempo'),
      ],
    );
  }
}

/// Satu bulan: bar bertumpuk horizontal (lebar penuh = bulan dengan tagihan terbesar).
class _BarisBulan extends StatelessWidget {
  const _BarisBulan({required this.b, required this.maks, required this.tahun});

  final LaporanBulanan b;
  final int maks;
  final int tahun;

  @override
  Widget build(BuildContext context) {
    final nama = DateFormat('MMMM', 'id_ID').format(DateTime(tahun, b.bulan));
    final segmen = [
      (b.lunas, warnaLunas),
      (b.menunggu, warnaMenunggu),
      (b.tunggakan, warnaTunggakan),
      (b.belumJatuhTempo, warnaTrek),
    ].where((s) => s.$1 > 0).toList();
    return InkWell(
      onTap: () => _detail(nama),
      borderRadius: BorderRadius.circular(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  nama,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                rupiah(b.ditagih),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (_, box) {
              final lebarTotal = maks == 0
                  ? 0.0
                  : box.maxWidth * b.ditagih / maks;
              return SizedBox(
                height: 14,
                width: lebarTotal,
                child: Row(
                  children: [
                    for (var i = 0; i < segmen.length; i++) ...[
                      if (i > 0)
                        const SizedBox(width: 2), // celah 2px antar segmen
                      Expanded(
                        flex: segmen[i].$1,
                        child: Container(
                          decoration: BoxDecoration(
                            color: segmen[i].$2,
                            borderRadius: BorderRadius.horizontal(
                              left: Radius.circular(i == 0 ? 4 : 0),
                              right: Radius.circular(
                                i == segmen.length - 1 ? 4 : 0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            'Lunas ${rupiah(b.lunas)}'
            '${b.menunggu > 0 ? ' · Menunggu ${rupiah(b.menunggu)}' : ''}'
            '${b.tunggakan > 0 ? ' · Tunggakan ${rupiah(b.tunggakan)}' : ''}'
            ' · ${b.jumlahTagihan} tagihan',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  void _detail(String nama) => Get.bottomSheet(
    Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$nama $tahun',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          BarisInfo('Jumlah tagihan', '${b.jumlahTagihan}'),
          BarisInfo('Ditagih', rupiah(b.ditagih), tebal: true),
          BarisInfo('Lunas', rupiah(b.lunas)),
          BarisInfo('Menunggu verifikasi', rupiah(b.menunggu)),
          BarisInfo('Tunggakan', rupiah(b.tunggakan)),
          BarisInfo('Belum jatuh tempo', rupiah(b.belumJatuhTempo)),
        ],
      ),
    ),
  );
}
