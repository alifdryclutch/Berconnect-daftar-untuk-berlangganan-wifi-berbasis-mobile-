import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../data/models/titik_gps.dart';
import 'feedback.dart';

export '../../data/models/titik_gps.dart';

/// Buka Google Maps ("Buka Peta", mockup 05 & 25): ke titik GPS bila ada,
/// jika belum ada titik, cari berdasarkan teks alamat.
Future<void> bukaPeta(String alamat, {TitikGps? titik}) async {
  final query = titik != null ? '${titik.lat},${titik.lng}' : alamat;
  final uri = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
  );
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    tampilError('Tidak dapat membuka peta.');
  }
}

/// Ambil lokasi HP saat ini. null = gagal (pesan sudah ditampilkan).
/// Langsung dari GPS perangkat — tanpa layanan pihak ketiga.
Future<TitikGps?> ambilLokasiSaya() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      tampilError('GPS mati. Nyalakan Lokasi di HP lalu coba lagi.');
      await Geolocator.openLocationSettings();
      return null;
    }
    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied) {
      tampilError('Izin lokasi ditolak.');
      return null;
    }
    if (izin == LocationPermission.deniedForever) {
      tampilError('Izin lokasi diblokir. Aktifkan di Pengaturan aplikasi.');
      await Geolocator.openAppSettings();
      return null;
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return TitikGps(pos.latitude, pos.longitude);
  } catch (_) {
    tampilError('Lokasi belum didapat. Coba di tempat terbuka lalu ulangi.');
    return null;
  }
}

/// Kartu "Titik GPS" + tombol "Gunakan lokasi saya" (form Daftar & Edit Profil).
class PilihLokasiGps extends StatelessWidget {
  const PilihLokasiGps({super.key, required this.titik, required this.mencari});

  final Rxn<TitikGps> titik;
  final RxBool mencari;

  Future<void> _ambil() async {
    if (mencari.value) return;
    mencari.value = true;
    try {
      final t = await ambilLokasiSaya();
      if (t != null) titik.value = t;
    } finally {
      mencari.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Obx(() {
        final t = titik.value;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: t == null ? AppColors.neutralSoft : AppColors.successSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    t == null ? Icons.location_off_outlined : Icons.my_location,
                    size: 20,
                    color: t == null ? AppColors.textMuted : AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t == null
                          ? 'Titik GPS belum diambil'
                          : 'Titik GPS: ${t.teks}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Opsional — ambil saat berada di lokasi pemasangan agar teknisi '
                'mudah menemukan rumah Anda.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: mencari.value ? null : _ambil,
                      icon: mencari.value
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.gps_fixed, size: 18),
                      label: Text(
                        mencari.value
                            ? 'Mencari lokasi...'
                            : t == null
                            ? 'Gunakan lokasi saya'
                            : 'Ambil ulang',
                      ),
                    ),
                  ),
                  if (t != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () => bukaPeta('', titik: t),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Lihat di peta'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}
