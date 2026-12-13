import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/config.dart';
import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/teknisi_repository.dart';
import 'teknisi_widgets.dart';

const jenisTindakanPerbaikan = [
  'Perbaikan Kabel Putus',
  'Ganti Konektor / SOC',
  'Konfigurasi Ulang Router',
  'Ganti Router / ONT',
  'Perbaikan di ODP',
  'Lainnya',
];

class BarisMaterial {
  BarisMaterial(String nama, String satuan, [String jumlah = ''])
    : nama = TextEditingController(text: nama),
      jumlah = TextEditingController(text: jumlah),
      satuan = TextEditingController(text: satuan);

  final TextEditingController nama;
  final TextEditingController jumlah;
  final TextEditingController satuan;

  void dispose() {
    nama.dispose();
    jumlah.dispose();
    satuan.dispose();
  }
}

class FotoLaporan {
  final file = Rxn<XFile>();
  final preview = Rxn<Uint8List>();

  /// Foto yang sudah tersimpan di server (mode edit).
  final urlLama = RxnString();

  bool get ada => preview.value != null || urlLama.value != null;
}

class LaporanController extends BaseController {
  final _repo = Get.find<TeknisiRepository>();
  final int id = Get.arguments as int;

  final formKey = GlobalKey<FormState>();
  final tiket = Rxn<Tiket>();
  final jenisTindakan = RxnString();
  final catatan = TextEditingController();
  final fotoPerangkat = FotoLaporan();
  final fotoRedaman = FotoLaporan();
  final material = <BarisMaterial>[].obs;
  final odp = TextEditingController();
  final port = TextEditingController();
  final router = TextEditingController();
  final sn = TextEditingController();
  final daftarOdp = <String>[].obs;
  final detik = 0.obs;
  Timer? _timer;

  /// Tiket sudah selesai -> form dipakai untuk mengedit laporan.
  bool get modeEdit => tiket.value?.status == 'SELESAI';

  /// Laporan masih boleh dikirim/diubah.
  bool get bisaDikirim {
    final t = tiket.value;
    if (t == null) return false;
    if (t.status == 'DIPROSES') return true;
    final batas = t.bisaDiubahSampai;
    return t.status == 'SELESAI' &&
        batas != null &&
        DateTime.now().isBefore(batas);
  }

  @override
  Future<void> load() async {
    final r = await Future.wait([_repo.tiket(id), _repo.daftarOdp()]);
    final t = r[0] as Tiket;
    tiket.value = t;
    daftarOdp.value = r[1] as List<String>;
    if (t.status == 'SELESAI') {
      await _isiDariLaporan(t);
    } else {
      if (t.pemasangan) jenisTindakan.value ??= 'Pemasangan Baru';
      if (material.isEmpty) {
        material.addAll([
          BarisMaterial('Kabel Dropcore', 'm'),
          BarisMaterial('SOC Fast Connector', 'pcs'),
        ]);
      }
      odp.text = t.odpPelanggan ?? odp.text;
    }
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => detik.value++);
  }

  /// Mode edit: isi form dari laporan yang sudah terkirim.
  Future<void> _isiDariLaporan(Tiket t) async {
    jenisTindakan.value = t.jenisTindakan;
    catatan.text = t.catatanPerbaikan ?? '';
    for (final m in material) {
      m.dispose();
    }
    material.value = [
      for (final m in t.material)
        BarisMaterial(
          m.nama,
          m.satuan,
          m.jumlah == m.jumlah.roundToDouble()
              ? m.jumlah.toInt().toString()
              : m.jumlah.toString().replaceAll('.', ','),
        ),
    ];
    fotoPerangkat.urlLama.value = t.fotoPerangkatUrl;
    fotoRedaman.urlLama.value = t.fotoRedamanUrl;
    if (t.pemasangan && t.pelangganId != null) {
      final p = (await _repo.pelangganDetail(t.pelangganId!)).data;
      odp.text = p.odp ?? '';
      port.text = p.port?.toString() ?? '';
      router.text = p.router ?? '';
      sn.text = p.serialNumber ?? '';
    }
  }

  Future<void> pilihFoto(FotoLaporan f, ImageSource sumber) async {
    final x = await ImagePicker().pickImage(
      source: sumber,
      maxWidth: 2000,
      imageQuality: 80,
    );
    if (x == null) return;
    if (await x.length() > 5 * 1024 * 1024) {
      tampilError('Ukuran foto maksimal 5 MB.');
      return;
    }
    f.file.value = x;
    f.preview.value = await x.readAsBytes();
  }

  void tambahMaterial() => material.add(BarisMaterial('', 'pcs'));

  void hapusMaterial(BarisMaterial m) {
    material.remove(m);
    m.dispose();
  }

  List<Map<String, dynamic>> get _materialValid => [
    for (final m in material)
      if (m.nama.text.trim().isNotEmpty &&
          (parseDesimal(m.jumlah.text) ?? 0) > 0)
        {
          'nama': m.nama.text.trim(),
          'jumlah': parseDesimal(m.jumlah.text),
          'satuan': m.satuan.text.trim(),
        },
  ];

  Future<void> kirim() async {
    if (!bisaDikirim) return;
    if (!validasiForm(formKey)) return;
    if (jenisTindakan.value == null) {
      tampilError('Pilih jenis tindakan.');
      return;
    }
    final t = tiket.value!;
    final edit = modeEdit;
    final materialValid = _materialValid;
    final jumlahFoto = [fotoPerangkat, fotoRedaman].where((f) => f.ada).length;

    // 1. Konfirmasi + ringkasan sebelum mengirim.
    final ringkasan = [
      'Tindakan: ${jenisTindakan.value}',
      if (t.pemasangan)
        'ODP ${odp.text.trim()} · Port ${port.text.trim()} · ${router.text.trim()} (SN ${sn.text.trim()})',
      'Material: ${materialValid.isEmpty ? 'tidak ada' : materialValid.map((m) => '${m['nama']} ${m['jumlah']}').join(', ')}',
      'Foto: $jumlahFoto dari 2',
    ].join('\n');
    final ya = await konfirmasi(
      ikon: Icons.task_alt,
      judul: edit
          ? 'Simpan perubahan laporan?'
          : 'Kirim laporan & selesaikan tiket?',
      pesan: ringkasan,
      labelYa: edit ? 'Ya, Simpan' : 'Ya, Kirim',
    );
    if (!ya) return;

    // 2. Kirim (upload foto baru dulu).
    final hasil = await jalankan(() async {
      final urlPerangkat = fotoPerangkat.file.value == null
          ? null
          : await _repo.upload(fotoPerangkat.file.value!);
      final urlRedaman = fotoRedaman.file.value == null
          ? null
          : await _repo.upload(fotoRedaman.file.value!);
      final laporan = {
        'jenisTindakan': jenisTindakan.value,
        'catatanPerbaikan': catatan.text.trim(),
        'fotoPerangkatUrl': urlPerangkat,
        'fotoRedamanUrl': urlRedaman,
        'material': materialValid,
        if (t.pemasangan) ...{
          'odp': odp.text.trim(),
          'port': int.parse(port.text.trim()),
          'router': router.text.trim(),
          'serialNumber': sn.text.trim(),
        },
      };
      return edit
          ? _repo.ubahLaporan(id, laporan)
          : _repo.selesaikan(id, laporan);
    });
    if (hasil == null) return;

    // 3. Konfirmasi berhasil yang jelas, lalu kembali ke daftar tugas.
    await dialogLaporanTerkirim(hasil, edit: edit);
    tutupHalaman(true);
  }

  @override
  void onClose() {
    _timer?.cancel();
    for (final c in [catatan, odp, port, router, sn]) {
      c.dispose();
    }
    for (final m in material) {
      m.dispose();
    }
    super.onClose();
  }
}

/// Dialog "Laporan terkirim" — tidak bisa ditutup dengan tap di luar, agar teknisi membacanya.
Future<void> dialogLaporanTerkirim(Tiket t, {required bool edit}) {
  final nama = t.namaPelanggan ?? 'pelanggan';
  final isi = edit
      ? 'Perubahan laporan ${t.nomor} sudah tersimpan. Admin diberi tahu tentang koreksi ini.'
      : t.pemasangan
      ? 'Tiket ${t.nomor} selesai. Data teknis $nama tersimpan dan admin sudah diberi tahu '
            'untuk mengaktivasi layanan.'
      : 'Tiket ${t.nomor} selesai. $nama akan diminta memberi ulasan.';
  final batas = t.bisaDiubahSampai;
  return Get.dialog<void>(
    AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: const CircleAvatar(
        radius: 30,
        backgroundColor: AppColors.successSoft,
        child: Icon(Icons.check_rounded, color: AppColors.success, size: 36),
      ),
      title: Text(
        edit ? 'Laporan diperbarui' : 'Laporan terkirim',
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(isi, textAlign: TextAlign.center),
          if (batas != null) ...[
            const SizedBox(height: 10),
            Text(
              'Ada yang keliru? Laporan masih bisa diedit sampai ${tanggalJam(batas)} '
              'lewat Detail Tiket.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Get.key.currentState?.pop(),
            child: const Text('Kembali ke Tugas Saya'),
          ),
        ),
      ],
    ),
    barrierDismissible: false,
  );
}

/// Mockup 06 — Laporan pengerjaan & material (+ data teknis untuk pemasangan).
class LaporanPage extends GetView<LaporanController> {
  const LaporanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        title: Obx(
          () => Text(c.modeEdit ? 'Edit Laporan' : 'Laporan Pengerjaan'),
        ),
      ),
      body: Muat(
        controller: c,
        builder: () {
          final t = c.tiket.value!;
          c.detik.value; // perbarui durasi berkala
          final durasi = t.durasi;
          return Form(
            key: c.formKey,
            child: IsiLayar(
              form: true,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.nomor,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Text(
                            'Pelanggan: ${t.namaPelanggan ?? '-'} · ${judulTiket(t)}',
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    if (durasi != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              durasiTeks(durasi),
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
                if (c.modeEdit) ...[
                  const SizedBox(height: 12),
                  c.bisaDikirim
                      ? InfoBox(
                          ikon: Icons.edit_note,
                          judul: 'Mengedit laporan yang sudah terkirim',
                          pesan:
                              'Bisa diubah sampai ${tanggalJam(t.bisaDiubahSampai)}. '
                              'Admin akan diberi tahu tentang koreksi ini.',
                        )
                      : const InfoBox(
                          nada: Nada.bahaya,
                          judul: 'Batas waktu edit sudah lewat',
                          pesan:
                              'Laporan tidak bisa diubah lagi. Hubungi admin bila ada '
                              'data yang perlu dikoreksi.',
                        ),
                ],
                const SizedBox(height: 16),
                Kolom(
                  label: 'Jenis Tindakan',
                  child: DropdownButtonFormField<String>(
                    initialValue: c.jenisTindakan.value,
                    isExpanded: true,
                    hint: const Text('Pilih tindakan yang dilakukan'),
                    items: [
                      for (final j in {
                        ...(t.pemasangan
                            ? ['Pemasangan Baru']
                            : jenisTindakanPerbaikan),
                        // nilai lama (mode edit) tetap tersedia walau tidak ada di daftar
                        ?c.jenisTindakan.value,
                      })
                        DropdownMenuItem(value: j, child: Text(j)),
                    ],
                    onChanged: (v) => c.jenisTindakan.value = v,
                  ),
                ),
                Kolom(
                  label: 'Catatan tindakan perbaikan',
                  child: TextFormField(
                    controller: c.catatan,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      hintText:
                          'Jelaskan tindakan penanganan yang dilakukan...',
                    ),
                    validator: (v) => wajibDiisi(v, 'Catatan'),
                  ),
                ),
                if (t.pemasangan) ...[
                  const JudulBagian('Data teknis pelanggan'),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Kolom(
                          label: 'ODP',
                          child: Autocomplete<String>(
                            initialValue: TextEditingValue(text: c.odp.text),
                            optionsBuilder: (v) => c.daftarOdp.where(
                              (o) => o.toLowerCase().contains(
                                v.text.toLowerCase(),
                              ),
                            ),
                            onSelected: (v) => c.odp.text = v,
                            fieldViewBuilder: (ctx, ctrl, focus, _) {
                              return TextFormField(
                                controller: ctrl,
                                focusNode: focus,
                                onChanged: (v) => c.odp.text = v,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: const InputDecoration(
                                  hintText: 'ODP-MWR-01',
                                ),
                                validator: (v) => wajibDiisi(v, 'ODP'),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Kolom(
                          label: 'Port',
                          child: TextFormField(
                            controller: c.port,
                            keyboardType: TextInputType.number,
                            inputFormatters: hanyaAngka,
                            validator: (v) => int.tryParse(v ?? '') == null
                                ? 'Isi angka'
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Kolom(
                    label: 'Router / ONT',
                    child: TextFormField(
                      controller: c.router,
                      decoration: const InputDecoration(hintText: 'ZTE F660'),
                      validator: (v) => wajibDiisi(v, 'Router'),
                    ),
                  ),
                  Kolom(
                    label: 'Serial Number',
                    child: TextFormField(
                      controller: c.sn,
                      textCapitalization: TextCapitalization.characters,
                      validator: (v) => wajibDiisi(v, 'Serial Number'),
                    ),
                  ),
                ],
                const JudulBagian('Dokumentasi Perbaikan'),
                _KotakFoto(
                  label: 'Foto Perangkat Selesai',
                  wajib: false,
                  f: c.fotoPerangkat,
                  c: c,
                ),
                const SizedBox(height: 12),
                _KotakFoto(
                  label: 'Foto Redaman / OPM',
                  wajib: false,
                  f: c.fotoRedaman,
                  c: c,
                ),
                const SizedBox(height: 16),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Pencatatan Material Digunakan',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final m in c.material)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: TextFormField(
                                  controller: m.nama,
                                  decoration: const InputDecoration(
                                    hintText: 'Nama material',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: m.jumlah,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  inputFormatters: angkaDesimal,
                                  textAlign: TextAlign.center,
                                  decoration: const InputDecoration(
                                    hintText: '0',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: m.satuan,
                                  decoration: const InputDecoration(
                                    hintText: 'satuan',
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Hapus',
                                onPressed: () => c.hapusMaterial(m),
                                icon: const Icon(
                                  Icons.close,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      OutlinedButton.icon(
                        onPressed: c.tambahMaterial,
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah Material'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: Obx(
        () => c.tiket.value == null
            ? const SizedBox.shrink()
            : AreaTombolBawah(
                children: [
                  TombolUtama(
                    label: c.modeEdit
                        ? 'Simpan Perubahan Laporan'
                        : c.tiket.value!.pemasangan
                        ? 'Selesaikan Pemasangan & Kirim Laporan'
                        : 'Selesaikan Tiket & Kirim Laporan',
                    ikon: c.modeEdit ? Icons.save_outlined : Icons.check,
                    sibuk: c.sibuk.value,
                    onPressed: c.bisaDikirim ? c.kirim : null,
                  ),
                ],
              ),
      ),
    );
  }
}

class _KotakFoto extends StatelessWidget {
  const _KotakFoto({
    required this.label,
    required this.wajib,
    required this.f,
    required this.c,
  });

  final String label;
  final bool wajib;
  final FotoLaporan f;
  final LaporanController c;

  @override
  Widget build(BuildContext context) {
    final ada = f.ada;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 120,
          decoration: BoxDecoration(
            color: AppColors.neutralSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: ada
              ? (f.preview.value != null
                    ? Image.memory(f.preview.value!, fit: BoxFit.cover)
                    : Image.network(
                        AppConfig.fileUrl(f.urlLama.value!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(Icons.image_outlined, size: 36),
                        ),
                      ))
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.image_outlined,
                      size: 36,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      wajib ? '$label (wajib)' : '$label (opsional)',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 6),
        // Wrap: tombol turun ke baris baru di layar sempit / huruf besar (tidak overflow).
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusBadge(
              ada
                  ? const InfoStatus(
                      'Terunggah',
                      AppColors.success,
                      AppColors.successSoft,
                    )
                  : const InfoStatus(
                      'Belum diunggah',
                      AppColors.neutral,
                      AppColors.neutralSoft,
                    ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton.icon(
                  onPressed: () => c.pilihFoto(f, ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Kamera'),
                ),
                TextButton.icon(
                  onPressed: () => c.pilihFoto(f, ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Galeri'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
