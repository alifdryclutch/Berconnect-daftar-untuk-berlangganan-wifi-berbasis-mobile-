import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/pelanggan_repository.dart';

class PengaturanAplikasiController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final p = Rxn<Pengaturan>();
  final formKey = GlobalKey<FormState>();
  final f = {
    for (final k in [
      'namaUsaha',
      'bankNama',
      'bankNoRekening',
      'bankAtasNama',
      'waAdmin',
      'teksSyarat',
    ])
      k: TextEditingController(),
  };

  @override
  Future<void> load() async {
    final x = await Get.find<PelangganRepository>().pengaturan();
    p.value = x;
    f['namaUsaha']!.text = x.namaUsaha;
    f['bankNama']!.text = x.rekening.bank;
    f['bankNoRekening']!.text = x.rekening.nomor;
    f['bankAtasNama']!.text = x.rekening.atasNama;
    f['waAdmin']!.text = x.waAdmin;
    f['teksSyarat']!.text = x.teksSyarat;
  }

  Future<void> simpan() async {
    if (!validasiForm(formKey)) return;
    await jalankan(
      () => _repo.ubahPengaturan({
        for (final e in f.entries) e.key: e.value.text,
      }),
      pesanSukses: 'Pengaturan disimpan.',
    );
  }

  Future<void> simulasi(BuildContext context) async {
    final hariIni = p.value!.hariIni;
    final t = await showDatePicker(
      context: context,
      helpText: 'Majukan "hari ini" ke',
      firstDate: DateTime(hariIni.year - 1),
      lastDate: DateTime(hariIni.year + 2),
      initialDate: hariIni,
    );
    if (t != null) await _terapkan(t);
  }

  Future<void> kembaliNormal() => _terapkan(null);

  Future<void> _terapkan(DateTime? t) async {
    final h = await jalankan(() => _repo.aturTanggalSimulasi(t));
    if (h == null) return;
    tampilSukses(
      'Hari ini: ${tanggal(DateTime.parse(h['tanggal']))} · '
      '${h['tagihanTerbit']} tagihan terbit · ${h['isolir']} isolir',
    );
    muat();
  }

  @override
  void onClose() {
    for (final c in f.values) {
      c.dispose();
    }
    super.onClose();
  }
}

/// Pengaturan Aplikasi (mockup 33): rekening, WA admin, teks S&K, mode demo.
class PengaturanAplikasiPage extends GetView<PengaturanAplikasiController> {
  const PengaturanAplikasiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    Widget isian(
      String label,
      String k, {
      TextInputType? jenis,
      int baris = 1,
      bool wajib = true,
    }) => Kolom(
      label: label,
      child: TextFormField(
        controller: c.f[k],
        keyboardType: jenis,
        inputFormatters: jenis == TextInputType.phone
            ? nomorHp
            : jenis == TextInputType.number
            ? nomorRekening
            : null,
        minLines: baris,
        maxLines: baris == 1 ? 1 : 12,
        validator: wajib ? (v) => wajibDiisi(v, label) : null,
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Aplikasi')),
      body: Muat(
        controller: c,
        builder: () {
          final p = c.p.value!;
          return Form(
            key: c.formKey,
            child: IsiLayar(
              form: true,
              children: [
                isian('Nama usaha', 'namaUsaha'),
                const JudulBagian('Rekening pembayaran'),
                Row(
                  children: [
                    Expanded(child: isian('Bank', 'bankNama')),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: isian(
                        'Nomor rekening',
                        'bankNoRekening',
                        jenis: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                isian('Atas nama', 'bankAtasNama'),
                const JudulBagian('Kontak & ketentuan'),
                isian(
                  'WhatsApp admin (Pusat Bantuan)',
                  'waAdmin',
                  jenis: TextInputType.phone,
                ),
                isian(
                  'Teks Syarat & Ketentuan',
                  'teksSyarat',
                  baris: 6,
                  wajib: false,
                ),
                TombolUtama(
                  label: 'Simpan Pengaturan',
                  sibuk: c.sibuk.value,
                  onPressed: c.simpan,
                ),
                if (p.modeDemo) ...[
                  const SizedBox(height: 28),
                  AppCard(
                    garis: AppColors.warning,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.science_outlined,
                              color: AppColors.warning,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Mode Demo',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Majukan tanggal untuk memperagakan countdown, aturan H-3, terbitnya tagihan, '
                          'dan isolir otomatis. Matikan MODE_DEMO di server produksi.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 10),
                        BarisInfo(
                          'Hari ini (server)',
                          tanggal(p.hariIni),
                          tebal: true,
                        ),
                        BarisInfo(
                          'Status',
                          p.tanggalSimulasi == null
                              ? 'Tanggal asli'
                              : 'Simulasi aktif',
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => c.simulasi(context),
                          icon: const Icon(Icons.fast_forward_outlined),
                          label: const Text('Atur Tanggal Simulasi'),
                        ),
                        if (p.tanggalSimulasi != null) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: c.kembaliNormal,
                            child: const Text('Kembali ke tanggal asli'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
