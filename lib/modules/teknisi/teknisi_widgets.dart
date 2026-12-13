import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/session.dart';
import '../../core/widgets/common.dart';
import '../../data/models/models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/teknisi_repository.dart';
import '../umum/kontak_admin.dart';

/// Status Online/Offline teknisi — dipakai bersama di Tugas Saya, Cari, dan Profil.
class StatusTeknisiController extends BaseController {
  @override
  bool get muatOtomatis => false;

  final session = Get.find<Session>();

  bool get online => session.user.value?.teknisi?.status == 'ONLINE';

  Future<void> ubah(bool nilai) async {
    final ok = await jalankan(
      () async {
        await Get.find<TeknisiRepository>().ubahStatus(nilai);
        await session.muatUlangUser();
        return true;
      },
      pesanSukses: nilai
          ? 'Anda Online — siap menerima tiket.'
          : 'Anda Offline.',
    );
    if (ok != true) session.user.refresh();
  }
}

/// Kartu sakelar "Status Teknisi  ONLINE ⬤" (mockup 05, 25, 26).
class KartuStatusTeknisi extends StatelessWidget {
  const KartuStatusTeknisi({super.key, this.judul = 'Status Teknisi'});

  final String judul;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<StatusTeknisiController>();
    return Obx(() {
      final online = c.online;
      return AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Text(
                    'Online / Offline',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              online ? 'ONLINE' : 'OFFLINE',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: online ? AppColors.success : AppColors.textMuted,
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: online,
              activeTrackColor: AppColors.success,
              onChanged: c.sibuk.value ? null : c.ubah,
            ),
          ],
        ),
      );
    });
  }
}

String judulTiket(Tiket t) =>
    t.pemasangan ? 'Pemasangan Baru' : labelKendala(t.jenisKendala);

String lokasiTiket(Tiket t) => t.odpPelanggan == null
    ? t.alamat
    : '${t.alamat}\n${t.odpPelanggan} · Port ${t.portPelanggan ?? '-'}';

/// Kartu tiket di dashboard teknisi (mockup 25).
class KartuTiketTeknisi extends StatelessWidget {
  const KartuTiketTeknisi({
    super.key,
    required this.t,
    required this.onBuka,
    this.aksi,
  });

  final Tiket t;
  final VoidCallback onBuka;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onBuka,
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
          const SizedBox(height: 8),
          Text(
            judulTiket(t),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '${t.namaPelanggan ?? '-'} · ${t.kodePelanggan ?? ''}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            lokasiTiket(t),
            style: const TextStyle(color: AppColors.textMuted),
          ),
          if (t.terbuka) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(),
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                    ),
                    onPressed: () =>
                        bukaPeta('${t.alamat} ${t.patokan}', titik: t.titik),
                    icon: const Icon(Icons.place_outlined, size: 18),
                    label: const Text('Buka Peta'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                    ),
                    onPressed: () => Get.toNamed('/chat', arguments: t.id),
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text('Chat'),
                  ),
                ),
              ],
            ),
            if (aksi != null) ...[const SizedBox(height: 10), aksi!],
          ],
        ],
      ),
    );
  }
}
