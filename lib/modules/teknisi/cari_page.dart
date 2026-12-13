import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/base_controller.dart';
import '../../core/widgets/common.dart';
import '../../data/models/admin_models.dart';
import '../../data/models/status.dart';
import '../../data/repositories/teknisi_repository.dart';
import '../umum/kontak_admin.dart';
import 'teknisi_widgets.dart';

class CariController extends BaseController {
  final _repo = Get.find<TeknisiRepository>();
  final hasil = <PelangganDetail>[].obs;
  final odpList = <String>[].obs;
  final kata = TextEditingController();
  final status = RxnString();
  final odp = RxnString();
  Timer? _jeda;

  @override
  Future<void> load() async {
    final r = await Future.wait([
      _repo.cariPelanggan(
        kata: kata.text.trim().isEmpty ? null : kata.text.trim(),
        statusJaringan: status.value,
        odp: odp.value,
      ),
      _repo.daftarOdp(),
    ]);
    hasil.value = r[0] as List<PelangganDetail>;
    odpList.value = r[1] as List<String>;
  }

  void ketik(String _) {
    _jeda?.cancel();
    _jeda = Timer(const Duration(milliseconds: 400), muat);
  }

  @override
  void onClose() {
    _jeda?.cancel();
    kata.dispose();
    super.onClose();
  }
}

/// Mockup 05 — Cari pelanggan & ODP (data teknis, tanpa data finansial).
class CariPage extends GetView<CariController> {
  const CariPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Cari Pelanggan & ODP'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                const KartuStatusTeknisi(),
                const SizedBox(height: 12),
                TextField(
                  controller: c.kata,
                  onChanged: c.ketik,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Cari Nama / No HP / ID / ODP / Alamat',
                  ),
                ),
                const SizedBox(height: 10),
                Obx(
                  () => Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: c.status.value,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(
                              value: null,
                              child: Text('Status: Semua'),
                            ),
                            DropdownMenuItem(
                              value: 'AKTIF',
                              child: Text('Aktif'),
                            ),
                            DropdownMenuItem(
                              value: 'ISOLIR',
                              child: Text('Isolir'),
                            ),
                            DropdownMenuItem(
                              value: 'PAUSE',
                              child: Text('Pause'),
                            ),
                            DropdownMenuItem(
                              value: 'MENUNGGU_PEMASANGAN',
                              child: Text('Menunggu Pemasangan'),
                            ),
                          ],
                          onChanged: (v) {
                            c.status.value = v;
                            c.muat();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: c.odp.value,
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('ODP: Semua'),
                            ),
                            for (final o in c.odpList)
                              DropdownMenuItem(value: o, child: Text(o)),
                          ],
                          onChanged: (v) {
                            c.odp.value = v;
                            c.muat();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Muat(
              controller: c,
              builder: () => IsiLayar(
                onRefresh: c.muat,
                children: [
                  Text(
                    'Data pelanggan · ${c.hasil.length}',
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  if (c.hasil.isEmpty)
                    const KosongView(
                      ikon: Icons.person_search_outlined,
                      judul: 'Tidak ditemukan',
                      pesan: 'Coba kata kunci lain: nama, nomor HP, ID pelanggan, ODP, atau alamat.',
                    )
                  else
                    for (final p in c.hasil) ...[
                      _KartuPelangganTeknis(p: p),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuPelangganTeknis extends StatelessWidget {
  const _KartuPelangganTeknis({required this.p});

  final PelangganDetail p;

  @override
  Widget build(BuildContext context) {
    final d = p.data;
    Widget baris(IconData ikon, String label, String nilai) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 20, color: AppColors.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                Text(
                  nilai,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            p.nama,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(d.kode, style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusBadge(statusJaringan(d.statusJaringan)),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(),
          ),
          baris(
            Icons.place_outlined,
            'Alamat pemasangan',
            '${d.alamatLengkap}\n${d.patokan}',
          ),
          baris(
            Icons.lan_outlined,
            'ODP / Port',
            d.odp == null ? 'Belum diisi' : '${d.odp} (Port ${d.port ?? '-'})',
          ),
          baris(
            Icons.router_outlined,
            'Modem',
            d.router == null
                ? '-'
                : '${d.router} (SN: ${d.serialNumber ?? '-'})',
          ),
          baris(Icons.phone_outlined, 'WhatsApp', p.noWa ?? '-'),
          if (d.statusVerifikasiLokasi != 'TERVERIFIKASI')
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: InfoBox(
                nada: Nada.peringatan,
                pesan: 'Alamat berubah — verifikasi lokasi saat berkunjung.',
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: () => bukaPeta(
                    '${d.alamatLengkap} ${d.patokan}',
                    titik: d.titik,
                  ),
                  icon: const Icon(Icons.place_outlined, size: 18),
                  label: const Text('Buka Map'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: p.noWa == null
                      ? null
                      : () => bukaWhatsApp(p.noWa!),
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: const Text('Chat WA'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () =>
                Get.toNamed('/teknisi/riwayat', arguments: d.userId),
            icon: const Icon(Icons.history, size: 18),
            label: const Text('Riwayat Perbaikan'),
          ),
        ],
      ),
    );
  }
}
