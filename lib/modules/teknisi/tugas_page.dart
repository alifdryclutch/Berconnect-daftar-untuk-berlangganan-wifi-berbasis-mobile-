import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../../data/repositories/pelanggan_repository.dart';
import '../../data/repositories/teknisi_repository.dart';
import 'teknisi_aksi.dart';
import 'teknisi_widgets.dart';

class TugasController extends BaseController {
  final _repo = Get.find<TeknisiRepository>();
  final session = Get.find<Session>();

  final tiket = <Tiket>[].obs;
  final ringkasan = Rxn<RingkasanTugas>();
  final belumDibaca = 0.obs;
  final riwayat = false.obs;

  List<Tiket> get berjalan => tiket.where((t) => t.terbuka).toList()
    ..sort(
      (a, b) => a.status == b.status ? 0 : (a.status == 'MENUNGGU' ? -1 : 1),
    );
  List<Tiket> get selesai => tiket.where((t) => !t.terbuka).toList();

  @override
  Future<void> load() async {
    final r = await Future.wait([
      _repo.tiketSaya(),
      _repo.ringkasan(),
      Get.find<PelangganRepository>().jumlahBelumDibaca(),
    ]);
    tiket.value = r[0] as List<Tiket>;
    ringkasan.value = r[1] as RingkasanTugas;
    belumDibaca.value = r[2] as int;
  }

  @override
  Future<void> saatNotifikasiBaru() async => belumDibaca.value =
      await Get.find<PelangganRepository>().jumlahBelumDibaca();

  Future<void> buka(Tiket t) async {
    await Get.toNamed('/teknisi/tiket', arguments: t.id);
    muat();
  }

  Future<void> aksi(Future<bool> Function() f) async {
    if (await f()) muat();
  }

  Future<void> notifikasi() async {
    await Get.toNamed('/notifikasi');
    muat();
  }
}

/// Mockup 25 — Dashboard Tugas Saya.
class TugasPage extends GetView<TugasController> {
  const TugasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Row(
          children: [
            Icon(Icons.wifi, color: AppColors.primary),
            SizedBox(width: 10),
            Text('Tugas Saya'),
          ],
        ),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'Notifikasi',
              onPressed: c.notifikasi,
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
          final u = c.session.user.value!;
          final tk = u.teknisi!;
          final r = c.ringkasan.value!;
          final daftar = c.riwayat.value ? c.selesai : c.berjalan;
          return IsiLayar(
            onRefresh: c.muat,
            children: [
              Row(
                children: [
                  AvatarInisial(inisial(u.nama)),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        u.nama,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        '${tk.sektor} · Rating ${tk.rating > 0 ? tk.rating.toStringAsFixed(1) : '-'}',
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const KartuStatusTeknisi(),
              const SizedBox(height: 12),
              Row(
                children: [
                  _Angka(r.tiketAktif, 'Tiket aktif'),
                  const SizedBox(width: 12),
                  _Angka(r.selesaiHariIni, 'Selesai hari ini'),
                ],
              ),
              const SizedBox(height: 20),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text('Ditangani (${c.berjalan.length})'),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Riwayat (${c.selesai.length})'),
                  ),
                ],
                selected: {c.riwayat.value},
                onSelectionChanged: (s) => c.riwayat.value = s.first,
              ),
              const SizedBox(height: 16),
              if (daftar.isEmpty)
                KosongView(
                  ikon: c.riwayat.value ? Icons.history : Icons.task_alt,
                  judul: c.riwayat.value
                      ? 'Belum ada riwayat'
                      : 'Tidak ada tiket berjalan',
                  pesan: c.riwayat.value
                      ? 'Tiket yang sudah selesai tampil di sini.'
                      : (tk.status == 'ONLINE'
                            ? 'Tiket baru dari pelanggan akan muncul di sini.'
                            : 'Nyalakan status Online agar pelanggan bisa memilih Anda.'),
                )
              else
                for (final t in daftar) ...[
                  KartuTiketTeknisi(
                    t: t,
                    onBuka: () => c.buka(t),
                    aksi: t.status == 'MENUNGGU'
                        ? Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.danger,
                                    side: const BorderSide(
                                      color: Color(0xFFFCA5A5),
                                    ),
                                  ),
                                  onPressed: () => c.aksi(() => tolakTiket(t)),
                                  child: const Text('Tolak'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: FilledButton(
                                  onPressed: () => c.aksi(() => terimaTiket(t)),
                                  child: const Text('Terima Tiket'),
                                ),
                              ),
                            ],
                          )
                        : FilledButton(
                            onPressed: () => c.aksi(() => kerjakanTiket(t)),
                            child: const Text('Kerjakan Tiket'),
                          ),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka(this.angka, this.label);

  final int angka;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$angka',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
        ],
      ),
    ),
  );
}
