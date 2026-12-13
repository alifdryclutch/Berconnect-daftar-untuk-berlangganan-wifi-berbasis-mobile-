import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/config.dart';
import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/format.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/models.dart';
import '../../../data/models/status.dart';
import '../../../data/repositories/pelanggan_repository.dart';

class DetailTiketController extends BaseController {
  final _repo = Get.find<PelangganRepository>();
  final int tiketId = Get.arguments as int;

  final tiket = Rxn<Tiket>();
  final bintang = 0.obs;
  final ulasan = TextEditingController();

  @override
  Future<void> load() async => tiket.value = await _repo.tiket(tiketId);

  Future<void> kirimUlasan() async {
    if (bintang.value == 0) {
      tampilError('Pilih jumlah bintang terlebih dahulu.');
      return;
    }
    final t = await jalankan(
      () => _repo.beriUlasan(tiketId, bintang.value, ulasan.text.trim()),
      pesanSukses: 'Terima kasih atas ulasan Anda!',
    );
    if (t != null) tiket.value = t;
  }

  Future<void> batalkan() async {
    final ya = await konfirmasi(
      judul: 'Batalkan tiket?',
      pesan: 'Tiket yang dibatalkan tidak akan ditangani teknisi.',
      labelYa: 'Ya, Batalkan',
      bahaya: true,
    );
    if (!ya) return;
    final t = await jalankan(
      () => _repo.batalkanTiket(tiketId),
      pesanSukses: 'Tiket dibatalkan.',
    );
    if (t != null) tiket.value = t;
  }

  @override
  void onClose() {
    ulasan.dispose();
    super.onClose();
  }
}

/// Mockup 15 — Detail tiket & ulasan.
class DetailTiketPage extends GetView<DetailTiketController> {
  const DetailTiketPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Tiket & Ulasan')),
      body: Muat(
        controller: c,
        builder: () {
          final t = c.tiket.value!;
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
                    const SizedBox(height: 10),
                    Text(
                      labelKendala(t.jenisKendala),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    if (t.deskripsi.isNotEmpty) Text(t.deskripsi),
                    const SizedBox(height: 8),
                    BarisInfo(
                      'Teknisi',
                      t.teknisi?.nama ?? 'Menunggu penugasan',
                    ),
                    BarisInfo('Lokasi', '${t.alamat} · ${t.patokan}'),
                    BarisInfo('Dibuat', tanggalJam(t.createdAt)),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(),
                    ),
                    _Progres(t: t),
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
                        'Ringkasan laporan pengerjaan',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (t.jenisTindakan != null)
                        BarisInfo('Tindakan', t.jenisTindakan!),
                      if (t.catatanPerbaikan != null)
                        BarisInfo('Catatan', t.catatanPerbaikan!),
                      if (t.material.isNotEmpty)
                        BarisInfo(
                          'Material',
                          t.material.map((m) => m.teks).join(' · '),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final (label, url) in [
                            ('Foto perangkat', t.fotoPerangkatUrl),
                            ('Foto redaman', t.fotoRedamanUrl),
                          ])
                            if (url != null)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: Column(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.network(
                                          AppConfig.fileUrl(url),
                                          height: 100,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Container(
                                            height: 100,
                                            width: double.infinity,
                                            color: AppColors.neutralSoft,
                                            child: const Icon(
                                              Icons.image_outlined,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        label,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (t.rating == null)
                  _FormUlasan(c: c)
                else
                  _UlasanTerkirim(t: t),
              ],
            ],
          );
        },
      ),
      bottomNavigationBar: Obx(() {
        final t = c.tiket.value;
        if (t == null) return const SizedBox.shrink();
        return AreaTombolBawah(
          children: [
            if (t.status == 'SELESAI' && t.rating == null)
              Row(
                children: [
                  Expanded(child: _TombolChat(t: t)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TombolUtama(
                      label: 'Kirim Ulasan',
                      sibuk: c.sibuk.value,
                      onPressed: c.kirimUlasan,
                    ),
                  ),
                ],
              )
            else ...[
              if (t.teknisi != null && t.status != 'DIBATALKAN')
                _TombolChat(t: t),
              if (t.status == 'MENUNGGU')
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  onPressed: c.batalkan,
                  child: const Text('Batalkan Tiket'),
                ),
            ],
          ],
        );
      }),
    );
  }
}

class _TombolChat extends StatelessWidget {
  const _TombolChat({required this.t});

  final Tiket t;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: () => Get.toNamed('/chat', arguments: t.id),
    child: const Text('Chat Teknisi'),
  );
}

class _Progres extends StatelessWidget {
  const _Progres({required this.t});

  final Tiket t;

  @override
  Widget build(BuildContext context) {
    if (t.status == 'DIBATALKAN') {
      return const Text(
        'Tiket dibatalkan.',
        style: TextStyle(color: AppColors.textMuted),
      );
    }
    final langkah = [
      ('Laporan diterima', t.createdAt),
      (
        'Ditangani ${t.teknisi?.nama.split(' ').first ?? 'teknisi'}',
        t.diterimaAt,
      ),
      ('Pengerjaan selesai', t.selesaiAt),
    ];
    return Column(
      children: [
        for (final (label, waktu) in langkah)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(
                  waktu != null
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 18,
                  color: waktu != null ? AppColors.success : AppColors.border,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(label)),
                Text(
                  waktu == null ? '' : tanggalJam(waktu),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FormUlasan extends StatelessWidget {
  const _FormUlasan({required this.c});

  final DetailTiketController c;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bagaimana pelayanan teknisi?',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                onPressed: () => c.bintang.value = i,
                icon: Icon(
                  i <= c.bintang.value ? Icons.star : Icons.star_border,
                  size: 34,
                  color: i <= c.bintang.value
                      ? AppColors.warning
                      : AppColors.textMuted,
                ),
              ),
          ],
        ),
        Text(
          c.bintang.value == 0
              ? 'Belum ada bintang dipilih'
              : '${c.bintang.value} dari 5 bintang',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Kolom(
          label: 'Ulasan Anda',
          child: TextField(
            controller: c.ulasan,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Tulis pengalaman pelayanan teknisi',
            ),
          ),
        ),
      ],
    );
  }
}

class _UlasanTerkirim extends StatelessWidget {
  const _UlasanTerkirim({required this.t});

  final Tiket t;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ulasan Anda',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= t.rating! ? Icons.star : Icons.star_border,
                  color: AppColors.warning,
                  size: 24,
                ),
            ],
          ),
          if (t.ulasan != null) ...[const SizedBox(height: 8), Text(t.ulasan!)],
        ],
      ),
    );
  }
}
