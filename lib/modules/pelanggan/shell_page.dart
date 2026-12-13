import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'akun/akun_page.dart';
import 'beranda/beranda_page.dart';
import 'tagihan/riwayat_page.dart';
import 'tiket/tiket_saya_page.dart';

class ShellController extends GetxController {
  final tab = 0.obs;

  void pindah(int i) {
    tab.value = i;
    // Muat ulang tab yang dibuka agar datanya terbaru.
    switch (i) {
      case 0:
        Get.find<BerandaController>().muat();
      case 1:
        Get.find<TiketSayaController>().muat();
      case 2:
        Get.find<RiwayatController>().muat();
    }
  }
}

class PelangganBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(ShellController());
    Get.put(BerandaController());
    Get.put(TiketSayaController());
    Get.put(RiwayatController());
    Get.put(AkunController());
  }
}

/// Bottom nav Pelanggan: Beranda | Tiket Saya | Riwayat | Akun (PRD 6.1.1).
class PelangganShellPage extends GetView<ShellController> {
  const PelangganShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        body: IndexedStack(
          index: controller.tab.value,
          children: const [
            BerandaPage(),
            TiketSayaPage(),
            RiwayatPage(),
            AkunPage(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          backgroundColor: Colors.white,
          selectedIndex: controller.tab.value,
          onDestinationSelected: controller.pindah,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.confirmation_number_outlined),
              selectedIcon: Icon(Icons.confirmation_number),
              label: 'Tiket Saya',
            ),
            NavigationDestination(
              icon: Icon(Icons.history),
              selectedIcon: Icon(Icons.history),
              label: 'Riwayat',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }
}
