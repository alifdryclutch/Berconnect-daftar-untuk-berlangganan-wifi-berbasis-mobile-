import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/admin_models.dart';
import '../../data/models/models.dart';
import '../../data/repositories/admin_repository.dart';

class EditPelangganController extends BaseController {
  final _repo = Get.find<AdminRepository>();
  final int id = Get.arguments as int;

  final formKey = GlobalKey<FormState>();
  final detail = Rxn<PelangganDetail>();
  final paket = <Paket>[].obs;
  final paketId = RxnInt();
  final f = {
    for (final k in [
      'nama',
      'noWa',
      'alamat',
      'rt',
      'rw',
      'kelurahan',
      'patokan',
      'odp',
      'port',
      'router',
      'sn',
    ])
      k: TextEditingController(),
  };

  @override
  Future<void> load() async {
    final r = await Future.wait([
      _repo.pelangganDetail(id),
      _repo.semuaPaket(),
    ]);
    final p = r[0] as PelangganDetail;
    detail.value = p;
    paket.value = r[1] as List<Paket>;
    paketId.value = p.data.paket.id;
    final d = p.data;
    final nilai = {
      'nama': p.nama,
      'noWa': p.noWa,
      'alamat': d.alamatJalan,
      'rt': d.rt,
      'rw': d.rw,
      'kelurahan': d.kelurahan,
      'patokan': d.patokan,
      'odp': d.odp,
      'port': d.port?.toString(),
      'router': d.router,
      'sn': d.serialNumber,
    };
    nilai.forEach((k, v) => f[k]!.text = v ?? '');
  }

  Future<void> simpan() async {
    if (!validasiForm(formKey)) return;
    String t(String k) => f[k]!.text.trim();
    final ok = await jalankan(() async {
      await _repo.updatePelanggan(id, {
        'nama': t('nama'),
        'noWa': t('noWa'),
        'alamatJalan': t('alamat'),
        'rt': t('rt'),
        'rw': t('rw'),
        'kelurahan': t('kelurahan'),
        'patokan': t('patokan'),
        'odp': t('odp'),
        'router': t('router'),
        'serialNumber': t('sn'),
        if (t('port').isNotEmpty) 'port': int.parse(t('port')),
        'paketId': paketId.value,
      });
      return true;
    }, pesanSukses: 'Data pelanggan disimpan.');
    if (ok == true) tutupHalaman();
  }

  @override
  void onClose() {
    for (final c in f.values) {
      c.dispose();
    }
    super.onClose();
  }
}

/// Mockup 29 — Edit data pelanggan (+ data teknis Router/SN & paket).
class EditPelangganPage extends GetView<EditPelangganController> {
  const EditPelangganPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    Widget isian(
      String label,
      String k, {
      bool wajib = true,
      TextInputType? jenis,
      String? Function(String?)? cek,
    }) => Kolom(
      label: label,
      child: TextFormField(
        controller: c.f[k],
        keyboardType: jenis,
        inputFormatters: jenis == TextInputType.phone
            ? nomorHp
            : jenis == TextInputType.number
            ? hanyaAngka
            : null,
        validator: cek ?? (wajib ? (v) => wajibDiisi(v, label) : null),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Data Pelanggan')),
      body: Muat(
        controller: c,
        builder: () => Form(
          key: c.formKey,
          child: FormGulir(
            padding: const EdgeInsets.all(16),
            children: [
              Kolom(
                label: 'ID pelanggan · hanya baca',
                child: TextFormField(
                  initialValue: c.detail.value!.data.kode,
                  enabled: false,
                  decoration: const InputDecoration(
                    fillColor: AppColors.neutralSoft,
                    suffixIcon: Icon(Icons.lock_outline),
                  ),
                ),
              ),
              isian('Nama lengkap', 'nama'),
              isian('Nomor WhatsApp', 'noWa', jenis: TextInputType.phone),
              isian('Alamat jalan', 'alamat'),
              Row(
                children: [
                  Expanded(
                    child: isian('RT', 'rt', jenis: TextInputType.number),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: isian('RW', 'rw', jenis: TextInputType.number),
                  ),
                ],
              ),
              isian('Kelurahan', 'kelurahan'),
              isian('Patokan', 'patokan'),
              Kolom(
                label: 'Paket',
                child: DropdownButtonFormField<int>(
                  initialValue: c.paketId.value,
                  isExpanded: true,
                  items: [
                    for (final p in c.paket)
                      DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.nama} — ${rupiah(p.harga)}'),
                      ),
                  ],
                  onChanged: (v) => c.paketId.value = v,
                ),
              ),
              const JudulBagian('Data teknis'),
              Row(
                children: [
                  Expanded(flex: 2, child: isian('ODP', 'odp', wajib: false)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: isian(
                      'Port',
                      'port',
                      wajib: false,
                      jenis: TextInputType.number,
                      cek: (v) =>
                          (v == null || v.isEmpty || int.tryParse(v) != null)
                          ? null
                          : 'Harus angka',
                    ),
                  ),
                ],
              ),
              isian('Router', 'router', wajib: false),
              isian('Serial Number', 'sn', wajib: false),
              const InfoBox(
                judul: 'Status verifikasi lokasi',
                pesan:
                    'Jika alamat/lokasi diubah, data perlu divalidasi ulang oleh Admin/Teknisi. '
                    'Mengganti paket di sini langsung berlaku (tanpa aturan H-3).',
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Obx(
        () => AreaTombolBawah(
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: Get.back,
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TombolUtama(
                    label: 'Simpan Perubahan',
                    sibuk: c.sibuk.value,
                    onPressed: c.simpan,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
