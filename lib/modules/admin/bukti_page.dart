import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/config.dart';

/// Penampil bukti transfer layar penuh (bisa di-zoom).
class BuktiPage extends StatelessWidget {
  const BuktiPage({super.key});

  @override
  Widget build(BuildContext context) {
    final (url, nomor) = Get.arguments as (String, String);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          'Bukti $nomor',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(
          child: Image.network(
            AppConfig.fileUrl(url),
            fit: BoxFit.contain,
            loadingBuilder: (_, child, p) => p == null
                ? child
                : const CircularProgressIndicator(color: Colors.white),
            errorBuilder: (_, _, _) => const Text(
              'Gambar tidak dapat dimuat.',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ),
      ),
    );
  }
}
