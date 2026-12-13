import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/admin_models.dart';
import '../../data/repositories/admin_repository.dart';

/// Argumen: null = tambah teknisi, 'ADMIN' = tambah admin, TeknisiAdmin = edit teknisi.
class AkunFormController extends BaseController {
  @override
  bool get muatOtomatis => false;

  final _repo = Get.find<AdminRepository>();
  final Object? arg = Get.arguments;

  TeknisiAdmin? get edit => arg is TeknisiAdmin ? arg as TeknisiAdmin : null;
  bool get admin => arg == 'ADMIN';

  final formKey = GlobalKey<FormState>();
  late final nama = TextEditingController(text: edit?.teknisi.nama);
  late final noWa = TextEditingController(text: edit?.teknisi.noWa);
  late final email = TextEditingController(text: edit?.email);
  late final sektor = TextEditingController(text: edit?.teknisi.sektor);
  final password = TextEditingController();

  Future<void> simpan() async {
    if (!validasiForm(formKey)) return;
    final e = edit;
    final ok = await jalankan(
      () async {
        if (e != null) {
          await _repo.ubahTeknisi(
            e.teknisi.userId,
            nama: nama.text.trim(),
            noWa: noWa.text.trim(),
            sektor: sektor.text.trim(),
          );
        } else {
          final input = {
            'nama': nama.text.trim(),
            'email': email.text.trim(),
            'noWa': noWa.text.trim(),
            'password': password.text,
            if (!admin) 'sektor': sektor.text.trim(),
          };
          admin
              ? await _repo.tambahAdmin(input)
              : await _repo.tambahTeknisi(input);
        }
        return true;
      },
      pesanSukses: e != null
          ? 'Data teknisi disimpan.'
          : 'Akun berhasil dibuat.',
    );
    if (ok == true) tutupHalaman();
  }

  Future<void> ubahStatus() async {
    final e = edit!;
    final nonaktifkan = e.aktif;
    final ya = await konfirmasi(
      judul: nonaktifkan
          ? 'Nonaktifkan ${e.teknisi.nama}?'
          : 'Aktifkan ${e.teknisi.nama}?',
      pesan: nonaktifkan
          ? 'Akun langsung keluar dari aplikasi, tidak bisa login, dan status menjadi Offline.'
          : 'Teknisi bisa login kembali.',
      labelYa: nonaktifkan ? 'Nonaktifkan' : 'Aktifkan',
      bahaya: nonaktifkan,
    );
    if (!ya) return;
    final ok = await jalankan(() async {
      await _repo.ubahStatusAkun(e.teknisi.userId, !nonaktifkan);
      return true;
    }, pesanSukses: nonaktifkan ? 'Akun dinonaktifkan.' : 'Akun diaktifkan.');
    if (ok == true) tutupHalaman();
  }

  @override
  void onClose() {
    for (final c in [nama, noWa, email, sektor, password]) {
      c.dispose();
    }
    super.onClose();
  }
}

/// Tambah/edit teknisi & tambah admin (layar baru hasil review).
class AkunFormPage extends GetView<AkunFormController> {
  const AkunFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final e = c.edit;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          e != null
              ? 'Edit Teknisi'
              : (c.admin ? 'Tambah Admin' : 'Tambah Teknisi'),
        ),
      ),
      body: Form(
        key: c.formKey,
        child: FormGulir(
          padding: const EdgeInsets.all(16),
          children: [
            if (e != null) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BarisInfo('Email login', e.email),
                    BarisInfo(
                      'Rating',
                      e.teknisi.rating > 0
                          ? e.teknisi.rating.toStringAsFixed(1)
                          : '-',
                    ),
                    BarisInfo('Tiket berjalan', '${e.tiketTerbuka}'),
                    BarisInfo('Status akun', e.aktif ? 'Aktif' : 'Nonaktif'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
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
            if (!c.admin)
              Kolom(
                label: 'Sektor / Area',
                child: TextFormField(
                  controller: c.sektor,
                  decoration: const InputDecoration(hintText: 'Sektor 3'),
                  validator: (v) => wajibDiisi(v, 'Sektor'),
                ),
              ),
            if (e == null) ...[
              Kolom(
                label: 'Email (untuk login)',
                child: TextFormField(
                  controller: c.email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => wajibDiisi(v, 'Email'),
                ),
              ),
              Kolom(
                label: 'Password awal',
                child: TextFormField(
                  controller: c.password,
                  obscureText: true,
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Password minimal 8 karakter'
                      : null,
                ),
              ),
              const InfoBox(
                pesan:
                    'Berikan email & password awal ke pemilik akun. Password bisa diganti '
                    'sendiri lewat menu Ubah Password.',
              ),
            ],
            if (e != null) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: e.aktif
                      ? AppColors.danger
                      : AppColors.success,
                ),
                onPressed: c.ubahStatus,
                child: Text(e.aktif ? 'Nonaktifkan Akun' : 'Aktifkan Akun'),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Obx(
        () => AreaTombolBawah(
          children: [
            TombolUtama(
              label: e != null ? 'Simpan Perubahan' : 'Buat Akun',
              sibuk: c.sibuk.value,
              onPressed: c.simpan,
            ),
          ],
        ),
      ),
    );
  }
}
