import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/config.dart';
import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';

class BannerFormController extends BaseController {
  @override
  bool get muatOtomatis => false;

  final _repo = Get.find<AdminRepository>();
  final BannerAdmin? edit = Get.arguments as BannerAdmin?;

  late final judul = TextEditingController(text: edit?.judul);
  late final deskripsi = TextEditingController(text: edit?.deskripsi);
  late final urutan = TextEditingController(text: '${edit?.urutan ?? 0}');
  late final aktif = (edit?.aktif ?? true).obs;
  late final gambarUrl = RxnString(edit?.gambarUrl);
  final fileBaru = Rxn<XFile>();
  final preview = Rxn<Uint8List>();

  Future<void> pilihGambar() async {
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
    );
    if (f == null) return;
    fileBaru.value = f;
    preview.value = await f.readAsBytes();
  }

  Future<void> simpan() async {
    if (judul.text.trim().isEmpty) {
      tampilError('Judul banner wajib diisi.');
      return;
    }
    final ok = await jalankan(() async {
      final url = fileBaru.value == null
          ? gambarUrl.value
          : await _repo.upload(fileBaru.value!);
      await _repo.simpanBanner({
        'judul': judul.text.trim(),
        'deskripsi': deskripsi.text.trim(),
        'gambarUrl': url,
        'aktif': aktif.value,
        'urutan': int.tryParse(urutan.text) ?? 0,
      }, id: edit?.id);
      return true;
    }, pesanSukses: 'Banner disimpan.');
    if (ok == true) tutupHalaman();
  }

  Future<void> hapus() async {
    final ya = await konfirmasi(
      judul: 'Hapus banner?',
      pesan: edit!.judul,
      labelYa: 'Hapus',
      bahaya: true,
    );
    if (!ya) return;
    final ok = await jalankan(() async {
      await _repo.hapusBanner(edit!.id);
      return true;
    }, pesanSukses: 'Banner dihapus.');
    if (ok == true) tutupHalaman();
  }

  @override
  void onClose() {
    judul.dispose();
    deskripsi.dispose();
    urutan.dispose();
    super.onClose();
  }
}

class BannerFormPage extends GetView<BannerFormController> {
  const BannerFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(c.edit == null ? 'Tambah Banner' : 'Edit Banner'),
        actions: [
          if (c.edit != null)
            IconButton(
              tooltip: 'Hapus',
              onPressed: c.hapus,
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Obx(
            () => GestureDetector(
              onTap: c.pilihGambar,
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: c.preview.value != null
                    ? Image.memory(c.preview.value!, fit: BoxFit.cover)
                    : c.gambarUrl.value != null
                    ? Image.network(
                        AppConfig.fileUrl(c.gambarUrl.value!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Center(child: Icon(Icons.image_outlined)),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            color: AppColors.primary,
                            size: 32,
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Upload WebP / JPG (opsional)',
                            style: TextStyle(color: AppColors.primary),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Kolom(
            label: 'Judul banner',
            child: TextField(
              controller: c.judul,
              decoration: const InputDecoration(hintText: 'Promo Hari Raya'),
            ),
          ),
          Kolom(
            label: 'Deskripsi',
            child: TextField(
              controller: c.deskripsi,
              decoration: const InputDecoration(
                hintText: 'Upgrade ke 50 Mbps cuma nambah Rp20rb/bln!',
              ),
            ),
          ),
          Kolom(
            label: 'Urutan tampil (kecil = lebih dulu)',
            child: TextField(
              controller: c.urutan,
              keyboardType: TextInputType.number,
              inputFormatters: hanyaAngka,
            ),
          ),
          Obx(
            () => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Aktif (tampil di beranda pelanggan)'),
              value: c.aktif.value,
              onChanged: (v) => c.aktif.value = v,
            ),
          ),
        ],
      ),
      bottomNavigationBar: Obx(
        () => AreaTombolBawah(
          children: [
            TombolUtama(
              label: 'Simpan Banner',
              sibuk: c.sibuk.value,
              onPressed: c.simpan,
            ),
          ],
        ),
      ),
    );
  }
}
