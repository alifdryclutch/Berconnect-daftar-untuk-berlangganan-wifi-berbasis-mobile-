import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/format.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/models.dart';
import '../../../data/models/status.dart';
import '../../../data/repositories/pelanggan_repository.dart';
import '../../umum/kontak_admin.dart';

class LaporKendalaController extends BaseController {
  final _repo = Get.find<PelangganRepository>();

  final teknisi = <Teknisi>[].obs;
  final jenis = 'LOS_MERAH'.obs;
  final deskripsi = TextEditingController();
  final dipilih = RxnInt();

  @override
  Future<void> load() async {
    teknisi.value = await _repo.teknisiOnline();
    if (teknisi.every((t) => t.userId != dipilih.value)) dipilih.value = null;
  }

  Future<void> kirim() async {
    if (deskripsi.text.trim().isEmpty) {
      tampilError('Ceritakan kendala Anda pada kolom deskripsi.');
      return;
    }
    if (dipilih.value == null) {
      tampilError('Pilih teknisi yang sedang online.');
      return;
    }
    final t = await jalankan(
      () => _repo.buatTiket(jenis.value, deskripsi.text.trim(), dipilih.value!),
      pesanSukses: 'Tiket dibuat. Teknisi akan segera merespons.',
    );
    if (t != null) Get.offNamed('/tiket', arguments: t.id);
  }

  @override
  void onClose() {
    deskripsi.dispose();
    super.onClose();
  }
}

/// Mockup 03 — Lapor kendala & pilih teknisi online (+ state tidak ada teknisi online).
class LaporKendalaPage extends GetView<LaporKendalaController> {
  const LaporKendalaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Lapor Kendala')),
      body: Muat(
        controller: c,
        builder: () => IsiLayar(
          onRefresh: c.muat,
          children: [
            const Text(
              'Ceritakan kendala Anda, lalu pilih teknisi yang sedang online.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            Kolom(
              label: 'Jenis Kendala',
              child: DropdownButtonFormField<String>(
                initialValue: c.jenis.value,
                isExpanded: true,
                items: [
                  for (final e in jenisKendalaLabel.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => c.jenis.value = v!,
              ),
            ),
            Kolom(
              label: 'Deskripsi Kendala',
              child: TextField(
                controller: c.deskripsi,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Lampu router indikator LOS kedip merah dari jam 8 pagi.',
                ),
              ),
            ),
            const JudulBagian('Pilih Teknisi Yang Sedang Online'),
            if (c.teknisi.isEmpty)
              const KosongView(
                ikon: Icons.engineering_outlined,
                judul: 'Belum ada teknisi online',
                pesan:
                    'Semua teknisi sedang offline. Tarik layar ke bawah untuk memuat ulang, '
                    'atau hubungi admin.',
                aksi: TombolHubungiAdmin(),
              )
            else
              for (final t in c.teknisi) ...[
                _KartuTeknisi(
                  t: t,
                  dipilih: c.dipilih.value == t.userId,
                  onPilih: () => c.dipilih.value = t.userId,
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
      bottomNavigationBar: Obx(
        () => AreaTombolBawah(
          children: [
            TombolUtama(
              label: 'Buat Tiket & Panggil Teknisi',
              sibuk: c.sibuk.value,
              onPressed: c.teknisi.isEmpty ? null : c.kirim,
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuTeknisi extends StatelessWidget {
  const _KartuTeknisi({
    required this.t,
    required this.dipilih,
    required this.onPilih,
  });

  final Teknisi t;
  final bool dipilih;
  final VoidCallback onPilih;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      garis: dipilih ? AppColors.primary : AppColors.border,
      onTap: onPilih,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarInisial(inisial(t.nama), radius: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.nama,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    StatusBadge(statusTeknisiInfo(t.status)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.star_border, size: 18, color: AppColors.warning),
              const SizedBox(width: 6),
              Text(
                t.rating > 0 ? t.rating.toStringAsFixed(1) : 'Belum ada rating',
              ),
              const SizedBox(width: 16),
              const Icon(
                Icons.place_outlined,
                size: 18,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                'Area ${t.sektor}',
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: dipilih
                ? FilledButton.tonal(
                    onPressed: onPilih,
                    child: const Text('Dipilih'),
                  )
                : OutlinedButton(
                    onPressed: onPilih,
                    child: const Text('Pilih'),
                  ),
          ),
        ],
      ),
    );
  }
}
