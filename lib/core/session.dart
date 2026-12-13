import 'package:get/get.dart';

import '../data/models/models.dart';
import '../data/repositories/auth_repository.dart';
import 'api/api_client.dart';
import 'api/token_store.dart';

/// Menyimpan sesi login & data akun yang sedang aktif (dipakai semua peran).
class Session extends GetxService {
  Session(this.api, this._store, this._auth);

  final ApiClient api;
  final TokenStore _store;
  final AuthRepository _auth;

  final user = Rxn<UserModel>();

  /// Pulihkan sesi saat aplikasi dibuka. false = perlu login.
  Future<bool> pulihkan() async {
    final token = await _store.baca();
    if (token == null) return false;
    api.token = token;
    try {
      user.value = await _auth.me();
      return true;
    } on ApiException catch (e) {
      if (e.sesiHabis) {
        await keluar();
        return false;
      }
      rethrow;
    }
  }

  Future<void> masuk(AuthHasil hasil) async {
    await _store.simpan(hasil.token);
    api.token = hasil.token;
    user.value = hasil.user;
  }

  Future<void> gantiToken(String token) async {
    await _store.simpan(token);
    api.token = token;
  }

  Future<void> muatUlangUser() async => user.value = await _auth.me();

  Future<void> keluar() async {
    await _store.hapus();
    api.token = null;
    user.value = null;
  }

  /// Halaman awal sesuai peran akun (login bersama, mockup 09).
  String get ruteBeranda => switch (user.value?.role) {
    'TEKNISI' => '/teknisi',
    'ADMIN' => '/admin',
    _ => '/pelanggan',
  };
}
