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

class PaketController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final paket = <Paket>[].obs;

  @override
  Future<void> load() async => paket.value = await _repo.semuaPaket();

  Future<void> form([Paket? p]) async {
    final nama = TextEditingController(text: p?.nama);
    final mbps = TextEditingController(text: p?.kecepatanMbps.toString());
    final harga = TextEditingController(text: p?.harga.toString());
    final aktif = (p?.aktif ?? true).obs;
    final key = GlobalKey<FormState>();
    String? angka(String? v) =>
        (int.tryParse(v ?? '') ?? 0) > 0 ? null : 'Isi angka > 0';

    final simpan = await Get.bottomSheet<bool>(
      Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.viewInsetsOf(Get.context!).bottom,
        ),
        child: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                p == null ? 'Tambah Paket' : 'Edit Paket',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Kolom(
                label: 'Nama paket',
                child: TextFormField(
                  controller: nama,
                  decoration: const InputDecoration(hintText: 'Home 100 Mbps'),
                  validator: (v) => wajibDiisi(v, 'Nama paket'),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Kolom(
                      label: 'Kecepatan (Mbps)',
                      child: TextFormField(
                        controller: mbps,
                        keyboardType: TextInputType.number,
                        inputFormatters: hanyaAngka,
                        validator: angka,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Kolom(
                      label: 'Harga / bulan (Rp)',
                      child: TextFormField(
                        controller: harga,
                        keyboardType: TextInputType.number,
                        inputFormatters: hanyaAngka,
                        validator: angka,
                      ),
                    ),
                  ),
                ],
              ),
              Obx(
                () => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aktif (bisa dipilih pelanggan)'),
                  value: aktif.value,
                  onChanged: (v) => aktif.value = v,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () {
                  if (key.currentState!.validate()) tutupHalaman(true);
                },
                child: const Text('Simpan Paket'),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
    if (simpan == true) {
      final ok = await jalankan(
        () async {
          await _repo.simpanPaket({
            'nama': nama.text.trim(),
            'kecepatanMbps': int.parse(mbps.text),
            'harga': int.parse(harga.text),
            'aktif': aktif.value,
          }, id: p?.id);
          return true;
        },
        pesanSukses:
            'Paket disimpan. Harga baru berlaku untuk tagihan berikutnya.',
      );
      if (ok == true) muat();
    }
    for (final t in [nama, mbps, harga]) {
      t.dispose();
    }
  }
}

/// Kelola Paket & Harga (use case BRD "Mengelola Kategori & Paket WiFi").
class PaketPage extends GetView<PaketController> {
  const PaketPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Paket')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: c.form,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Paket'),
      ),
      body: Muat(
        controller: c,
        builder: () => IsiLayar(
          onRefresh: c.muat,
          children: [
            const InfoBox(
              pesan:
                  'Paket nonaktif tidak bisa dipilih pelanggan baru, tapi pelanggan lama tetap '
                  'memakainya. Perubahan harga berlaku pada tagihan berikutnya.',
            ),
            const SizedBox(height: 12),
            for (final p in c.paket) ...[
              AppCard(
                onTap: () => c.form(p),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.nama,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '${p.kecepatanMbps} Mbps · ${rupiah(p.harga)} / bulan',
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      p.aktif
                          ? const InfoStatus(
                              'Aktif',
                              AppColors.success,
                              AppColors.successSoft,
                            )
                          : const InfoStatus(
                              'Nonaktif',
                              AppColors.neutral,
                              AppColors.neutralSoft,
                            ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.textMuted),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }
}
