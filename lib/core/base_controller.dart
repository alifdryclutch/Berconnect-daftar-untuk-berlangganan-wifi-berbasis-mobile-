import 'package:get/get.dart';

import 'api/api_client.dart';
import 'notifikasi_live.dart';
import 'widgets/feedback.dart';

/// ViewModel dasar: status muat (loading/error) + helper aksi dengan pesan error.
abstract class BaseController extends GetxController {
  final loading = false.obs;
  final error = RxnString();
  final sibuk = false.obs;

  /// Isi data layar. Dipanggil otomatis saat layar dibuka.
  Future<void> load() async {}

  bool get muatOtomatis => true;

  /// Dipanggil saat notifikasi real-time masuk (mis. perbarui badge).
  Future<void> saatNotifikasiBaru() async {}

  Worker? _notif;

  @override
  void onInit() {
    super.onInit();
    if (muatOtomatis) muat();
    if (Get.isRegistered<NotifikasiLive>()) {
      _notif = ever(
        Get.find<NotifikasiLive>().masuk,
        (_) => saatNotifikasiBaru().catchError((_) {}),
      );
    }
  }

  @override
  void onClose() {
    _notif?.dispose();
    super.onClose();
  }

  Future<void> muat() async {
    loading.value = true;
    error.value = null;
    try {
      await load();
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (e) {
      error.value = 'Terjadi kesalahan. ($e)';
    } finally {
      loading.value = false;
    }
  }

  /// Jalankan aksi (kirim form, dll.). Error ditampilkan sebagai snackbar.
  Future<T?> jalankan<T>(
    Future<T> Function() aksi, {
    String? pesanSukses,
  }) async {
    if (sibuk.value) return null;
    sibuk.value = true;
    try {
      final hasil = await aksi();
      if (pesanSukses != null) tampilSukses(pesanSukses);
      return hasil;
    } on ApiException catch (e) {
      tampilError(e.message);
    } catch (e) {
      tampilError('Terjadi kesalahan. ($e)');
    } finally {
      sibuk.value = false;
    }
    return null;
  }
}
