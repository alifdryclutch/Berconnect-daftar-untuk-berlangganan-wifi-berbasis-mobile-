import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/admin_repository.dart';
import 'admin_aksi.dart';

enum FilterTagihan { menunggu, jatuhTempo, semua }

class EBillingController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final daftar = <Tagihan>[].obs;
  final filter = FilterTagihan.menunggu.obs;
  final kata = TextEditingController();
  final jumlahMenunggu = 0.obs;
  Timer? _jeda;

  @override
  Future<void> load() async {
    final cari = kata.text.trim().isEmpty ? null : kata.text.trim();
    final r = await Future.wait([
      _repo.daftarTagihan(
        status: filter.value == FilterTagihan.menunggu
            ? 'MENUNGGU_VERIFIKASI'
            : null,
        hanyaJatuhTempo: filter.value == FilterTagihan.jatuhTempo,
        cari: cari,
      ),
      _repo.daftarTagihan(status: 'MENUNGGU_VERIFIKASI'),
    ]);
    daftar.value = r[0];
    jumlahMenunggu.value = r[1].length;
  }

  void ganti(FilterTagihan f) {
    filter.value = f;
    muat();
  }

  void ketik(String _) {
    _jeda?.cancel();
    _jeda = Timer(const Duration(milliseconds: 400), muat);
  }

  Future<void> aksi(Future<bool> Function() f) async {
    if (await f()) muat();
  }

  Future<void> detail(Tagihan t) async {
    await Get.toNamed('/admin/pelanggan', arguments: t.pelanggan!.userId);
    muat();
  }

  @override
  void onClose() {
    _jeda?.cancel();
    kata.dispose();
    super.onClose();
  }
}

/// Mockup 07 — Search & Verifikasi E-Billing.
class EBillingPage extends GetView<EBillingController> {
  const EBillingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Verifikasi E-Billing'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                Obx(
                  () => c.jumlahMenunggu.value == 0
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InfoBox(
                            nada: Nada.peringatan,
                            ikon: Icons.notifications_active_outlined,
                            pesan:
                                '${c.jumlahMenunggu.value} bukti bayar menunggu verifikasi',
                          ),
                        ),
                ),
                TextField(
                  controller: c.kata,
                  onChanged: c.ketik,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Cari Nama / ID / No. Tagihan / ODP',
                  ),
                ),
                const SizedBox(height: 10),
                Obx(
                  () => SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<FilterTagihan>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: FilterTagihan.menunggu,
                          label: Text('Verifikasi'),
                        ),
                        ButtonSegment(
                          value: FilterTagihan.jatuhTempo,
                          label: Text('Jatuh Tempo'),
                        ),
                        ButtonSegment(
                          value: FilterTagihan.semua,
                          label: Text('Semua'),
                        ),
                      ],
                      selected: {c.filter.value},
                      onSelectionChanged: (s) => c.ganti(s.first),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Muat(
              controller: c,
              builder: () => IsiLayar(
                onRefresh: c.muat,
                children: [
                  if (c.daftar.isEmpty)
                    KosongView(
                      ikon: Icons.task_alt,
                      judul: switch (c.filter.value) {
                        FilterTagihan.menunggu =>
                          'Tidak ada bukti yang perlu diverifikasi',
                        FilterTagihan.jatuhTempo =>
                          'Tidak ada tagihan jatuh tempo',
                        FilterTagihan.semua => 'Belum ada tagihan',
                      },
                      pesan:
                          'Daftar akan diperbarui otomatis saat ada data baru.',
                    )
                  else
                    for (final t in c.daftar) ...[
                      _KartuTagihan(t: t, c: c),
                      const SizedBox(height: 12),
                    ],
                  const InfoBox(
                    judul: 'Periksa mutasi bank sebelum approve',
                    pesan:
                        'Cocokkan mutasi rekening sebelum Approve. Approve memperbarui status lunas '
                        'dan masa aktif; Reject meminta pelanggan mengunggah ulang bukti.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuTagihan extends StatelessWidget {
  const _KartuTagihan({required this.t, required this.c});

  final Tagihan t;
  final EBillingController c;

  @override
  Widget build(BuildContext context) {
    final p = t.pelanggan!;
    final menunggu = t.status == 'MENUNGGU_VERIFIKASI';
    final sisa = t.sisaHari;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  p.kode,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
              StatusBadge(statusJaringan(p.statusJaringan)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            p.nama,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: Text(t.paket.nama)),
              Text(
                p.odp ?? '-',
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${rupiah(t.jumlah)} • ${t.nomor}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              StatusBadge(statusTagihan(t.status)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            sisa >= 0
                ? 'Jatuh tempo ${tanggal(t.jatuhTempo)} · sisa $sisa hari'
                : 'Jatuh tempo ${tanggal(t.jatuhTempo)} · lewat ${-sisa} hari',
            style: TextStyle(
              color: sisa < 0 ? AppColors.danger : AppColors.textMuted,
              fontSize: 13,
            ),
          ),
          if (t.status == 'DITOLAK' && t.alasanTolak != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Ditolak: ${t.alasanTolak}',
                style: const TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            ),
          const SizedBox(height: 12),
          if (menunggu) ...[
            Row(
              children: [
                Expanded(child: _Tombol('Lihat Bukti', () => lihatBukti(t))),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                    ),
                    onPressed: () => c.aksi(() => setujuiBayar(t)),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _Tombol(
                    'Reject',
                    () => c.aksi(() => tolakBayar(t)),
                    warna: AppColors.danger,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: _Tombol('Detail Finansial', () => c.detail(t))),
              ],
            ),
          ] else
            Row(
              children: [
                if (t.buktiUrl == null)
                  const Expanded(
                    child: Text(
                      'Belum ada bukti bayar',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  )
                else
                  Expanded(child: _Tombol('Lihat Bukti', () => lihatBukti(t))),
                const SizedBox(width: 8),
                Expanded(child: _Tombol('Detail Finansial', () => c.detail(t))),
              ],
            ),
        ],
      ),
    );
  }
}

class _Tombol extends StatelessWidget {
  const _Tombol(this.label, this.onTap, {this.warna});

  final String label;
  final VoidCallback onTap;
  final Color? warna;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(42),
      foregroundColor: warna,
      side: warna == null ? null : const BorderSide(color: Color(0xFFFCA5A5)),
    ),
    onPressed: onTap,
    child: Text(label),
  );
}
