import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
export 'app/app.dart';
import 'core/config/supabase_config.dart';
import 'features/auth/session_controller.dart';
import 'features/auth/supabase_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final config = SupabaseConfig.fromDartDefines();
    await Supabase.initialize(
      url: config.url,
      publishableKey: config.publishableKey,
    );
    final authService = SupabaseAuthService(Supabase.instance.client);
    final sessionController = SessionController(authService);

    runApp(SakuvaApp(sessionController: sessionController));
  } catch (_) {
    runApp(
      MaterialApp(
        title: 'SAKUVA',
        home: const Scaffold(
          body: Center(child: Text('Konfigurasi autentikasi tidak tersedia.')),
        ),
      ),
    );
  }
}
