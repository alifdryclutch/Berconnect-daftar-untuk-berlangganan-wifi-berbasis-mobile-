import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/session.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/lokasi_gps.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/repositories/auth_repository.dart';

class EditProfilController extends BaseController {
  @override
  bool get muatOtomatis => false;

  final session = Get.find<Session>();
  final formKey = GlobalKey<FormState>();
  late final nama = TextEditingController(text: session.user.value!.nama);
  late final noWa = TextEditingController(text: session.user.value!.noWa);
  late final alamat = TextEditingController(
    text: session.user.value!.pelanggan?.alamatJalan,
  );
  late final rt = TextEditingController(
    text: session.user.value!.pelanggan?.rt,
  );
  late final rw = TextEditingController(
    text: session.user.value!.pelanggan?.rw,
  );
  late final kelurahan = TextEditingController(
    text: session.user.value!.pelanggan?.kelurahan,
  );
  late final patokan = TextEditingController(
    text: session.user.value!.pelanggan?.patokan,
  );

  late final titik = Rxn<TitikGps>(session.user.value!.pelanggan?.titik);
  final mencariLokasi = false.obs;

  bool get pelanggan => session.user.value!.pelanggan != null;

  Future<void> simpan() async {
    if (!validasiForm(formKey)) return;
    final user = await jalankan(
      () => Get.find<AuthRepository>().updateProfil({
        'nama': nama.text.trim(),
        'noWa': noWa.text.trim(),
        if (pelanggan) ...{
          'alamatJalan': alamat.text.trim(),
          'rt': rt.text.trim(),
          'rw': rw.text.trim(),
          'kelurahan': kelurahan.text.trim(),
          'patokan': patokan.text.trim(),
          if (titik.value != null) ...{
            'latitude': titik.value!.lat,
            'longitude': titik.value!.lng,
          },
        },
      }),
      pesanSukses: 'Perubahan disimpan.',
    );
    if (user == null) return;
    session.user.value = user;
    tutupHalaman();
  }

  @override
  void onClose() {
    for (final c in [nama, noWa, alamat, rt, rw, kelurahan, patokan]) {
      c.dispose();
    }
    super.onClose();
  }
}

/// Mockup 11 — Edit profil. ODP/Port hanya-baca (diisi teknisi/admin).
class EditProfilPage extends GetView<EditProfilController> {
  const EditProfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final u = c.session.user.value!;
    final p = u.pelanggan;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: Form(
        key: c.formKey,
        child: FormGulir(
          padding: const EdgeInsets.all(16),
          children: [
            if (p != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  'ID pelanggan ${p.kode} · tidak dapat diubah',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            Kolom(
              label: 'Nama lengkap',
              child: TextFormField(
                controller: c.nama,
                validator: (v) => wajibDiisi(v, 'Nama'),
              ),
            ),
            Kolom(
              label: 'Nomor WhatsApp',
              child: TextFormField(
                controller: c.noWa,
                keyboardType: TextInputType.phone,
                inputFormatters: nomorHp,
                validator: (v) => wajibDiisi(v, 'Nomor WhatsApp'),
              ),
            ),
            Kolom(
              label: 'Email (untuk login)',
              child: TextFormField(
                initialValue: u.email,
                enabled: false,
                decoration: const InputDecoration(
                  fillColor: AppColors.neutralSoft,
                ),
              ),
            ),
            if (p != null) ...[
              Kolom(
                label: 'Alamat jalan',
                child: TextFormField(
                  controller: c.alamat,
                  validator: (v) => wajibDiisi(v, 'Alamat'),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Kolom(
                      label: 'RT',
                      child: TextFormField(
                        controller: c.rt,
                        keyboardType: TextInputType.number,
                        inputFormatters: hanyaAngka,
                        validator: (v) => wajibDiisi(v, 'RT'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Kolom(
                      label: 'RW',
                      child: TextFormField(
                        controller: c.rw,
                        keyboardType: TextInputType.number,
                        inputFormatters: hanyaAngka,
                        validator: (v) => wajibDiisi(v, 'RW'),
                      ),
                    ),
                  ),
                ],
              ),
              Kolom(
                label: 'Kelurahan',
                child: TextFormField(
                  controller: c.kelurahan,
                  validator: (v) => wajibDiisi(v, 'Kelurahan'),
                ),
              ),
              Kolom(
                label: 'Patokan',
                child: TextFormField(
                  controller: c.patokan,
                  validator: (v) => wajibDiisi(v, 'Patokan'),
                ),
              ),
              PilihLokasiGps(titik: c.titik, mencari: c.mencariLokasi),
              Kolom(
                label: 'ODP / Port (diisi teknisi)',
                child: TextFormField(
                  initialValue: p.odp == null
                      ? 'Belum diisi'
                      : '${p.odp} · Port ${p.port ?? '-'}',
                  enabled: false,
                  decoration: const InputDecoration(
                    fillColor: AppColors.neutralSoft,
                  ),
                ),
              ),
              const InfoBox(
                judul: 'Verifikasi ulang alamat',
                pesan:
                    'Perubahan alamat perlu diverifikasi ulang oleh Admin/Teknisi sebelum '
                    'data lokasi digunakan.',
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Obx(
        () => AreaTombolBawah(
          children: [
            TombolUtama(
              label: 'Simpan Perubahan',
              sibuk: c.sibuk.value,
              onPressed: c.simpan,
            ),
          ],
        ),
      ),
    );
  }
}
