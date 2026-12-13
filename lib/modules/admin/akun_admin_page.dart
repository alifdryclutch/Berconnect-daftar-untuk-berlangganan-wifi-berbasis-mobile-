import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/admin_models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/admin_repository.dart';

class AkunAdminController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final akun = <AkunAdmin>[].obs;
  final int saya = Get.find<Session>().user.value!.id;

  @override
  Future<void> load() async => akun.value = await _repo.daftarAdmin();

  Future<void> tambah() async {
    await Get.toNamed('/admin/teknisi/form', arguments: 'ADMIN');
    muat();
  }

  Future<void> ubahStatus(AkunAdmin a) async {
    final ya = await konfirmasi(
      judul: a.aktif ? 'Nonaktifkan ${a.nama}?' : 'Aktifkan ${a.nama}?',
      pesan: a.aktif
          ? 'Akun langsung keluar dan tidak bisa login.'
          : 'Akun bisa login kembali.',
      labelYa: a.aktif ? 'Nonaktifkan' : 'Aktifkan',
      bahaya: a.aktif,
    );
    if (!ya) return;
    final ok = await jalankan(() async {
      await _repo.ubahStatusAkun(a.id, !a.aktif);
      return true;
    }, pesanSukses: 'Status akun diperbarui.');
    if (ok == true) muat();
  }
}

/// Kelola Akun Admin (mockup 33).
class AkunAdminPage extends GetView<AkunAdminController> {
  const AkunAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Akun Admin')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: c.tambah,
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Tambah Admin'),
      ),
      body: Muat(
        controller: c,
        builder: () => IsiLayar(
          onRefresh: c.muat,
          children: [
            for (final a in c.akun) ...[
              AppCard(
                child: Row(
                  children: [
                    AvatarInisial(inisial(a.nama), radius: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.id == c.saya ? '${a.nama} (Anda)' : a.nama,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            a.email,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          StatusBadge(
                            a.aktif
                                ? const InfoStatus(
                                    'Aktif',
                                    AppColors.success,
                                    AppColors.successSoft,
                                  )
                                : const InfoStatus(
                                    'Nonaktif',
                                    AppColors.danger,
                                    AppColors.dangerSoft,
                                  ),
                          ),
                        ],
                      ),
                    ),
                    if (a.id != c.saya)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: a.aktif
                              ? AppColors.danger
                              : AppColors.success,
                        ),
                        onPressed: () => c.ubahStatus(a),
                        child: Text(a.aktif ? 'Nonaktifkan' : 'Aktifkan'),
                      ),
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
