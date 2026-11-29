import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/api_config.dart';
import 'core/config/supabase_config.dart';
import 'core/network/sakuva_api_client.dart';
import 'features/auth/session_controller.dart';
import 'features/auth/supabase_auth_service.dart';
import 'features/financial/data/sakuva_financial_api.dart';
import 'features/profile/consent_gate.dart';

export 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final supabaseConfig = SupabaseConfig.fromDartDefines();
    final apiConfig = ApiConfig.fromDartDefines();

    await Supabase.initialize(
      url: supabaseConfig.url,
      publishableKey: supabaseConfig.publishableKey,
    );

    final authService = SupabaseAuthService(Supabase.instance.client);
    final sessionController = SessionController(authService);
    final apiClient = SakuvaApiClient(
      config: apiConfig,
      tokenProvider: () => sessionController.validAccessToken,
    );
    final financialApi = SakuvaFinancialApi(apiClient);
    final consentController = ConsentGateController(financialApi);

    runApp(
      SakuvaApp(
        sessionController: sessionController,
        financialApi: financialApi,
        consentController: consentController,
      ),
    );
  } catch (_) {
    runApp(
      const MaterialApp(
        title: 'SAKUVA',
        home: Scaffold(
          body: Center(
            child: Text(
              'Konfigurasi aplikasi tidak tersedia atau tidak valid.',
            ),
          ),
        ),
      ),
    );
  }
}
