import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Alamat backend. Bisa diganti saat run/build:
///   flutter run --dart-define=API_URL=http://192.168.1.10:8000
/// Build release (APK) default ke server production lewat Cloudflare Tunnel.
class AppConfig {
  static const _dariEnv = String.fromEnvironment('API_URL');
  static const urlProduction = 'https://api.berconnect.my.id';

  static String get apiUrl {
    if (_dariEnv.isNotEmpty) return _dariEnv;
    if (kReleaseMode) return urlProduction;
    // Emulator Android mengakses laptop lewat 10.0.2.2
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    }
    // 127.0.0.1 (bukan localhost) agar tidak tersangkut di IPv6.
    return 'http://127.0.0.1:8000';
  }

  static String get graphqlUrl => '$apiUrl/graphql';
  static String get wsUrl => '${apiUrl.replaceFirst('http', 'ws')}/graphql';
  static String get uploadUrl => '$apiUrl/upload';

  /// URL file dari backend (mis. "/uploads/abc.jpg") -> URL lengkap.
  static String fileUrl(String path) =>
      path.startsWith('http') ? path : '$apiUrl$path';
}
