import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';
import '../../core/widgets/feedback.dart';
import '../../data/repositories/pelanggan_repository.dart';

/// Buka WhatsApp ke nomor tertentu (format 08xx / 628xx).
Future<void> bukaWhatsApp(String nomor, {String pesan = ''}) async {
  var n = nomor.replaceAll(RegExp(r'[^0-9]'), '');
  if (n.startsWith('0')) n = '62${n.substring(1)}';
  final uri = Uri.parse('https://wa.me/$n?text=${Uri.encodeComponent(pesan)}');
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    tampilError('Tidak dapat membuka WhatsApp.');
  }
}

/// Pusat Bantuan / Chat Admin (PRD 6.1.4) — nomor WA admin dari Pengaturan.
Future<void> hubungiAdmin({
  String pesan = 'Halo Admin Berconnect, saya butuh bantuan.',
}) async {
  try {
    final p = await Get.find<PelangganRepository>().pengaturan();
    await bukaWhatsApp(p.waAdmin, pesan: pesan);
  } on ApiException catch (e) {
    tampilError(e.message);
  }
}

class TombolHubungiAdmin extends StatelessWidget {
  const TombolHubungiAdmin({super.key, this.label = 'Hubungi Admin'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: hubungiAdmin,
      icon: const Icon(Icons.support_agent),
      label: Text(label),
    );
  }
}

/// Buka Google Maps ke alamat pelanggan ("Buka Peta", mockup 05 & 25).
Future<void> bukaPeta(String alamat) async {
  final uri = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(alamat)}',
  );
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    tampilError('Tidak dapat membuka peta.');
  }
}
