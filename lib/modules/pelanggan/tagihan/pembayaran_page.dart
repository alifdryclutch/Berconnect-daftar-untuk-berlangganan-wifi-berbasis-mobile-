import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/format.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/pelanggan_repository.dart';

const maksUploadByte = 5 * 1024 * 1024;

class PembayaranController extends BaseController {
  final _repo = Get.find<PelangganRepository>();
  final int tagihanId = Get.arguments as int;

  final tagihan = Rxn<Tagihan>();
  final pengaturan = Rxn<Pengaturan>();
  final file = Rxn<XFile>();
  final preview = Rxn<Uint8List>();

  @override
  Future<void> load() async {
    final hasil = await Future.wait([_repo.tagihanSaya(), _repo.pengaturan()]);
    tagihan.value = (hasil[0] as List<Tagihan>).firstWhereOrNull(
      (t) => t.id == tagihanId,
    );
    pengaturan.value = hasil[1] as Pengaturan;
    if (tagihan.value == null) error.value = 'Tagihan tidak ditemukan.';
  }

  Future<void> pilihFoto() async {
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2000,
      imageQuality: 85,
    );
    if (f == null) return;
    if (await f.length() > maksUploadByte) {
      tampilError('Ukuran foto maksimal 5 MB.');
      return;
    }
    file.value = f;
    preview.value = await f.readAsBytes();
  }

  void salinRekening() {
    Clipboard.setData(
      ClipboardData(text: pengaturan.value!.rekening.nomor.replaceAll('-', '')),
    );
    tampilSukses('Nomor rekening disalin.');
  }

  Future<void> kirim() async {
    if (file.value == null) {
      tampilError('Pilih foto bukti transfer terlebih dahulu.');
      return;
    }
    final hasil = await jalankan(() async {
      final url = await _repo.upload(file.value!);
      return _repo.unggahBukti(tagihanId, url);
    }, pesanSukses: 'Bukti pembayaran terkirim.');
    if (hasil != null) Get.offNamed('/status-pembayaran', arguments: tagihanId);
  }
}

/// Mockup 04 — E-Billing & upload bukti transfer.
class PembayaranPage extends GetView<PembayaranController> {
  const PembayaranPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran Tagihan')),
      body: Muat(
        controller: c,
        builder: () {
          final t = c.tagihan.value!;
          final rek = c.pengaturan.value!.rekening;
          return IsiLayar(
            children: [
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rincian Tagihan • ${t.nomor} • ${bulanTahun(t.periode)}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      rupiah(t.jumlah),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Paket ${t.paket.nama}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Biaya: ${rupiah(t.jumlah)}',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Total: ${rupiah(t.jumlah)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_month,
                          size: 18,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Jatuh Tempo ${tanggal(t.jatuhTempo)}',
                          style: const TextStyle(color: AppColors.warning),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (t.status == 'DITOLAK') ...[
                const SizedBox(height: 12),
                InfoBox(
                  nada: Nada.bahaya,
                  judul: 'Bukti sebelumnya ditolak',
                  pesan:
                      t.alasanTolak ?? 'Silakan unggah ulang bukti yang jelas.',
                ),
              ],
              const SizedBox(height: 20),
              const JudulBagian('Rekening Transfer Admin'),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rek.bank,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            rek.nomor,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'a.n. ${rek.atasNama}',
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Salin nomor rekening',
                      onPressed: c.salinRekening,
                      icon: const Icon(Icons.copy, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const JudulBagian('Upload Foto Bukti Transfer / QRIS'),
              Obx(
                () =>
                    _AreaUpload(preview: c.preview.value, onPilih: c.pilihFoto),
              ),
              const SizedBox(height: 16),
              const InfoBox(
                pesan:
                    'Pastikan nominal dan informasi transfer terbaca jelas sebelum mengirim '
                    'bukti bayar.',
              ),
              const SizedBox(height: 12),
              const AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Bukti akan menunggu verifikasi admin. Status pembayaran belum otomatis '
                        'lunas sampai admin memproses bukti yang dikirim.',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: Obx(
        () => c.tagihan.value == null
            ? const SizedBox.shrink()
            : AreaTombolBawah(
                children: [
                  TombolUtama(
                    label: 'Kirim Bukti Pembayaran',
                    sibuk: c.sibuk.value,
                    onPressed: c.kirim,
                  ),
                ],
              ),
      ),
    );
  }
}

class _AreaUpload extends StatelessWidget {
  const _AreaUpload({required this.preview, required this.onPilih});

  final Uint8List? preview;
  final VoidCallback onPilih;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.5),
        color: AppColors.surface,
      ),
      child: Column(
        children: [
          if (preview == null) ...[
            const Icon(
              Icons.add_photo_alternate_outlined,
              size: 32,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 8),
            const Text(
              'Format JPG/PNG • maksimal 5 MB',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ] else
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(preview!, height: 180, fit: BoxFit.cover),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onPilih,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(
              preview == null ? 'Pilih Foto dari Galeri' : 'Ganti Foto',
            ),
          ),
        ],
      ),
    );
  }
}
