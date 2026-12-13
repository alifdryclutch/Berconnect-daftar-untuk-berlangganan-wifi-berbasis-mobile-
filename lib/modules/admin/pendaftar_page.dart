import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/widgets/common.dart';
import '../../data/models/admin_models.dart';
import '../../data/models/models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/pelanggan_repository.dart';
import 'admin_aksi.dart';

class PendaftarController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final daftar = <PelangganDetail>[].obs;
  final pemasangan = <int, Tiket>{}.obs;
  DateTime? hariIni;

  @override
  Future<void> load() async {
    final r = await Future.wait([
      _repo.cariPelanggan(statusJaringan: 'MENUNGGU_PEMASANGAN'),
      _repo.tiketPemasangan(),
      Get.find<PelangganRepository>().pengaturan(),
    ]);
    daftar.value = r[0] as List<PelangganDetail>;
    final tiket = (r[1] as List<TiketPemasangan>).where(
      (x) => x.tiket.status != 'DIBATALKAN',
    );
    pemasangan.value = {
      for (final x in tiket.toList().reversed) x.pelangganId: x.tiket,
    };
    hariIni = (r[2] as Pengaturan).hariIni;
  }

  Future<void> aksi(Future<bool> Function() f) async {
    if (await f()) muat();
  }

  Future<void> detail(PelangganDetail p) async {
    await Get.toNamed('/admin/pelanggan', arguments: p.userId);
    muat();
  }
}

/// Layar baru (hasil review): pendaftar → tugaskan pemasangan → aktivasi.
class PendaftarPage extends GetView<PendaftarController> {
  const PendaftarPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Pendaftar Baru')),
      body: Muat(
        controller: c,
        builder: () => IsiLayar(
          onRefresh: c.muat,
          children: [
            const Text(
              'Pelanggan yang baru mendaftar. Tugaskan teknisi untuk pemasangan, lalu aktifkan '
              'layanan setelah teknisi mengisi data teknis.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            if (c.daftar.isEmpty)
              const KosongView(
                ikon: Icons.how_to_reg_outlined,
                judul: 'Tidak ada pendaftar baru',
                pesan: 'Semua pendaftar sudah diaktivasi.',
              )
            else
              for (final p in c.daftar) ...[
                _KartuPendaftar(p: p, tk: c.pemasangan[p.userId], c: c),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _KartuPendaftar extends StatelessWidget {
  const _KartuPendaftar({required this.p, required this.tk, required this.c});

  final PelangganDetail p;
  final Tiket? tk;
  final PendaftarController c;

  @override
  Widget build(BuildContext context) {
    final d = p.data;
    final siap = d.odp != null && d.port != null && d.router != null;
    final (teks, warna) = siap
        ? ('Pemasangan selesai · siap diaktivasi', AppColors.success)
        : tk == null
        ? ('Teknisi belum ditugaskan', AppColors.warning)
        : (
            '${tk!.teknisi?.nama ?? 'Teknisi'} · ${statusTiket(tk!.status).label}',
            AppColors.info,
          );
    return AppCard(
      onTap: () => c.detail(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  d.kode,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                d.paket.nama,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            p.nama,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${d.alamatLengkap} · ${d.patokan}',
            style: const TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.circle, size: 10, color: warna),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  teks,
                  style: TextStyle(color: warna, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (siap)
            FilledButton.icon(
              onPressed: () => c.aksi(
                () => aktivasiPelanggan(context, p.userId, p.nama, c.hariIni!),
              ),
              icon: const Icon(Icons.power_settings_new),
              label: const Text('Aktivasi Layanan'),
            )
          else
            OutlinedButton.icon(
              onPressed: () => c.aksi(
                () => tugaskanPemasangan(
                  p.userId,
                  tiketId: tk != null && tk!.terbuka ? tk!.id : null,
                ),
              ),
              icon: const Icon(Icons.engineering_outlined),
              label: Text(
                tk != null && tk!.terbuka
                    ? 'Alihkan Teknisi'
                    : 'Tugaskan Teknisi',
              ),
            ),
        ],
      ),
    );
  }
}
