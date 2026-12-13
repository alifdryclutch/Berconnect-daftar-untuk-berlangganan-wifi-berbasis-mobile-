import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/config.dart';
import '../../app/theme.dart';
import '../../core/api/api_client.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/teknisi_repository.dart';
import '../umum/kontak_admin.dart';
import 'teknisi_aksi.dart';
import 'teknisi_widgets.dart';

class TiketTeknisiController extends BaseController {
  final int id = Get.arguments as int;
  final tiket = Rxn<Tiket>();

  @override
  Future<void> load() async {
    try {
      tiket.value = await Get.find<TeknisiRepository>().tiket(id);
    } on ApiException catch (e) {
      // Backend menjawab "tidak ditemukan" juga untuk tiket yang bukan tugas teknisi ini.
      if (e.message.contains('tidak ditemukan')) {
        throw ApiException(
          'Tiket ini sudah tidak ditugaskan kepada Anda — mungkin dialihkan admin ke '
          'teknisi lain, Anda tolak, atau dibatalkan pelanggan.',
        );
      }
      rethrow;
    }
  }

  Future<void> aksi(Future<bool> Function() f, {bool tutup = false}) async {
    if (!await f()) return;
    if (tutup) {
      tutupHalaman();
    } else {
      muat();
    }
  }
}

/// Detail tiket sisi teknisi: terima/tolak, kontak, lokasi, laporan.
class TiketTeknisiPage extends GetView<TiketTeknisiController> {
  const TiketTeknisiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Tiket')),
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
                    const SizedBox(height: 8),
                    Text(
                      judulTiket(t),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (t.deskripsi.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(t.deskripsi),
                    ],
                    const SizedBox(height: 8),
                    BarisInfo('Dibuat', tanggalJam(t.createdAt)),
                    if (t.diterimaAt != null)
                      BarisInfo('Diterima', tanggalJam(t.diterimaAt)),
                    if (t.selesaiAt != null)
                      BarisInfo('Selesai', tanggalJam(t.selesaiAt)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pelanggan',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    BarisInfo(
                      'Nama',
                      '${t.namaPelanggan ?? '-'} · ${t.kodePelanggan ?? ''}',
                    ),
                    BarisInfo('Alamat', t.alamat),
                    BarisInfo('Patokan', t.patokan),
                    BarisInfo(
                      'ODP / Port',
                      t.odpPelanggan == null
                          ? (t.pemasangan
                                ? 'Diisi saat laporan pemasangan'
                                : '-')
                          : '${t.odpPelanggan} · Port ${t.portPelanggan ?? '-'}',
                    ),
                    BarisInfo('WhatsApp', t.noWaPelanggan ?? '-'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => bukaPeta(
                              '${t.alamat} ${t.patokan}',
                              titik: t.titik,
                            ),
                            icon: const Icon(Icons.place_outlined),
                            label: const Text('Buka Peta'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: t.noWaPelanggan == null
                                ? null
                                : () => bukaWhatsApp(
                                    t.noWaPelanggan!,
                                    pesan:
                                        'Halo ${t.namaPelanggan}, saya teknisi Berconnect '
                                        'untuk tiket ${t.nomor}.',
                                  ),
                            icon: const Icon(Icons.chat_outlined),
                            label: const Text('Chat WA'),
                          ),
                        ),
                      ],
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
                      if (t.durasi != null)
                        BarisInfo('Durasi', durasiTeks(t.durasi!)),
                      if (t.rating != null)
                        BarisInfo(
                          'Ulasan',
                          '${'★' * t.rating!}${t.ulasan == null ? '' : ' — ${t.ulasan}'}',
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final url in [
                            t.fotoPerangkatUrl,
                            t.fotoRedamanUrl,
                          ])
                            if (url != null)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.network(
                                      AppConfig.fileUrl(url),
                                      height: 100,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        height: 100,
                                        color: AppColors.neutralSoft,
                                        child: const Center(
                                          child: Icon(Icons.image_outlined),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                        ],
                      ),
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
        if (t == null) return const SizedBox.shrink();
        if (!t.terbuka) {
          // Tiket selesai: tidak bisa dikirim ulang, hanya bisa dikoreksi dalam batas waktu.
          final batas = t.bisaDiubahSampai;
          if (t.status != 'SELESAI' ||
              batas == null ||
              DateTime.now().isAfter(batas)) {
            return const SizedBox.shrink();
          }
          return AreaTombolBawah(
            children: [
              OutlinedButton.icon(
                onPressed: () => c.aksi(() => kerjakanTiket(t)),
                icon: const Icon(Icons.edit_note),
                label: Text('Edit Laporan (s.d. ${tanggalJam(batas)})'),
              ),
            ],
          );
        }
        return AreaTombolBawah(
          children: [
            OutlinedButton.icon(
              onPressed: () => Get.toNamed('/chat', arguments: t.id),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Chat Pelanggan'),
            ),
            if (t.status == 'MENUNGGU')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: () => c.aksi(() => tolakTiket(t), tutup: true),
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TombolUtama(
                      label: 'Terima Tiket',
                      onPressed: () => c.aksi(() => terimaTiket(t)),
                    ),
                  ),
                ],
              )
            else
              TombolUtama(
                label: t.pemasangan
                    ? 'Isi Laporan Pemasangan'
                    : 'Kerjakan Tiket',
                ikon: Icons.assignment_outlined,
                onPressed: () => c.aksi(() => kerjakanTiket(t)),
              ),
          ],
        );
      }),
    );
  }
}
