import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../app/config.dart';

/// Error yang pesannya aman ditampilkan ke pengguna (dari backend sudah berbahasa Indonesia).
class ApiException implements Exception {
  ApiException(this.message, {this.sesiHabis = false});

  final String message;
  final bool sesiHabis;

  @override
  String toString() => message;
}

const _pesanKoneksi =
    'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';

/// Klien GraphQL sederhana di atas HTTP.
class ApiClient {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;
  String? token;

  /// Dipanggil saat backend menyatakan sesi tidak valid (mis. password diganti di HP lain).
  void Function()? onSesiHabis;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<Map<String, dynamic>> query(
    String query, [
    Map<String, dynamic>? variables,
  ]) async {
    http.Response res;
    try {
      res = await _http
          .post(
            Uri.parse(AppConfig.graphqlUrl),
            headers: _headers,
            body: jsonEncode({'query': query, 'variables': variables ?? {}}),
          )
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons. Coba lagi.');
    } catch (_) {
      throw ApiException(_pesanKoneksi);
    }

    Map<String, dynamic> body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Respons server tidak valid (${res.statusCode}).');
    }
    final errors = body['errors'] as List?;
    if (errors != null && errors.isNotEmpty) {
      final pesan =
          (errors.first as Map)['message']?.toString() ?? 'Terjadi kesalahan.';
      final sesiHabis = pesan.startsWith('Sesi tidak valid');
      if (sesiHabis && token != null) onSesiHabis?.call();
      throw ApiException(pesan, sesiHabis: sesiHabis);
    }
    return (body['data'] as Map<String, dynamic>?) ?? {};
  }

  /// Upload foto ke /upload, kembalikan URL relatif ("/uploads/...").
  Future<String> upload(XFile file) async {
    final req = http.MultipartRequest('POST', Uri.parse(AppConfig.uploadUrl));
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    req.files.add(
      http.MultipartFile.fromBytes(
        'file',
        await file.readAsBytes(),
        filename: file.name,
      ),
    );
    http.Response res;
    try {
      res = await http.Response.fromStream(
        await _http.send(req).timeout(const Duration(seconds: 60)),
      );
    } on TimeoutException {
      throw ApiException('Upload terlalu lama. Coba lagi.');
    } catch (_) {
      throw ApiException(_pesanKoneksi);
    }
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw ApiException(body['detail']?.toString() ?? 'Upload gagal.');
    }
    return body['url'] as String;
  }
}
