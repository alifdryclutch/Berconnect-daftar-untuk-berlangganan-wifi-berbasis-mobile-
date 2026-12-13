import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/routes.dart';
import 'app/theme.dart';
import 'core/api/api_client.dart';
import 'core/api/token_store.dart';
import 'core/notifikasi_live.dart';
import 'core/session.dart';
import 'core/widgets/feedback.dart';
import 'data/repositories/admin_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/pelanggan_repository.dart';
import 'data/repositories/teknisi_repository.dart';

/// Daftarkan service global (dipakai semua peran).
void daftarDependensi({TokenStore? tokenStore, ApiClient? api}) {
  final client = Get.put(api ?? ApiClient(), permanent: true);
  final auth = Get.put(AuthRepository(client), permanent: true);
  Get.put(PelangganRepository(client), permanent: true);
  Get.put(AdminRepository(client), permanent: true);
  Get.put(TeknisiRepository(client), permanent: true);
  final session = Get.put(
    Session(client, tokenStore ?? SecureTokenStore(), auth),
    permanent: true,
  );
  client.onSesiHabis = () async {
    await session.keluar();
    Get.offAllNamed('/login');
    tampilError('Sesi berakhir. Silakan login kembali.');
  };
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  daftarDependensi();
  Get.put(NotifikasiLive(Get.find<Session>()), permanent: true);
  runApp(const BerconnectApp());
}

class BerconnectApp extends StatelessWidget {
  const BerconnectApp({super.key, this.ruteAwal = '/'});

  final String ruteAwal;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Berconnect',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      initialRoute: ruteAwal,
      getPages: appPages,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
