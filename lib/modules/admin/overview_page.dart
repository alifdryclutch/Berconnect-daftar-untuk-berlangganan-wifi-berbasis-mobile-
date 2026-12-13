import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/widgets/common.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/pelanggan_repository.dart';
import 'admin_aksi.dart';
import 'admin_shell_page.dart';
import 'admin_widgets.dart';

const filterStatus = {
  null: 'Semua',
  'AKTIF': 'Aktif',
  'ISOLIR': 'Isolir',
  'MENUNGGU_PEMASANGAN': 'Menunggu Pemasangan',
  'PAUSE': 'Pause',
  'BERHENTI': 'Berhenti',
};

class OverviewController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final kpi = Rxn<RingkasanAdmin>();
  final belumDibaca = 0.obs;
  final hasil = <PelangganDetail>[].obs;
  final kata = TextEditingController();
  final status = RxnString();
  final mencari = false.obs;
  Timer? _jeda;

  @override
  Future<void> load() async {
    final r = await Future.wait([
      _repo.ringkasan(),
      _cari(),
      Get.find<PelangganRepository>().jumlahBelumDibaca(),
    ]);
    kpi.value = r[0] as RingkasanAdmin;
    belumDibaca.value = r[2] as int;
  }

  @override
  Future<void> saatNotifikasiBaru() async => belumDibaca.value =
      await Get.find<PelangganRepository>().jumlahBelumDibaca();

  Future<void> _cari() async => hasil.value = await _repo.cariPelanggan(
    kata: kata.text.trim().isEmpty ? null : kata.text.trim(),
    statusJaringan: status.value,
  );

  /// Pencarian instan saat mengetik (US-09: < 1,5 detik).
  void ketik(String _) {
    _jeda?.cancel();
    _jeda = Timer(const Duration(milliseconds: 400), cari);
  }

  Future<void> cari() async {
    mencari.value = true;
    await jalankan(_cari);
    mencari.value = false;
  }

  void filter(String? s) {
    status.value = s;
    cari();
  }

  Future<void> buka(String rute, [Object? args]) async {
    await Get.toNamed(rute, arguments: args);
    muat();
  }

  Future<void> ubahStatus(PelangganDetail p) async {
    if (await ubahStatusPelanggan(p.userId, p.nama, p.data.statusJaringan)) {
      muat();
    }
  }

  @override
  void onClose() {
    _jeda?.cancel();
    kata.dispose();
    super.onClose();
  }
}

/// Mockup 27 — Overview & Pencarian.
class OverviewPage extends GetView<OverviewController> {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final user = Get.find<Session>().user.value;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Overview & Pencarian'),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'Notifikasi',
              onPressed: () => c.buka('/notifikasi'),
              icon: Badge(
                isLabelVisible: c.belumDibaca.value > 0,
                label: Text('${c.belumDibaca.value}'),
                child: const Icon(Icons.notifications_none),
              ),
            ),
          ),
        ],
      ),
      body: Muat(
        controller: c,
        builder: () {
          final k = c.kpi.value!;
          return IsiLayar(
            onRefresh: c.muat,
            children: [
              Row(
                children: [
                  AvatarInisial(inisial(user?.nama ?? 'A')),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.nama ?? '-',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const Text(
                          'Admin',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  KotakKpi(
                    k.totalPelanggan,
                    'Total',
                    onTap: () => c.filter(null),
                  ),
                  const SizedBox(width: 8),
                  KotakKpi(
                    k.lunas,
                    'Lunas',
                    warna: AppColors.success,
                    onTap: () => c.filter('AKTIF'),
                  ),
                  const SizedBox(width: 8),
                  KotakKpi(
                    k.isolir,
                    'Isolir',
                    warna: AppColors.danger,
                    onTap: () => c.filter('ISOLIR'),
                  ),
                  const SizedBox(width: 8),
                  KotakKpi(
                    k.pendingVerifikasi,
                    'Pending',
                    warna: AppColors.warning,
                    onTap: () => Get.find<AdminShellController>().pindah(1),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: c.kata,
                onChanged: c.ketik,
                onSubmitted: (_) => c.cari(),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Cari Nama / No HP / ID / ODP / Alamat',
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final e in filterStatus.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(e.value),
                          selected: c.status.value == e.key,
                          onSelected: (_) => c.filter(e.key),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Hasil pencarian · ${c.hasil.length} pelanggan',
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                  if (c.mencari.value) ...[
                    const SizedBox(width: 8),
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              if (c.hasil.isEmpty)
                const KosongView(
                  ikon: Icons.person_search_outlined,
                  judul: 'Tidak ada pelanggan',
                  pesan: 'Coba kata kunci atau filter status lain.',
                )
              else
                for (final p in c.hasil.take(20)) ...[
                  KartuPelangganAdmin(
                    p: p,
                    onDetail: () => c.buka('/admin/pelanggan', p.userId),
                    onEdit: () => c.buka('/admin/pelanggan/edit', p.userId),
                    onStatus:
                        const [
                          'AKTIF',
                          'ISOLIR',
                          'PAUSE',
                        ].contains(p.data.statusJaringan)
                        ? () => c.ubahStatus(p)
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 8),
              const JudulBagian('Pintasan pengelolaan'),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 3.2,
                children: [
                  _Pintasan(
                    'Pendaftar Baru',
                    k.menungguPemasangan,
                    () => c.buka('/admin/pendaftar'),
                  ),
                  _Pintasan(
                    'Persetujuan H-3',
                    k.pengajuanMenunggu,
                    () => c.buka('/admin/pengajuan'),
                  ),
                  _Pintasan(
                    'E-Billing',
                    k.pendingVerifikasi,
                    () => Get.find<AdminShellController>().pindah(1),
                  ),
                  _Pintasan(
                    'Broadcast',
                    0,
                    () => Get.find<AdminShellController>().pindah(3),
                  ),
                  _Pintasan(
                    'Laporan Keuangan',
                    0,
                    () => c.buka('/admin/laporan'),
                  ),
                  _Pintasan('Kelola Paket', 0, () => c.buka('/admin/paket')),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Pintasan extends StatelessWidget {
  const _Pintasan(this.label, this.angka, this.onTap);

  final String label;
  final int angka;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          LencanaAngka(angka),
        ],
      ),
    );
  }
}
