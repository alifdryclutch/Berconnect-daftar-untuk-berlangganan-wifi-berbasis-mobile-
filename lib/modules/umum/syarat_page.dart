import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/widgets/common.dart';
import '../../data/repositories/pelanggan_repository.dart';

class SyaratController extends BaseController {
  final teks = ''.obs;
  final namaUsaha = ''.obs;

  @override
  Future<void> load() async {
    final p = await Get.find<PelangganRepository>().pengaturan();
    teks.value = p.teksSyarat;
    namaUsaha.value = p.namaUsaha;
  }
}

/// Mockup 24 — Syarat & Ketentuan (teks diatur admin di Pengaturan).
class SyaratPage extends GetView<SyaratController> {
  const SyaratPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Syarat & Ketentuan')),
      body: Muat(
        controller: c,
        builder: () => IsiLayar(
          children: [
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: AppColors.primary,
                    size: 32,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Ketentuan layanan',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    c.namaUsaha.value,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Divider(),
                  ),
                  Text(
                    c.teks.value.isEmpty
                        ? 'Teks ketentuan belum tersedia.'
                        : c.teks.value,
                    style: const TextStyle(height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
