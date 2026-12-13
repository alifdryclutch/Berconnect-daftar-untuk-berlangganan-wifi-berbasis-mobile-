import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/format.dart';
import '../../../core/session.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/models.dart';
import '../../../data/models/status.dart';
import '../../../data/repositories/pelanggan_repository.dart';
import '../../umum/kontak_admin.dart';

/// ViewModel dasar form pengajuan dengan aturan H-3 (mockup 18-21).
abstract class PengajuanController extends BaseController {
  final repo = Get.find<PelangganRepository>();
  final status = Rxn<StatusH3>();
  final alasan = TextEditingController();

  String get jenis;
  Map<String, dynamic>?
  dataForm(); // null = form belum valid (pesan sudah ditampilkan)

  Pelanggan get p => Get.find<Session>().user.value!.pelanggan!;

  @override
  Future<void> load() async => status.value = await repo.statusPengajuan();

  Future<void> ajukan() async {
    final data = dataForm();
    if (data == null) return;
    final hasil = await jalankan(
      () =>
          repo.ajukan({'jenis': jenis, 'alasan': alasan.text.trim(), ...data}),
      pesanSukses: 'Pengajuan terkirim. Menunggu persetujuan Admin.',
    );
    if (hasil != null) muat();
  }

  Future<void> batalkanPengajuan(Pengajuan pg) async {
    final ya = await konfirmasi(
      judul: 'Batalkan pengajuan?',
      pesan: 'Pengajuan ${jenisPengajuanLabel[pg.jenis]} akan dibatalkan.',
      labelYa: 'Ya, Batalkan',
      bahaya: true,
    );
    if (!ya) return;
    final ok = await jalankan(() async {
      await repo.batalkanPengajuan(pg.id);
      return true;
    }, pesanSukses: 'Pengajuan dibatalkan.');
    if (ok == true) muat();
  }

  @override
  void onClose() {
    alasan.dispose();
    super.onClose();
  }
}

/// Kerangka layar pengajuan: kartu paket saat ini + form / terkunci / menunggu.
class KerangkaPengajuan extends StatelessWidget {
  const KerangkaPengajuan({
    super.key,
    required this.c,
    required this.judul,
    required this.form,
    required this.labelAjukan,
    this.bahaya = false,
    this.peringatan,
  });

  final PengajuanController c;
  final String judul;
  final List<Widget> Function() form;
  final String labelAjukan;
  final bool bahaya;
  final Widget? peringatan;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      body: Muat(
        controller: c,
        builder: () {
          final s = c.status.value!;
          final menunggu = s.pengajuanMenunggu;
          if (menunggu != null) return _Menunggu(c: c, pg: menunggu);
          if (s.terkunci) return _Terkunci(s: s, judul: judul);
          return IsiLayar(
            children: [
              _KartuPaket(p: c.p, s: s),
              const SizedBox(height: 20),
              ?peringatan,
              if (peringatan != null) const SizedBox(height: 16),
              ...form(),
              InfoBox(
                nada: Nada.sukses,
                judul: 'Pengajuan diperbolehkan',
                pesan:
                    'Ajukan paling lambat ${tanggal(s.batasPengajuan)} (H-3). '
                    'Pengajuan perlu persetujuan Admin.',
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: Obx(() {
        final s = c.status.value;
        if (s == null) return const SizedBox.shrink();
        if (s.pengajuanMenunggu != null || s.terkunci) {
          return AreaTombolBawah(
            children: [
              if (s.terkunci && s.pengajuanMenunggu == null)
                const FilledButton(
                  onPressed: null,
                  child: Text('Ajukan Perubahan'),
                ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: Get.back,
                      child: const Text('Kembali'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(child: TombolHubungiAdmin()),
                ],
              ),
            ],
          );
        }
        return AreaTombolBawah(
          children: [
            bahaya
                ? OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                    ),
                    onPressed: c.sibuk.value ? null : c.ajukan,
                    child: Text(labelAjukan),
                  )
                : TombolUtama(
                    label: labelAjukan,
                    sibuk: c.sibuk.value,
                    onPressed: c.ajukan,
                  ),
          ],
        );
      }),
    );
  }
}

class _KartuPaket extends StatelessWidget {
  const _KartuPaket({required this.p, required this.s});

  final Pelanggan p;
  final StatusH3 s;

  @override
  Widget build(BuildContext context) {
    final sisa = s.jatuhTempo?.difference(s.hariIni).inDays;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  p.paket.nama,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              StatusBadge(statusJaringan(p.statusJaringan)),
            ],
          ),
          const SizedBox(height: 6),
          Text('${rupiah(p.paket.harga)} / bulan'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          BarisInfo('Jatuh tempo', tanggal(s.jatuhTempo), tebal: true),
          BarisInfo('Hari ini', tanggal(s.hariIni), tebal: true),
          if (sisa != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Sisa $sisa hari lagi',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Mockup 21 — pengajuan terkunci H-3.
class _Terkunci extends StatelessWidget {
  const _Terkunci({required this.s, required this.judul});

  final StatusH3 s;
  final String judul;

  @override
  Widget build(BuildContext context) {
    final sisa = s.jatuhTempo?.difference(s.hariIni).inDays;
    return IsiLayar(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.lock_outline, color: AppColors.warning, size: 32),
                  Spacer(),
                  StatusBadge(
                    InfoStatus(
                      'Terkunci',
                      AppColors.warning,
                      AppColors.warningSoft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (sisa != null)
                Text(
                  'Sisa $sisa hari lagi',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              const SizedBox(height: 8),
              BarisInfo('Jatuh tempo', tanggal(s.jatuhTempo), tebal: true),
              if (s.batasPengajuan != null)
                BarisInfo(
                  'Batas pengajuan',
                  '${tanggal(s.batasPengajuan)} · sudah lewat',
                  tebal: true,
                ),
              const SizedBox(height: 8),
              Text(
                s.alasanTerkunci ?? '',
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ganti paket, pause/libur, dan berhenti diajukan paling lambat H-3 sebelum '
                'jatuh tempo.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '$judul belum bisa diajukan saat ini. Hubungi Admin untuk bantuan terkait batas '
          'pengajuan.',
          style: const TextStyle(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _Menunggu extends StatelessWidget {
  const _Menunggu({required this.c, required this.pg});

  final PengajuanController c;
  final Pengajuan pg;

  @override
  Widget build(BuildContext context) {
    return IsiLayar(
      onRefresh: c.muat,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      jenisPengajuanLabel[pg.jenis] ?? pg.jenis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  StatusBadge(statusPengajuan(pg.status)),
                ],
              ),
              const SizedBox(height: 12),
              BarisInfo('Diajukan', tanggal(pg.tanggalPengajuan)),
              if (pg.paketTujuan != null)
                BarisInfo(
                  'Paket tujuan',
                  '${pg.paketTujuan!.nama} (${rupiah(pg.paketTujuan!.harga)}/bulan)',
                ),
              if (pg.tanggalMulai != null)
                BarisInfo(
                  'Periode pause',
                  '${tanggal(pg.tanggalMulai)} – ${tanggal(pg.tanggalSelesai)}',
                ),
              if (pg.alasan.isNotEmpty) BarisInfo('Alasan', pg.alasan),
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                ),
                onPressed: () => c.batalkanPengajuan(pg),
                child: const Text('Batalkan Pengajuan'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const InfoBox(
          nada: Nada.peringatan,
          judul: 'Menunggu persetujuan Admin',
          pesan:
              'Anda akan menerima notifikasi setelah pengajuan diproses. Hanya satu '
              'pengajuan yang bisa berjalan dalam satu waktu.',
        ),
      ],
    );
  }
}

// ======================= Ganti Paket (mockup 18) =======================

class GantiPaketController extends PengajuanController {
  final paket = <Paket>[].obs;
  final dipilih = RxnInt();

  @override
  String get jenis => 'GANTI_PAKET';

  @override
  Future<void> load() async {
    await super.load();
    paket.value = (await repo.daftarPaket())
        .where((x) => x.id != p.paket.id)
        .toList();
  }

  @override
  Map<String, dynamic>? dataForm() {
    if (dipilih.value == null) {
      tampilError('Pilih paket tujuan.');
      return null;
    }
    return {'paketTujuanId': dipilih.value};
  }
}

class GantiPaketPage extends GetView<GantiPaketController> {
  const GantiPaketPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return KerangkaPengajuan(
      c: c,
      judul: 'Ganti Paket',
      labelAjukan: 'Ajukan Ganti Paket',
      form: () => [
        const JudulBagian('Pilihan paket tujuan'),
        for (final pk in c.paket) ...[
          AppCard(
            garis: c.dipilih.value == pk.id
                ? AppColors.primary
                : AppColors.border,
            onTap: () => c.dipilih.value = pk.id,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  c.dipilih.value == pk.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${pk.kecepatanMbps} Mbps',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text('${rupiah(pk.harga)} / bulan'),
                      const SizedBox(height: 6),
                      Text(
                        _selisih(pk.harga - c.p.paket.harga),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        const Text(
          'Paket baru berlaku mulai periode berikutnya setelah disetujui Admin.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  String _selisih(int s) => s == 0
      ? 'Harga sama dengan paket saat ini.'
      : s > 0
      ? 'Tambah ${rupiah(s)} / bulan dari paket saat ini.'
      : 'Hemat ${rupiah(-s)} / bulan dari paket saat ini.';
}

// ======================= Pause / Libur (mockup 19) =======================

class PauseController extends PengajuanController {
  final mulai = Rxn<DateTime>();
  final selesai = Rxn<DateTime>();

  @override
  String get jenis => 'PAUSE';

  int? get durasi => (mulai.value == null || selesai.value == null)
      ? null
      : selesai.value!.difference(mulai.value!).inDays + 1;

  Future<void> pilihTanggal(BuildContext context, bool awal) async {
    final hariIni = status.value!.hariIni;
    final pertama = awal
        ? hariIni.add(const Duration(days: 1))
        : (mulai.value ?? hariIni);
    final d = await showDatePicker(
      context: context,
      firstDate: pertama,
      lastDate: hariIni.add(const Duration(days: 180)),
      initialDate: (awal ? mulai.value : selesai.value) ?? pertama,
    );
    if (d == null) return;
    if (awal) {
      mulai.value = d;
      if (selesai.value != null && selesai.value!.isBefore(d)) {
        selesai.value = null;
      }
    } else {
      selesai.value = d;
    }
  }

  @override
  Map<String, dynamic>? dataForm() {
    if (mulai.value == null || selesai.value == null) {
      tampilError('Pilih tanggal mulai dan selesai pause.');
      return null;
    }
    if (alasan.text.trim().isEmpty) {
      tampilError('Alasan pause wajib diisi.');
      return null;
    }
    return {
      'tanggalMulai': tanggalApi(mulai.value!),
      'tanggalSelesai': tanggalApi(selesai.value!),
    };
  }
}

class PausePage extends GetView<PauseController> {
  const PausePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    Widget tombolTanggal(String label, DateTime? nilai, bool awal) => Expanded(
      child: Kolom(
        label: label,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
          onPressed: () => c.pilihTanggal(context, awal),
          child: Text(
            nilai == null ? 'Pilih tanggal' : tanggal(nilai),
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: nilai == null ? AppColors.textMuted : AppColors.text,
            ),
          ),
        ),
      ),
    );
    return KerangkaPengajuan(
      c: c,
      judul: 'Pause / Libur',
      labelAjukan: 'Ajukan Pause',
      form: () => [
        const JudulBagian('Rencana jeda langganan'),
        const Text(
          'Isi periode libur dan alasan untuk ditinjau oleh Admin.',
          style: TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            tombolTanggal('Tanggal mulai', c.mulai.value, true),
            const SizedBox(width: 12),
            tombolTanggal('Tanggal selesai', c.selesai.value, false),
          ],
        ),
        if (c.durasi != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Durasi ${c.durasi} hari (7–30 hari, maks. 2× per tahun)',
              style: TextStyle(
                color: c.durasi! < 7 || c.durasi! > 30
                    ? AppColors.danger
                    : AppColors.textMuted,
                fontSize: 13,
              ),
            ),
          ),
        Kolom(
          label: 'Alasan pause',
          child: TextField(
            controller: c.alasan,
            minLines: 3,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Tuliskan alasan pengajuan libur',
            ),
          ),
        ),
        const Text(
          'Selama pause tidak ada tagihan, dan jatuh tempo digeser sebanyak durasi pause.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

// ======================= Berhenti (mockup 20) =======================

class BerhentiController extends PengajuanController {
  final paham = false.obs;

  @override
  String get jenis => 'BERHENTI';

  @override
  Map<String, dynamic>? dataForm() {
    if (alasan.text.trim().isEmpty) {
      tampilError('Alasan berhenti wajib diisi.');
      return null;
    }
    if (!paham.value) {
      tampilError(
        'Centang pernyataan memahami konsekuensi berhenti langganan.',
      );
      return null;
    }
    return {'setujuKonsekuensi': true};
  }
}

class BerhentiPage extends GetView<BerhentiController> {
  const BerhentiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return KerangkaPengajuan(
      c: c,
      judul: 'Berhenti Langganan',
      labelAjukan: 'Ajukan Berhenti',
      bahaya: true,
      peringatan: const InfoBox(
        nada: Nada.peringatan,
        judul: 'Pertimbangkan sebelum mengajukan',
        pesan:
            'Jika disetujui, layanan berakhir pada tanggal jatuh tempo. Pengajuan ini tidak '
            'langsung memutus koneksi dan tidak menghapus akun.',
      ),
      form: () => [
        Kolom(
          label: 'Alasan berhenti',
          child: TextField(
            controller: c.alasan,
            minLines: 3,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Tuliskan alasan berhenti langganan',
            ),
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: c.paham.value,
          onChanged: (v) => c.paham.value = v ?? false,
          title: const Text(
            'Saya memahami konsekuensi berhenti dan ingin mengajukan penghentian untuk '
            'ditinjau Admin.',
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
