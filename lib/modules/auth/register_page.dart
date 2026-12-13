import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/session.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/lokasi_gps.dart';
import '../../data/models/models.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/pelanggan_repository.dart';

class RegisterController extends BaseController {
  final formKey = GlobalKey<FormState>();
  final nama = TextEditingController();
  final noWa = TextEditingController();
  final email = TextEditingController();
  final alamat = TextEditingController();
  final rt = TextEditingController();
  final rw = TextEditingController();
  final kelurahan = TextEditingController();
  final patokan = TextEditingController();
  final password = TextEditingController();
  final konfirmasi = TextEditingController();

  final paketList = <Paket>[].obs;
  final paketId = RxnInt();
  final setuju = false.obs;
  final titik = Rxn<TitikGps>();
  final mencariLokasi = false.obs;
  final sembunyi = true.obs;

  @override
  Future<void> load() async {
    paketList.value = await Get.find<PelangganRepository>().daftarPaket();
    if (paketList.isNotEmpty) paketId.value ??= paketList.first.id;
  }

  Future<void> daftar() async {
    if (!validasiForm(formKey)) return;
    if (!setuju.value) {
      Get.snackbar(
        'Syarat & Ketentuan',
        'Centang persetujuan Syarat & Ketentuan terlebih dahulu.',
      );
      return;
    }
    final hasil = await jalankan(
      () => Get.find<AuthRepository>().register({
        'nama': nama.text.trim(),
        'noWa': noWa.text.trim(),
        'email': email.text.trim(),
        'password': password.text,
        'konfirmasiPassword': konfirmasi.text,
        'alamatJalan': alamat.text.trim(),
        'rt': rt.text.trim(),
        'rw': rw.text.trim(),
        'kelurahan': kelurahan.text.trim(),
        'patokan': patokan.text.trim(),
        if (titik.value != null) ...{
          'latitude': titik.value!.lat,
          'longitude': titik.value!.lng,
        },
        'paketId': paketId.value,
        'setujuSyarat': true,
      }),
    );
    if (hasil == null) return;
    await Get.find<Session>().masuk(hasil);
    Get.offAllNamed('/pelanggan');
  }

  @override
  void onClose() {
    for (final c in [
      nama,
      noWa,
      email,
      alamat,
      rt,
      rw,
      kelurahan,
      patokan,
      password,
      konfirmasi,
    ]) {
      c.dispose();
    }
    super.onClose();
  }
}

/// Mockup 01 (sudah direvisi): + pilih paket, alamat dipecah, konfirmasi password, setuju S&K.
class RegisterPage extends GetView<RegisterController> {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: Muat(
        controller: c,
        builder: () => Form(
          key: c.formKey,
          child: FormGulir(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Berconnect',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Lengkapi Data Diri & Pemasangan',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              const Text(
                'Daftar mandiri dan tentukan lokasi pemasangan Anda.',
                style: TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),
              Kolom(
                label: 'Nama Lengkap',
                child: TextFormField(
                  controller: c.nama,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => wajibDiisi(v, 'Nama'),
                ),
              ),
              Kolom(
                label: 'No WhatsApp',
                child: TextFormField(
                  controller: c.noWa,
                  keyboardType: TextInputType.phone,
                  inputFormatters: nomorHp,
                  decoration: const InputDecoration(hintText: '081234567890'),
                  validator: (v) => wajibDiisi(v, 'No WhatsApp'),
                ),
              ),
              Kolom(
                label: 'Email',
                child: TextFormField(
                  controller: c.email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => wajibDiisi(v, 'Email'),
                ),
              ),
              Kolom(
                label: 'Pilih Paket',
                child: Obx(
                  () => DropdownButtonFormField<int>(
                    initialValue: c.paketId.value,
                    isExpanded: true,
                    items: [
                      for (final p in c.paketList)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.nama} — ${rupiah(p.harga)}/bulan'),
                        ),
                    ],
                    onChanged: (v) => c.paketId.value = v,
                  ),
                ),
              ),
              Kolom(
                label: 'Alamat Pemasangan (Jalan & Nomor)',
                child: TextFormField(
                  controller: c.alamat,
                  decoration: const InputDecoration(
                    hintText: 'Jl. Mawar No. 12',
                  ),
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
                label: 'Patokan Lokasi',
                child: TextFormField(
                  controller: c.patokan,
                  decoration: const InputDecoration(
                    hintText: 'Depan Warung Bu Sri',
                  ),
                  validator: (v) => wajibDiisi(v, 'Patokan'),
                ),
              ),
              PilihLokasiGps(titik: c.titik, mencari: c.mencariLokasi),
              Obx(
                () => Kolom(
                  label: 'Password',
                  child: TextFormField(
                    controller: c.password,
                    obscureText: c.sembunyi.value,
                    decoration: InputDecoration(
                      hintText: 'Minimal 8 karakter',
                      suffixIcon: IconButton(
                        onPressed: c.sembunyi.toggle,
                        icon: Icon(
                          c.sembunyi.value
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 8)
                        ? 'Password minimal 8 karakter'
                        : null,
                  ),
                ),
              ),
              Obx(
                () => Kolom(
                  label: 'Konfirmasi Password',
                  child: TextFormField(
                    controller: c.konfirmasi,
                    obscureText: c.sembunyi.value,
                    validator: (v) => v != c.password.text
                        ? 'Konfirmasi password tidak sama'
                        : null,
                  ),
                ),
              ),
              Obx(
                () => CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: c.setuju.value,
                  onChanged: (v) => c.setuju.value = v ?? false,
                  title: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Saya menyetujui '),
                      InkWell(
                        onTap: () => Get.toNamed('/syarat'),
                        child: const Text(
                          'Syarat & Ketentuan',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Obx(
                () => TombolUtama(
                  label: 'Daftar Sekarang',
                  ikon: Icons.arrow_forward,
                  sibuk: c.sibuk.value,
                  onPressed: c.daftar,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Sudah punya akun?',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                  TextButton(onPressed: Get.back, child: const Text('Masuk')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
