import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'cari_page.dart';
import 'profil_teknisi_page.dart';
import 'teknisi_widgets.dart';
import 'tugas_page.dart';

class TeknisiShellController extends GetxController {
  final tab = 0.obs;

  void pindah(int i) {
    tab.value = i;
    if (i == 0) Get.find<TugasController>().muat();
  }
}

class TeknisiBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(TeknisiShellController());
    Get.put(StatusTeknisiController());
    Get.put(TugasController());
    Get.put(CariController());
    Get.put(ProfilTeknisiController());
  }
}

/// Bottom nav Teknisi: Tugas Saya | Cari ODP-Pelanggan | Profil Teknisi (PRD 6.2.1).
class TeknisiShellPage extends GetView<TeknisiShellController> {
  const TeknisiShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        body: IndexedStack(
          index: controller.tab.value,
          children: const [TugasPage(), CariPage(), ProfilTeknisiPage()],
        ),
        bottomNavigationBar: NavigationBar(
          backgroundColor: Colors.white,
          selectedIndex: controller.tab.value,
          onDestinationSelected: controller.pindah,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Tugas Saya',
            ),
            NavigationDestination(
              icon: Icon(Icons.search),
              selectedIcon: Icon(Icons.search),
              label: 'Cari ODP-Pelanggan',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil Teknisi',
            ),
          ],
        ),
      ),
    );
  }
}
