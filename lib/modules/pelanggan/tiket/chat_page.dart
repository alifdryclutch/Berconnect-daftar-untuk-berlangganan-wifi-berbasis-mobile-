import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme.dart';
import '../../../core/base_controller.dart';
import '../../../core/format.dart';
import '../../../core/session.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/models.dart';
import '../../../data/models/status.dart';
import '../../../data/repositories/pelanggan_repository.dart';
import '../../umum/kontak_admin.dart';

class ChatController extends BaseController {
  final _repo = Get.find<PelangganRepository>();
  final int tiketId = Get.arguments as int;
  final int saya = Get.find<Session>().user.value!.id;
  final bool sayaTeknisi = Get.find<Session>().user.value!.role == 'TEKNISI';

  final tiket = Rxn<Tiket>();
  final pesan = <PesanChat>[].obs;
  final input = TextEditingController();
  final scroll = ScrollController();
  final terhubung = false.obs;
  StreamSubscription<PesanChat>? _langganan;

  @override
  Future<void> load() async {
    final hasil = await Future.wait([
      _repo.tiket(tiketId),
      _repo.pesanTiket(tiketId),
    ]);
    tiket.value = hasil[0] as Tiket;
    pesan.value = hasil[1] as List<PesanChat>;
    _hubungkan();
    _keBawah();
  }

  void _hubungkan() {
    _langganan?.cancel();
    _langganan = _repo
        .pesanBaru(tiketId)
        .listen(
          (m) {
            terhubung.value = true;
            _tambah(m);
          },
          onError: (_) => terhubung.value = false,
          onDone: () => terhubung.value = false,
        );
    terhubung.value = true;
  }

  void _tambah(PesanChat m) {
    if (pesan.any((x) => x.id == m.id)) return;
    pesan.add(m);
    _keBawah();
  }

  void _keBawah() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (scroll.hasClients) {
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  });

  Future<void> kirim() async {
    final isi = input.text.trim();
    if (isi.isEmpty) return;
    final m = await jalankan(() => _repo.kirimPesan(tiketId, isi));
    if (m != null) {
      input.clear();
      _tambah(m);
    }
  }

  @override
  void onClose() {
    _langganan?.cancel();
    input.dispose();
    scroll.dispose();
    super.onClose();
  }
}

/// Mockup 16 — Chat teknisi (real-time lewat GraphQL subscription).
class ChatPage extends GetView<ChatController> {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(c.sayaTeknisi ? 'Chat Pelanggan' : 'Chat Teknisi'),
      ),
      body: Muat(
        controller: c,
        builder: () {
          final t = c.tiket.value!;
          final tk = t.teknisi;
          // Lawan bicara: teknisi (dilihat pelanggan) atau pelanggan (dilihat teknisi).
          final nama = c.sayaTeknisi
              ? (t.namaPelanggan ?? 'Pelanggan')
              : (tk?.nama ?? 'Teknisi');
          final sub = c.sayaTeknisi
              ? 'Pelanggan · ${t.kodePelanggan ?? '-'}'
              : 'Teknisi · ${tk?.sektor ?? '-'}';
          final noWa = c.sayaTeknisi ? t.noWaPelanggan : tk?.noWa;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: AppCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          AvatarInisial(inisial(nama)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nama,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  sub,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.nomor,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          if (!c.sayaTeknisi && tk != null)
                            StatusBadge(statusTeknisiInfo(tk.status)),
                          if (c.sayaTeknisi) StatusBadge(statusTiket(t.status)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: c.pesan.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada pesan. Mulai percakapan dengan teknisi.',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      )
                    : ListView.builder(
                        controller: c.scroll,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        itemCount: c.pesan.length,
                        itemBuilder: (_, i) => _Gelembung(
                          m: c.pesan[i],
                          milikSaya: c.pesan[i].pengirimId == c.saya,
                        ),
                      ),
              ),
              AreaTombolBawah(
                children: [
                  if (noWa != null)
                    OutlinedButton.icon(
                      onPressed: () => bukaWhatsApp(
                        noWa,
                        pesan: 'Halo, terkait tiket ${t.nomor}',
                      ),
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('Chat WhatsApp'),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: c.input,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => c.kirim(),
                          decoration: const InputDecoration(
                            hintText: 'Tulis pesan...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: c.sibuk.value ? null : c.kirim,
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Gelembung extends StatelessWidget {
  const _Gelembung({required this.m, required this.milikSaya});

  final PesanChat m;
  final bool milikSaya;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: milikSaya ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
        ),
        decoration: BoxDecoration(
          color: milikSaya ? AppColors.primarySoft : AppColors.surface,
          border: milikSaya ? null : Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              milikSaya
                  ? m.namaPengirim
                  : '${m.namaPengirim} · ${m.rolePengirim == 'TEKNISI' ? 'Teknisi' : 'Pelanggan'}',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(m.isi),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                jam(m.createdAt),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
