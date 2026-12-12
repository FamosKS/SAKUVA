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
      tokenRefresher: sessionController.refreshSession,
      onTerminalAuthFailure: sessionController.clearLocalSession,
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
  } on MissingSupabaseConfiguration catch (error) {
    runApp(SakuvaBootstrapErrorApp(diagnosticCode: error.code));
  } on MissingApiConfiguration catch (error) {
    runApp(SakuvaBootstrapErrorApp(diagnosticCode: error.code));
  } catch (_) {
    runApp(
      const SakuvaBootstrapErrorApp(diagnosticCode: 'APP_BOOTSTRAP_FAILED'),
    );
  }
}

class SakuvaBootstrapErrorApp extends StatelessWidget {
  const SakuvaBootstrapErrorApp({required this.diagnosticCode, super.key});

  final String diagnosticCode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SAKUVA',
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Text(
                    'Konfigurasi aplikasi tidak tersedia atau tidak valid.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Kode diagnostik: $diagnosticCode',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pastikan --dart-define (SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, API_BASE_URL) diisi dan menggunakan HTTPS pada build release.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
