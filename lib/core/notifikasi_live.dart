import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import 'api/subscription.dart';
import 'session.dart';

/// Notifikasi real-time tanpa Firebase: selama pengguna login, aplikasi
/// berlangganan `notifikasiBaru` lewat WebSocket ke server Berconnect sendiri.
/// Notifikasi yang masuk saat aplikasi tertutup tetap tersimpan dan terlihat
/// di layar Notifikasi saat aplikasi dibuka kembali.
class NotifikasiLive extends GetxService {
  NotifikasiLive(this._session);

  final Session _session;

  /// Bertambah setiap ada notifikasi masuk — didengar layar yang punya badge.
  final masuk = 0.obs;

  StreamSubscription<Map<String, dynamic>>? _sub;
  Timer? _sambungUlang;
  Worker? _pantauSesi;

  static const _query =
      'subscription { notifikasiBaru { kategori judul isi tiketId } }';

  @override
  void onInit() {
    super.onInit();
    _pantauSesi = ever(_session.user, (_) => _atur());
    _atur();
  }

  void _atur() {
    _putus();
    if (_session.user.value != null && _session.api.token != null) _sambung();
  }

  void _sambung() {
    _sub = subscribeGraphql(_query, const {}, _session.api.token).listen(
      (d) => _terima(d['notifikasiBaru'] as Map<String, dynamic>),
      onError: (_) => _jadwalUlang(),
      onDone: _jadwalUlang,
      cancelOnError: true,
    );
  }

  /// Koneksi putus (server restart, sinyal hilang) — coba lagi 5 detik kemudian.
  void _jadwalUlang() {
    _sub = null;
    _sambungUlang?.cancel();
    _sambungUlang = Timer(const Duration(seconds: 5), () {
      if (_sub == null) _atur();
    });
  }

  void _putus() {
    _sambungUlang?.cancel();
    _sub?.cancel();
    _sub = null;
  }

  void _terima(Map<String, dynamic> n) {
    masuk.value++;
    // Pesan chat tidak perlu di-banner jika pengguna sedang membuka chat.
    if (n['kategori'] == 'TIKET' && Get.currentRoute == '/chat') return;
    if (Get.context == null) return;
    Get.rawSnackbar(
      titleText: Text(
        n['judul'] as String,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
      messageText: Text(
        n['isi'] as String,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white),
      ),
      icon: const Icon(Icons.notifications_active, color: Colors.white),
      backgroundColor: AppColors.primary,
      snackPosition: SnackPosition.TOP,
      margin: const EdgeInsets.all(12),
      borderRadius: 12,
      duration: const Duration(seconds: 4),
      onTap: (_) {
        Get.closeCurrentSnackbar();
        if (Get.currentRoute != '/notifikasi') Get.toNamed('/notifikasi');
      },
    );
  }

  @override
  void onClose() {
    _pantauSesi?.dispose();
    _putus();
    super.onClose();
  }
}
