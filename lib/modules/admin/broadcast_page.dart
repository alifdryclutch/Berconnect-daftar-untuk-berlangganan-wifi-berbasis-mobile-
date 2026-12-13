import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/config.dart';
import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';

const kategoriBroadcast = {
  'INFO': 'Info umum',
  'MAINTENANCE': 'Maintenance jaringan',
  'PROMO': 'Promo',
};

class BroadcastController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final banner = <BannerAdmin>[].obs;
  final riwayat = <BroadcastItem>[].obs;
  final odpList = <String>[].obs;

  final judul = TextEditingController();
  final isi = TextEditingController();
  final kategori = 'MAINTENANCE'.obs;
  final targetOdp = RxnString();
  final mulai = Rxn<DateTime>();
  final selesai = Rxn<DateTime>();

  @override
  Future<void> load() async {
    final r = await Future.wait([
      _repo.semuaBanner(),
      _repo.riwayatBroadcast(),
      _repo.daftarOdp(),
    ]);
    banner.value = r[0] as List<BannerAdmin>;
    riwayat.value = r[1] as List<BroadcastItem>;
    odpList.value = r[2] as List<String>;
  }

  Future<void> bukaBanner([BannerAdmin? b]) async {
    await Get.toNamed('/admin/banner', arguments: b);
    muat();
  }

  Future<void> toggleBanner(BannerAdmin b, bool aktif) async {
    await jalankan(
      () => _repo.simpanBanner({
        'judul': b.judul,
        'deskripsi': b.deskripsi,
        'gambarUrl': b.gambarUrl,
        'aktif': aktif,
        'urutan': b.urutan,
      }, id: b.id),
    );
    muat();
  }

  Future<void> pilihWaktu(BuildContext context, bool awal) async {
    final dasar =
        (awal ? mulai.value : selesai.value) ?? mulai.value ?? DateTime.now();
    final tgl = await showDatePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      initialDate: dasar,
    );
    if (tgl == null || !context.mounted) return;
    final jam = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(dasar),
    );
    if (jam == null) return;
    final hasil = DateTime(tgl.year, tgl.month, tgl.day, jam.hour, jam.minute);
    awal ? mulai.value = hasil : selesai.value = hasil;
  }

  Future<void> kirim() async {
    if (judul.text.trim().isEmpty || isi.text.trim().isEmpty) {
      tampilError('Judul dan isi pesan wajib diisi.');
      return;
    }
    if (kategori.value == 'MAINTENANCE' && mulai.value == null) {
      tampilError('Broadcast maintenance wajib mencantumkan jadwal mulai.');
      return;
    }
    final ya = await konfirmasi(
      ikon: Icons.campaign_outlined,
      judul: 'Kirim broadcast?',
      pesan:
          'Push notification "${judul.text.trim()}" dikirim ke '
          '${targetOdp.value == null ? 'SEMUA pelanggan' : 'pelanggan ${targetOdp.value}'}.',
      labelYa: 'Kirim Sekarang',
    );
    if (!ya) return;
    final b = await jalankan(
      () => _repo.kirimBroadcast({
        'judul': judul.text.trim(),
        'isi': isi.text.trim(),
        'kategori': kategori.value,
        'targetOdp': targetOdp.value,
        'jadwalMulai': mulai.value?.toUtc().toIso8601String(),
        'jadwalSelesai': selesai.value?.toUtc().toIso8601String(),
      }),
    );
    if (b == null) return;
    tampilSukses('Broadcast terkirim ke ${b.jumlahPenerima} pelanggan.');
    judul.clear();
    isi.clear();
    mulai.value = null;
    selesai.value = null;
    muat();
  }

  @override
  void onClose() {
    judul.dispose();
    isi.dispose();
    super.onClose();
  }
}

/// Mockup 31 — Broadcast & Promo.
class BroadcastPage extends GetView<BroadcastController> {
  const BroadcastPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    Widget tombolWaktu(String label, DateTime? nilai, bool awal) => Expanded(
      child: Kolom(
        label: label,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
          onPressed: () => c.pilihWaktu(context, awal),
          child: Text(
            nilai == null ? 'Pilih waktu' : tanggalJam(nilai),
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: nilai == null ? AppColors.textMuted : AppColors.text,
            ),
          ),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Broadcast & Promo'),
      ),
      body: Muat(
        controller: c,
        builder: () => IsiLayar(
          onRefresh: c.muat,
          children: [
            JudulBagian(
              'Banner promo (${c.banner.where((b) => b.aktif).length} aktif)',
              aksi: TextButton.icon(
                onPressed: c.bukaBanner,
                icon: const Icon(Icons.add),
                label: const Text('Tambah'),
              ),
            ),
            if (c.banner.isEmpty)
              const KosongView(
                ikon: Icons.image_outlined,
                judul: 'Belum ada banner',
                pesan: 'Banner aktif tampil sebagai carousel di beranda pelanggan.',
              )
            else
              for (final b in c.banner) ...[
                AppCard(
                  onTap: () => c.bukaBanner(b),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 64,
                          height: 48,
                          color: AppColors.primarySoft,
                          child: b.gambarUrl == null
                              ? const Icon(
                                  Icons.card_giftcard,
                                  color: AppColors.primary,
                                )
                              : Image.network(
                                  AppConfig.fileUrl(b.gambarUrl!),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.image_outlined,
                                    color: AppColors.primary,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.judul,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              b.deskripsi,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: b.aktif,
                        onChanged: (v) => c.toggleBanner(b, v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Push notifikasi',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                  const SizedBox(height: 14),
                  Kolom(
                    label: 'Target',
                    child: DropdownButtonFormField<String?>(
                      initialValue: c.targetOdp.value,
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Semua pelanggan'),
                        ),
                        for (final o in c.odpList)
                          DropdownMenuItem(value: o, child: Text(o)),
                      ],
                      onChanged: (v) => c.targetOdp.value = v,
                    ),
                  ),
                  Kolom(
                    label: 'Kategori',
                    child: DropdownButtonFormField<String>(
                      initialValue: c.kategori.value,
                      isExpanded: true,
                      items: [
                        for (final e in kategoriBroadcast.entries)
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                      ],
                      onChanged: (v) => c.kategori.value = v!,
                    ),
                  ),
                  Kolom(
                    label: 'Judul notifikasi',
                    child: TextField(
                      controller: c.judul,
                      decoration: const InputDecoration(
                        hintText: 'Maintenance ODP Mawar',
                      ),
                    ),
                  ),
                  Kolom(
                    label: 'Isi notifikasi',
                    child: TextField(
                      controller: c.isi,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText:
                            'Jaringan akan mati sementara untuk perbaikan.',
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      tombolWaktu(
                        c.kategori.value == 'MAINTENANCE'
                            ? 'Mulai (wajib)'
                            : 'Mulai',
                        c.mulai.value,
                        true,
                      ),
                      const SizedBox(width: 10),
                      tombolWaktu('Selesai', c.selesai.value, false),
                    ],
                  ),
                  TombolUtama(
                    label: 'Kirim Broadcast',
                    ikon: Icons.send,
                    sibuk: c.sibuk.value,
                    onPressed: c.kirim,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const JudulBagian('Riwayat broadcast'),
            if (c.riwayat.isEmpty)
              const Text(
                'Belum ada broadcast terkirim.',
                style: TextStyle(color: AppColors.textMuted),
              )
            else
              for (final b in c.riwayat) ...[
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              b.judul,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            kategoriBroadcast[b.kategori] ?? b.kategori,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(b.isi, style: const TextStyle(fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(
                        '${b.targetOdp ?? 'Semua pelanggan'} · ${b.jumlahPenerima} penerima · ${tanggalJam(b.dibuat)}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ),
    );
  }
}
