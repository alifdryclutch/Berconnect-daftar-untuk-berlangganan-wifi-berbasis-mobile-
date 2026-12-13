import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'broadcast_page.dart';
import 'ebilling_page.dart';
import 'overview_page.dart';
import 'pengaturan_page.dart';
import 'teknisi_admin_page.dart';

class AdminShellController extends GetxController {
  final tab = 0.obs;

  void pindah(int i) {
    tab.value = i;
    switch (i) {
      case 0:
        Get.find<OverviewController>().muat();
      case 1:
        Get.find<EBillingController>().muat();
      case 2:
        Get.find<TeknisiAdminController>().muat();
      case 3:
        Get.find<BroadcastController>().muat();
    }
  }
}

class AdminBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(AdminShellController());
    Get.put(OverviewController());
    Get.put(EBillingController());
    Get.put(TeknisiAdminController());
    Get.put(BroadcastController());
    Get.put(PengaturanAdminController());
  }
}

/// Bottom nav Admin: Overview | E-Billing | Teknisi | Broadcast | Pengaturan (mockup 27).
class AdminShellPage extends GetView<AdminShellController> {
  const AdminShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        body: IndexedStack(
          index: controller.tab.value,
          children: const [
            OverviewPage(),
            EBillingPage(),
            TeknisiAdminPage(),
            BroadcastPage(),
            PengaturanAdminPage(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          backgroundColor: Colors.white,
          selectedIndex: controller.tab.value,
          onDestinationSelected: controller.pindah,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded),
              label: 'Overview',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'E-Billing',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups),
              label: 'Teknisi',
            ),
            NavigationDestination(
              icon: Icon(Icons.campaign_outlined),
              selectedIcon: Icon(Icons.campaign),
              label: 'Broadcast',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Pengaturan',
            ),
          ],
        ),
      ),
    );
  }
}
