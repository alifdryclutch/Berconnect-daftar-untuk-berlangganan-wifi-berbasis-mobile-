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
import '../../data/repositories/pelanggan_repository.dart';
import '../umum/kontak_admin.dart';
import 'admin_aksi.dart';

class PelangganDetailController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final int id = Get.arguments as int;

  final detail = Rxn<PelangganDetail>();
  final log = <LogAktivitas>[].obs;
  final pemasangan = Rxn<Tiket>();
  final hariIni = Rxn<DateTime>();

  @override
  Future<void> load() async {
    final r = await Future.wait([
      _repo.pelangganDetail(id),
      _repo.logPelanggan(id),
      Get.find<PelangganRepository>().pengaturan(),
    ]);
    detail.value = r[0] as PelangganDetail;
    log.value = r[1] as List<LogAktivitas>;
    hariIni.value = (r[2] as Pengaturan).hariIni;
    pemasangan.value = detail.value!.riwayatPerbaikan
        .where((t) => t.jenis == 'PEMASANGAN' && t.status != 'DIBATALKAN')
        .firstOrNull;
  }

  Future<void> aksi(Future<bool> Function() f) async {
    if (await f()) muat();
  }

  Future<void> edit() async {
    await Get.toNamed('/admin/pelanggan/edit', arguments: id);
    muat();
  }

  Future<void> verifikasiLokasi() async {
    final ok = await jalankan(() async {
      await _repo.verifikasiLokasi(id);
      return true;
    }, pesanSukses: 'Lokasi terverifikasi.');
    if (ok == true) muat();
  }
}

/// Mockup 28 — Detail finansial pelanggan (+ aktivasi pelanggan baru & log aktivitas).
class PelangganDetailPage extends GetView<PelangganDetailController> {
  const PelangganDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Finansial Pelanggan')),
      body: Muat(
        controller: c,
        builder: () {
          final p = c.detail.value!;
          final d = p.data;
          final t = p.tagihanBerjalan;
          return IsiLayar(
            onRefresh: c.muat,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AvatarInisial(inisial(p.nama)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.nama,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                d.kode,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (p.noWa != null)
                          IconButton(
                            tooltip: 'Chat WhatsApp',
                            onPressed: () => bukaWhatsApp(
                              p.noWa!,
                              pesan: 'Halo ${p.nama}, ',
                            ),
                            icon: const Icon(
                              Icons.chat_outlined,
                              color: AppColors.success,
                            ),
                          ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(),
                    ),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Status jaringan',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                        StatusBadge(statusJaringan(d.statusJaringan)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    BarisInfo('Paket', d.paket.nama),
                    if (d.paketBerikutnya != null)
                      BarisInfo('Paket berikutnya', d.paketBerikutnya!.nama),
                    BarisInfo(
                      'ODP',
                      d.odp == null
                          ? 'Belum diisi'
                          : '${d.odp} · Port ${d.port ?? '-'}',
                    ),
                    BarisInfo(
                      'Router',
                      d.router == null
                          ? '-'
                          : '${d.router} (SN ${d.serialNumber ?? '-'})',
                    ),
                    BarisInfo('WhatsApp', p.noWa ?? '-'),
                    BarisInfo('Email', p.email),
                    BarisInfo('Alamat', '${d.alamatLengkap} · ${d.patokan}'),
                    if (d.berhentiPada != null)
                      BarisInfo('Berhenti pada', tanggal(d.berhentiPada)),
                    if (d.statusVerifikasiLokasi != 'TERVERIFIKASI') ...[
                      const SizedBox(height: 8),
                      InfoBox(
                        nada: Nada.peringatan,
                        judul: 'Lokasi belum diverifikasi',
                        pesan: 'Alamat baru/berubah perlu dicek ulang sebelum dipakai teknisi.',
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: c.verifikasiLokasi,
                        child: const Text('Tandai Terverifikasi'),
                      ),
                    ],
                  ],
                ),
              ),
              if (d.statusJaringan == 'MENUNGGU_PEMASANGAN') ...[
                const SizedBox(height: 16),
                _KartuAktivasi(c: c, p: p),
              ],
              if (t != null) ...[
                const SizedBox(height: 16),
                _KartuTagihanBerjalan(c: c, t: t),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: c.edit,
                      child: const Text('Edit Profil'),
                    ),
                  ),
                  if (const [
                    'AKTIF',
                    'ISOLIR',
                    'PAUSE',
                  ].contains(d.statusJaringan)) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: d.statusJaringan == 'AKTIF'
                              ? AppColors.danger
                              : AppColors.success,
                        ),
                        onPressed: () => c.aksi(
                          () => ubahStatusPelanggan(
                            p.userId,
                            p.nama,
                            d.statusJaringan,
                          ),
                        ),
                        child: Text(
                          d.statusJaringan == 'AKTIF'
                              ? 'Suspend / Isolir'
                              : 'Aktifkan',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                d.statusJaringan == 'AKTIF'
                    ? 'Jaringan sedang aktif. Aksi Aktifkan hanya tersedia jika jaringan terisolir.'
                    : 'Mengaktifkan tanpa pembayaran wajib disertai alasan dan tercatat di log.',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              if (const ['AKTIF', 'ISOLIR', 'PAUSE'].contains(d.statusJaringan))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    onPressed: () =>
                        c.aksi(() => hentikanLangganan(p.userId, p.nama)),
                    child: const Text('Hentikan langganan'),
                  ),
                ),
              const SizedBox(height: 8),
              const JudulBagian('Riwayat tagihan'),
              if (p.riwayatTagihan.isEmpty)
                const Text(
                  'Belum ada tagihan.',
                  style: TextStyle(color: AppColors.textMuted),
                )
              else
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      for (final x in p.riwayatTagihan)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            bulanTahun(x.periode),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text('${x.nomor} · ${rupiah(x.jumlah)}'),
                          trailing: StatusBadge(statusTagihan(x.status)),
                          onTap: x.buktiUrl == null
                              ? null
                              : () => lihatBukti(x),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              const JudulBagian('Riwayat tiket'),
              if (p.riwayatPerbaikan.isEmpty)
                const Text(
                  'Belum ada tiket.',
                  style: TextStyle(color: AppColors.textMuted),
                )
              else
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      for (final x in p.riwayatPerbaikan)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            labelKendala(x.jenisKendala),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${x.nomor} · ${x.teknisi?.nama ?? 'belum ditugaskan'}',
                          ),
                          trailing: StatusBadge(statusTiket(x.status)),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              const JudulBagian('Log aktivitas'),
              if (c.log.isEmpty)
                const Text(
                  'Belum ada aktivitas manual.',
                  style: TextStyle(color: AppColors.textMuted),
                )
              else
                for (final l in c.log)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${tanggalJam(l.waktu)} · ${l.aksi.replaceAll('_', ' ')}'
                      '${l.oleh == null ? '' : ' oleh ${l.oleh}'}\n${l.keterangan}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _KartuTagihanBerjalan extends StatelessWidget {
  const _KartuTagihanBerjalan({required this.c, required this.t});

  final PelangganDetailController c;
  final Tagihan t;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.nomor,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                  StatusBadge(statusTagihan(t.status)),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                rupiah(t.jumlah),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Periode ${bulanTahun(t.periode)}',
                style: const TextStyle(color: AppColors.textMuted),
              ),
              BarisInfo(
                'Jatuh tempo',
                '${tanggal(t.jatuhTempo)} · ${t.sisaHari >= 0 ? 'sisa ${t.sisaHari} hari' : 'lewat ${-t.sisaHari} hari'}',
              ),
              if (t.alasanTolak != null)
                BarisInfo('Alasan tolak', t.alasanTolak!),
              if (t.status == 'MENUNGGU_VERIFIKASI') ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () => lihatBukti(t),
                        child: const Text('Lihat Bukti'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () => c.aksi(() => setujuiBayar(t)),
                        child: const Text('Approve'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          foregroundColor: AppColors.danger,
                        ),
                        onPressed: () => c.aksi(() => tolakBayar(t)),
                        child: const Text('Reject'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (t.status == 'MENUNGGU_VERIFIKASI') ...[
          const SizedBox(height: 12),
          const InfoBox(
            nada: Nada.peringatan,
            judul: 'Periksa mutasi sebelum approve',
            pesan: 'Cocokkan bukti dengan mutasi rekening usaha sebelum menyetujui.',
          ),
        ],
      ],
    );
  }
}

/// Alur aktivasi pelanggan baru (PERBAIKAN_MOCKUP 1.2).
class _KartuAktivasi extends StatelessWidget {
  const _KartuAktivasi({required this.c, required this.p});

  final PelangganDetailController c;
  final PelangganDetail p;

  @override
  Widget build(BuildContext context) {
    final tk = c.pemasangan.value;
    final siap =
        p.data.odp != null && p.data.port != null && p.data.router != null;
    final langkah = [
      ('Pendaftaran diterima', true),
      (
        tk == null
            ? 'Teknisi pemasangan belum ditugaskan'
            : 'Ditugaskan ke ${tk.teknisi?.nama ?? '-'} (${statusTiket(tk.status).label})',
        tk != null,
      ),
      ('Pemasangan selesai & data teknis terisi', siap),
      ('Aktivasi layanan', false),
    ];
    return AppCard(
      garis: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Aktivasi pelanggan baru',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          for (final (teks, ok) in langkah)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Icon(
                    ok ? Icons.check_circle : Icons.radio_button_unchecked,
                    size: 18,
                    color: ok ? AppColors.success : AppColors.border,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(teks)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          if (!siap)
            OutlinedButton.icon(
              onPressed: () => c.aksi(
                () => tugaskanPemasangan(
                  p.userId,
                  tiketId: tk != null && tk.terbuka ? tk.id : null,
                ),
              ),
              icon: const Icon(Icons.engineering_outlined),
              label: Text(
                tk != null && tk.terbuka
                    ? 'Alihkan Teknisi'
                    : 'Tugaskan Teknisi',
              ),
            ),
          const SizedBox(height: 8),
          TombolUtama(
            label: 'Aktivasi Layanan',
            ikon: Icons.power_settings_new,
            onPressed: siap
                ? () => c.aksi(
                    () => aktivasiPelanggan(
                      context,
                      p.userId,
                      p.nama,
                      c.hariIni.value!,
                    ),
                  )
                : null,
          ),
          if (!siap)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Aktivasi bisa dilakukan setelah teknisi mengisi ODP, Port, dan Router.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
