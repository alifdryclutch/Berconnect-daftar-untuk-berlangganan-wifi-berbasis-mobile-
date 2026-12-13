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
import 'admin_dialogs.dart';

class PengajuanAdminController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final daftar = <Pengajuan>[].obs;
  final menunggu = true.obs;
  final jenis = RxnString();

  @override
  Future<void> load() async {
    final semua = await _repo.daftarPengajuan(
      status: menunggu.value ? 'MENUNGGU' : null,
      jenis: jenis.value,
    );
    daftar.value = menunggu.value
        ? semua
        : semua.where((x) => x.status != 'MENUNGGU').toList();
  }

  void tab(bool m) {
    menunggu.value = m;
    muat();
  }

  void filterJenis(String? j) {
    jenis.value = j;
    muat();
  }

  Future<void> setujui(Pengajuan pg) async {
    final ya = await konfirmasi(
      ikon: Icons.task_alt,
      judul: 'Setujui ${jenisPengajuanLabel[pg.jenis]}?',
      pesan: switch (pg.jenis) {
        'GANTI_PAKET' => 'Paket baru berlaku mulai periode berikutnya.',
        'PAUSE' => 'Layanan dijeda sesuai tanggal; jatuh tempo digeser sebanyak durasi pause.',
        _ => 'Layanan berakhir pada tanggal jatuh tempo pelanggan.',
      },
      labelYa: 'Ya, Approve',
    );
    if (!ya) return;
    final ok = await jalankan(() async {
      await _repo.setujuiPengajuan(pg.id);
      return true;
    }, pesanSukses: 'Pengajuan disetujui.');
    if (ok == true) muat();
  }

  Future<void> tolak(Pengajuan pg) async {
    final alasan = await mintaAlasan(
      judul: 'Tolak pengajuan?',
      labelTombol: 'Tolak',
      hint: 'Isi alasan penolakan',
    );
    if (alasan == null) return;
    final ok = await jalankan(() async {
      await _repo.tolakPengajuan(pg.id, alasan);
      return true;
    }, pesanSukses: 'Pengajuan ditolak.');
    if (ok == true) muat();
  }
}

/// Mockup 30 — Persetujuan langganan H-3.
class PengajuanAdminPage extends GetView<PengajuanAdminController> {
  const PengajuanAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Persetujuan Langganan H-3')),
      body: Muat(
        controller: c,
        builder: () => IsiLayar(
          onRefresh: c.muat,
          children: [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: true, label: Text('Menunggu')),
                  ButtonSegment(value: false, label: Text('Diproses')),
                ],
                selected: {c.menunggu.value},
                onSelectionChanged: (s) => c.tab(s.first),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: c.jenis.value,
              isExpanded: true,
              items: const [
                DropdownMenuItem(
                  value: null,
                  child: Text('Jenis: Ganti Paket / Pause / Berhenti'),
                ),
                DropdownMenuItem(
                  value: 'GANTI_PAKET',
                  child: Text('Ganti Paket'),
                ),
                DropdownMenuItem(value: 'PAUSE', child: Text('Pause / Libur')),
                DropdownMenuItem(
                  value: 'BERHENTI',
                  child: Text('Berhenti Langganan'),
                ),
              ],
              onChanged: c.filterJenis,
            ),
            const SizedBox(height: 16),
            if (c.daftar.isEmpty)
              KosongView(
                ikon: Icons.inbox_outlined,
                judul: c.menunggu.value
                    ? 'Tidak ada pengajuan menunggu'
                    : 'Belum ada pengajuan diproses',
                pesan: 'Pengajuan ganti paket, pause, dan berhenti dari pelanggan tampil di sini.',
              )
            else
              for (final pg in c.daftar) ...[
                _KartuPengajuan(pg: pg, c: c),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _KartuPengajuan extends StatelessWidget {
  const _KartuPengajuan({required this.pg, required this.c});

  final Pengajuan pg;
  final PengajuanAdminController c;

  @override
  Widget build(BuildContext context) {
    final p = pg.pelanggan!;
    final jt = pg.jatuhTempoSaatPengajuan;
    final selisih = jt?.difference(pg.tanggalPengajuan).inDays;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  jenisPengajuanLabel[pg.jenis] ?? pg.jenis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (pg.status == 'MENUNGGU')
                StatusBadge(
                  pg.validH3 == true
                      ? const InfoStatus(
                          'Valid H-3',
                          AppColors.success,
                          AppColors.successSoft,
                        )
                      : const InfoStatus(
                          'Lewat H-3',
                          AppColors.danger,
                          AppColors.dangerSoft,
                        ),
                )
              else
                StatusBadge(statusPengajuan(pg.status)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${p.nama} · ${p.kode}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          if (pg.jenis == 'GANTI_PAKET' &&
              pg.paketTujuan != null &&
              pg.paketSaatIni != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Perubahan(pg.paketSaatIni!.nama, pg.paketTujuan!.nama),
                _Perubahan(
                  rupiah(pg.paketSaatIni!.harga),
                  '${rupiah(pg.paketTujuan!.harga)} / bulan',
                ),
              ],
            ),
          if (pg.jenis == 'PAUSE')
            Text(
              '${tanggal(pg.tanggalMulai)} – ${tanggal(pg.tanggalSelesai)} '
              '(${pg.tanggalSelesai!.difference(pg.tanggalMulai!).inDays + 1} hari)',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(),
          ),
          BarisInfo('Diajukan', tanggal(pg.tanggalPengajuan), tebal: true),
          BarisInfo('Jatuh tempo', tanggal(jt), tebal: true),
          BarisInfo('Batas H-3', tanggal(pg.batasH3), tebal: true),
          if (selisih != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Diajukan $selisih hari sebelum jatuh tempo.',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ),
          if (pg.alasan.isNotEmpty) BarisInfo('Alasan pelanggan', pg.alasan),
          if (pg.alasanTolak != null)
            BarisInfo('Alasan tolak', pg.alasanTolak!),
          if (pg.status == 'MENUNGGU') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                    ),
                    onPressed: () => c.tolak(pg),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => c.setujui(pg),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// "A → B" dengan ikon panah (karakter → tidak tersedia di font Roboto).
class _Perubahan extends StatelessWidget {
  const _Perubahan(this.dari, this.ke);

  final String dari;
  final String ke;

  @override
  Widget build(BuildContext context) {
    const gaya = TextStyle(
      color: AppColors.primary,
      fontWeight: FontWeight.w700,
      fontSize: 15,
    );
    return Text.rich(
      TextSpan(
        style: gaya,
        children: [
          TextSpan(text: '$dari '),
          const WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(
              Icons.arrow_forward,
              size: 16,
              color: AppColors.primary,
            ),
          ),
          TextSpan(text: ' $ke'),
        ],
      ),
    );
  }
}
