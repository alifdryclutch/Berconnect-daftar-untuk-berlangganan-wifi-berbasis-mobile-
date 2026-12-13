import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models/admin_models.dart';
import '../../data/models/models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/admin_repository.dart';
import '../teknisi/teknisi_widgets.dart' show judulTiket;

class TeknisiAdminController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final teknisi = <TeknisiAdmin>[].obs;
  final tiket = <Tiket>[].obs;
  final cari = ''.obs;
  final hanyaOnline = false.obs;

  List<TeknisiAdmin> get tersaring => teknisi.where((t) {
    final k = cari.value.toLowerCase();
    final cocok =
        k.isEmpty ||
        t.teknisi.nama.toLowerCase().contains(k) ||
        t.teknisi.sektor.toLowerCase().contains(k);
    return cocok && (!hanyaOnline.value || t.teknisi.status == 'ONLINE');
  }).toList();

  @override
  Future<void> load() async {
    final r = await Future.wait([_repo.daftarTeknisi(), _repo.tiketBerjalan()]);
    teknisi.value = r[0] as List<TeknisiAdmin>;
    tiket.value = r[1] as List<Tiket>;
  }

  Future<void> buka(String rute, Object? args) async {
    await Get.toNamed(rute, arguments: args);
    muat();
  }
}

/// Mockup 32 — Teknisi & Penugasan.
class TeknisiAdminPage extends GetView<TeknisiAdminController> {
  const TeknisiAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Teknisi & Penugasan'),
        actions: [
          TextButton.icon(
            onPressed: () => c.buka('/admin/teknisi/form', null),
            icon: const Icon(Icons.person_add_alt),
            label: const Text('Tambah'),
          ),
        ],
      ),
      body: Muat(
        controller: c,
        builder: () {
          final tanpaTeknisi = c.tiket.where((t) => t.teknisi == null).length;
          return IsiLayar(
            onRefresh: c.muat,
            children: [
              TextField(
                onChanged: (v) => c.cari.value = v,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Cari nama teknisi / sektor',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Semua'),
                    selected: !c.hanyaOnline.value,
                    onSelected: (_) => c.hanyaOnline.value = false,
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Online saja'),
                    selected: c.hanyaOnline.value,
                    onSelected: (_) => c.hanyaOnline.value = true,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (c.tersaring.isEmpty)
                const KosongView(
                  ikon: Icons.engineering_outlined,
                  judul: 'Tidak ada teknisi',
                  pesan:
                      'Tambah akun teknisi dengan tombol Tambah di kanan atas.',
                )
              else
                for (final t in c.tersaring) ...[
                  AppCard(
                    onTap: () => c.buka('/admin/teknisi/form', t),
                    child: Row(
                      children: [
                        AvatarInisial(inisial(t.teknisi.nama)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.teknisi.nama,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '${t.teknisi.sektor} · Rating ${t.teknisi.rating > 0 ? t.teknisi.rating.toStringAsFixed(1) : '-'}',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  StatusBadge(
                                    t.aktif
                                        ? statusTeknisiInfo(t.teknisi.status)
                                        : const InfoStatus(
                                            'Nonaktif',
                                            AppColors.danger,
                                            AppColors.dangerSoft,
                                          ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${t.tiketTerbuka} tiket berjalan',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 10),
              JudulBagian('Penugasan aktif (${c.tiket.length})'),
              if (tanpaTeknisi > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InfoBox(
                    nada: Nada.peringatan,
                    pesan:
                        '$tanpaTeknisi tiket ditolak teknisi dan belum ada penggantinya.',
                  ),
                ),
              if (c.tiket.isEmpty)
                const KosongView(
                  ikon: Icons.task_alt,
                  judul: 'Tidak ada tiket berjalan',
                  pesan: 'Tiket yang sedang menunggu atau diproses tampil di sini.',
                )
              else
                for (final t in c.tiket) ...[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        const SizedBox(height: 6),
                        Text(
                          '${t.namaPelanggan ?? '-'} · ${judulTiket(t)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t.alamat,
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t.teknisi == null
                              ? 'Belum ada teknisi (ditolak)'
                              : t.status == 'MENUNGGU'
                              ? 'Menunggu diterima ${t.teknisi!.nama} · ${tanggalJam(t.createdAt)}'
                              : 'Ditangani ${t.teknisi!.nama} · ${durasiTeks(t.durasi!)}',
                          style: TextStyle(
                            color: t.teknisi == null
                                ? AppColors.danger
                                : AppColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(42),
                          ),
                          onPressed: () => c.buka('/admin/tiket', t.id),
                          child: Text(
                            t.teknisi == null
                                ? 'Tugaskan Teknisi'
                                : 'Pantau Tiket',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
      ),
    );
  }
}
