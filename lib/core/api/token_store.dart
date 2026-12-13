import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Penyimpanan token login. Di HP memakai penyimpanan terenkripsi.
abstract class TokenStore {
  Future<String?> baca();
  Future<void> simpan(String token);
  Future<void> hapus();
}

class SecureTokenStore implements TokenStore {
  static const _kunci = 'token_sesi';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> baca() => _storage.read(key: _kunci);

  @override
  Future<void> simpan(String token) =>
      _storage.write(key: _kunci, value: token);

  @override
  Future<void> hapus() => _storage.delete(key: _kunci);
}

/// Untuk tes.
class MemoryTokenStore implements TokenStore {
  String? _token;

  @override
  Future<String?> baca() async => _token;

  @override
  Future<void> simpan(String token) async => _token = token;

  @override
  Future<void> hapus() async => _token = null;
}
