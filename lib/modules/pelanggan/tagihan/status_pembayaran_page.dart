import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/config.dart';
import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/format.dart';
import '../../../core/session.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/models.dart';
import '../../../data/models/status.dart';
import '../../../data/repositories/pelanggan_repository.dart';
import '../shell_page.dart';

class StatusPembayaranController extends BaseController {
  final _repo = Get.find<PelangganRepository>();
  final int tagihanId = Get.arguments as int;

  final tagihan = Rxn<Tagihan>();
  final pengaturan = Rxn<Pengaturan>();

  @override
  Future<void> load() async {
    final hasil = await Future.wait([_repo.tagihanSaya(), _repo.pengaturan()]);
    tagihan.value = (hasil[0] as List<Tagihan>).firstWhereOrNull(
      (t) => t.id == tagihanId,
    );
    pengaturan.value = hasil[1] as Pengaturan;
    if (tagihan.value == null) error.value = 'Tagihan tidak ditemukan.';
  }

  void keTab(int tab) {
    Get.until((r) => r.settings.name == '/pelanggan');
    Get.find<ShellController>().pindah(tab);
  }

  Future<void> unggahUlang() async {
    await Get.toNamed('/pembayaran', arguments: tagihanId);
    muat();
  }
}

/// Mockup 22 + state Ditolak & Lunas.
class StatusPembayaranPage extends GetView<StatusPembayaranController> {
  const StatusPembayaranPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Status Pembayaran')),
      body: Muat(
        controller: c,
        builder: () {
          final t = c.tagihan.value!;
          final rek = c.pengaturan.value!.rekening;
          final user = Get.find<Session>().user.value!;
          return IsiLayar(
            onRefresh: c.muat,
            children: [
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusBadge(statusTagihan(t.status)),
                    const SizedBox(height: 12),
                    Text(
                      t.nomor,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rupiah(t.jumlah),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(),
                    ),
                    BarisInfo(
                      'Pelanggan',
                      '${user.nama} · ${user.pelanggan?.kode ?? ''}',
                    ),
                    BarisInfo('Periode', bulanTahun(t.periode)),
                    BarisInfo('Paket', t.paket.nama),
                    BarisInfo('Jatuh tempo', tanggal(t.jatuhTempo)),
                    BarisInfo(
                      'Rekening tujuan',
                      '${rek.bank} ${rek.nomor} a.n. ${rek.atasNama}',
                    ),
                    if (t.diunggahAt != null)
                      BarisInfo('Dikirim', tanggalJam(t.diunggahAt)),
                    if (t.diverifikasiAt != null)
                      BarisInfo('Diverifikasi', tanggalJam(t.diverifikasiAt)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (t.buktiUrl != null)
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      const Text(
                        'Bukti pembayaran',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          AppConfig.fileUrl(t.buktiUrl!),
                          height: 200,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Padding(
                            padding: EdgeInsets.all(24),
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              switch (t.status) {
                'LUNAS' => const InfoBox(
                  nada: Nada.sukses,
                  judul: 'Pembayaran lunas',
                  pesan: 'Terima kasih! Masa aktif langganan Anda sudah diperpanjang.',
                ),
                'DITOLAK' => InfoBox(
                  nada: Nada.bahaya,
                  judul: 'Bukti pembayaran ditolak',
                  pesan:
                      t.alasanTolak ?? 'Silakan unggah ulang bukti yang jelas.',
                ),
                'BELUM_BAYAR' => const InfoBox(
                  judul: 'Belum dibayar',
                  pesan: 'Silakan lakukan pembayaran sebelum jatuh tempo.',
                ),
                _ => const InfoBox(
                  nada: Nada.peringatan,
                  judul: 'Belum dianggap Lunas',
                  pesan:
                      'Admin perlu memeriksa bukti transfer dan mutasi rekening sebelum '
                      'menyetujui pembayaran.',
                ),
              },
            ],
          );
        },
      ),
      bottomNavigationBar: Obx(() {
        final t = c.tagihan.value;
        if (t == null) return const SizedBox.shrink();
        return AreaTombolBawah(
          children: [
            if (t.bisaDibayar)
              TombolUtama(
                label: t.status == 'DITOLAK'
                    ? 'Unggah Ulang Bukti'
                    : 'Bayar Sekarang',
                onPressed: c.unggahUlang,
              )
            else
              TombolUtama(label: 'Lihat Riwayat', onPressed: () => c.keTab(2)),
            OutlinedButton(
              onPressed: () => c.keTab(0),
              child: const Text('Kembali Beranda'),
            ),
          ],
        );
      }),
    );
  }
}
