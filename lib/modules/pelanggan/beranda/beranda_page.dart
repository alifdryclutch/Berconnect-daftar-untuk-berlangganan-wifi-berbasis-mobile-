import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/config.dart';
import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/format.dart';
import '../../../core/session.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/models.dart';
import '../../../data/models/status.dart';
import '../../../data/repositories/pelanggan_repository.dart';

class BerandaController extends BaseController {
  final _repo = Get.find<PelangganRepository>();
  final session = Get.find<Session>();

  final tagihan = Rxn<Tagihan>();
  final banner = <BannerPromo>[].obs;
  final belumDibaca = 0.obs;
  final pauseAktif = Rxn<Pengajuan>();

  Pelanggan? get p => session.user.value?.pelanggan;

  @override
  Future<void> load() async {
    await session.muatUlangUser();
    final hasil = await Future.wait([
      _repo.tagihanAktif(),
      _repo.daftarBanner(),
      _repo.jumlahBelumDibaca(),
    ]);
    tagihan.value = hasil[0] as Tagihan?;
    banner.value = hasil[1] as List<BannerPromo>;
    belumDibaca.value = hasil[2] as int;

    pauseAktif.value = null;
    if (p?.statusJaringan == 'PAUSE') {
      final semua = await _repo.pengajuanSaya();
      pauseAktif.value = semua
          .where((x) => x.jenis == 'PAUSE' && x.status == 'DISETUJUI')
          .fold<Pengajuan?>(null, (a, b) => a == null || b.id > a.id ? b : a);
    }
  }

  @override
  Future<void> saatNotifikasiBaru() async =>
      belumDibaca.value = await _repo.jumlahBelumDibaca();

  Future<void> bukaNotifikasi() async {
    await Get.toNamed('/notifikasi');
    muat();
  }

  Future<void> bayar() async {
    final t = tagihan.value;
    if (t == null) return;
    await Get.toNamed(
      t.bisaDibayar ? '/pembayaran' : '/status-pembayaran',
      arguments: t.id,
    );
    muat();
  }

  Future<void> buka(String rute) async {
    await Get.toNamed(rute);
    muat();
  }
}

/// Mockup 02 + state tambahan (Menunggu Pemasangan, Isolir, Pause, Berhenti).
class BerandaPage extends GetView<BerandaController> {
  const BerandaPage({super.key});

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
            Text('Berconnect'),
          ],
        ),
      ),
      body: Muat(
        controller: c,
        builder: () {
          final user = c.session.user.value!;
          final p = user.pelanggan!;
          return IsiLayar(
            onRefresh: c.muat,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hai, ${user.nama.split(' ').first}!',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'ID ${p.kode}',
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  _TombolLonceng(
                    jumlah: c.belumDibaca.value,
                    onTap: c.bukaNotifikasi,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _KartuStatus(c: c, p: p),
              if (c.banner.isNotEmpty) ...[
                const SizedBox(height: 16),
                _CarouselBanner(banner: c.banner),
              ],
              const SizedBox(height: 20),
              Text(
                'Apa yang Anda butuhkan?',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              _GridMenu(c: c, aktif: p.statusJaringan == 'AKTIF'),
            ],
          );
        },
      ),
    );
  }
}

class _TombolLonceng extends StatelessWidget {
  const _TombolLonceng({required this.jumlah, required this.onTap});

  final int jumlah;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.notifications_none, size: 22),
          if (jumlah > 0) ...[
            const SizedBox(width: 6),
            Text(
              '$jumlah',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KartuStatus extends StatelessWidget {
  const _KartuStatus({required this.c, required this.p});

  final BerandaController c;
  final Pelanggan p;

  @override
  Widget build(BuildContext context) {
    final t = c.tagihan.value;
    final judul = Row(
      children: [
        Expanded(
          child: Text(
            p.paket.nama,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        StatusBadge(statusJaringan(p.statusJaringan)),
      ],
    );

    final List<Widget> isi = switch (p.statusJaringan) {
      'MENUNGGU_PEMASANGAN' => [
        const Text(
          'Pendaftaran diterima',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        const _Langkah(nomor: 1, teks: 'Pendaftaran diterima', selesai: true),
        const _Langkah(nomor: 2, teks: 'Admin menugaskan teknisi pemasangan'),
        const _Langkah(nomor: 3, teks: 'Teknisi memasang perangkat di lokasi'),
        const _Langkah(
          nomor: 4,
          teks: 'Layanan diaktifkan & tagihan pertama terjadwal',
        ),
        const SizedBox(height: 8),
        const Text(
          'Kami akan mengirim notifikasi di setiap tahap.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      ],
      'BERHENTI' => [
        const Text(
          'Langganan telah berhenti',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Hubungi admin bila ingin berlangganan kembali.',
          style: TextStyle(color: AppColors.textMuted),
        ),
      ],
      'PAUSE' => [
        const Text(
          'Masa aktif langganan',
          style: TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: 4),
        const Text(
          'Layanan sedang dijeda',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.info,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          c.pauseAktif.value?.tanggalSelesai != null
              ? 'Aktif kembali ${tanggal(c.pauseAktif.value!.tanggalSelesai!.add(const Duration(days: 1)))}'
              : 'Jatuh tempo berikutnya ${tanggal(p.jatuhTempo)}',
          style: const TextStyle(color: AppColors.textMuted),
        ),
      ],
      _ => [
        // AKTIF / ISOLIR
        const Text(
          'Masa aktif langganan',
          style: TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: 4),
        Text(
          p.statusJaringan == 'ISOLIR'
              ? 'Layanan diisolir'
              : _teksSisaHari(p.sisaHari),
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: p.statusJaringan == 'ISOLIR' || (p.sisaHari ?? 1) < 0
                ? AppColors.danger
                : AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Jatuh Tempo ${tanggalPendek(p.jatuhTempo)}',
          style: const TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        if (t == null)
          const InfoBox(
            pesan: 'Belum ada tagihan. Tagihan terbit otomatis 7 hari sebelum jatuh tempo.',
          )
        else
          _TombolTagihan(t: t, onTap: c.bayar),
      ],
    };

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          judul,
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(),
          ),
          ...isi,
          if (p.berhentiPada != null && p.statusJaringan != 'BERHENTI') ...[
            const SizedBox(height: 12),
            InfoBox(
              nada: Nada.peringatan,
              pesan: 'Langganan akan berakhir pada ${tanggal(p.berhentiPada)}.',
            ),
          ],
          if (p.paketBerikutnya != null) ...[
            const SizedBox(height: 12),
            InfoBox(
              nada: Nada.sukses,
              pesan:
                  'Paket ${p.paketBerikutnya!.nama} berlaku setelah tagihan berikutnya '
                  'dilunasi.',
            ),
          ],
        ],
      ),
    );
  }

  String _teksSisaHari(int? sisa) {
    if (sisa == null) return '-';
    if (sisa > 0) return 'Sisa $sisa Hari Lagi';
    if (sisa == 0) return 'Jatuh tempo hari ini';
    return 'Lewat ${-sisa} hari';
  }
}

class _TombolTagihan extends StatelessWidget {
  const _TombolTagihan({required this.t, required this.onTap});

  final Tagihan t;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return switch (t.status) {
      'MENUNGGU_VERIFIKASI' => OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.hourglass_top, color: AppColors.warning),
        label: const Text('Pembayaran sedang diverifikasi'),
      ),
      'DITOLAK' => TombolUtama(
        label: 'Bukti ditolak — Unggah Ulang',
        ikon: Icons.upload,
        warna: AppColors.danger,
        onPressed: onTap,
      ),
      _ => TombolUtama(
        label: 'Bayar Tagihan ${rupiah(t.jumlah)}',
        onPressed: onTap,
      ),
    };
  }
}

class _Langkah extends StatelessWidget {
  const _Langkah({
    required this.nomor,
    required this.teks,
    this.selesai = false,
  });

  final int nomor;
  final String teks;
  final bool selesai;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: selesai
                ? AppColors.success
                : AppColors.neutralSoft,
            child: selesai
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : Text(
                    '$nomor',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.neutral,
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(teks)),
        ],
      ),
    );
  }
}

class _CarouselBanner extends StatefulWidget {
  const _CarouselBanner({required this.banner});

  final List<BannerPromo> banner;

  @override
  State<_CarouselBanner> createState() => _CarouselBannerState();
}

class _CarouselBannerState extends State<_CarouselBanner> {
  int _aktif = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 96,
          child: PageView.builder(
            itemCount: widget.banner.length,
            onPageChanged: (i) => setState(() => _aktif = i),
            itemBuilder: (_, i) {
              final b = widget.banner[i];
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                  image: b.gambarUrl == null
                      ? null
                      : DecorationImage(
                          image: NetworkImage(AppConfig.fileUrl(b.gambarUrl!)),
                          fit: BoxFit.cover,
                          colorFilter: ColorFilter.mode(
                            Colors.white.withValues(alpha: 0.75),
                            BlendMode.lighten,
                          ),
                          onError: (_, _) {},
                        ),
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.card_giftcard, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            b.judul.toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            b.deskripsi,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        if (widget.banner.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < widget.banner.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _aktif ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _aktif ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _GridMenu extends StatelessWidget {
  const _GridMenu({required this.c, required this.aktif});

  final BerandaController c;
  final bool aktif;

  @override
  Widget build(BuildContext context) {
    final menu = [
      (
        Icons.headset_mic_outlined,
        'Lapor Kendala',
        'Pilih Teknisi',
        '/lapor-kendala',
      ),
      (Icons.bolt_outlined, 'Ganti Paket', 'Upgrade Speed', '/ganti-paket'),
      (Icons.pause_circle_outline, 'Pause / Libur', 'Aturan H-3', '/pause'),
      (Icons.cancel_outlined, 'Stop Langganan', 'Aturan H-3', '/berhenti'),
    ];
    return Column(
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            for (final (ikon, judul, sub, rute) in menu)
              Opacity(
                opacity: aktif ? 1 : 0.45,
                child: AppCard(
                  onTap: aktif ? () => c.buka(rute) : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(ikon, color: AppColors.primary),
                      const SizedBox(height: 12),
                      Text(
                        judul,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (!aktif) ...[
          const SizedBox(height: 12),
          const Text(
            'Menu di atas tersedia saat layanan berstatus Aktif.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
