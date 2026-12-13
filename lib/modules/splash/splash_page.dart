import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../core/api/api_client.dart';
import '../../core/session.dart';

class SplashController extends GetxController {
  final error = RxnString();

  @override
  void onReady() {
    super.onReady();
    mulai();
  }

  Future<void> mulai() async {
    error.value = null;
    final session = Get.find<Session>();
    try {
      final adaSesi = await session.pulihkan();
      Get.offAllNamed(adaSesi ? session.ruteBeranda : '/login');
    } on ApiException catch (e) {
      error.value = e.message;
    }
  }
}

class SplashPage extends GetView<SplashController> {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.wifi,
                  size: 44,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Berconnect',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 24),
              Obx(
                () => controller.error.value == null
                    ? const CircularProgressIndicator()
                    : Column(
                        children: [
                          Text(
                            controller.error.value!,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: controller.mulai,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
