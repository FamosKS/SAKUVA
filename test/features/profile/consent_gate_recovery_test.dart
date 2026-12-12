import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/app.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/auth/auth_service.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/session_controller.dart';
import 'package:sakuva/features/dashboard/dashboard_page.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/profile/consent_gate.dart';
import 'package:sakuva/features/profile/onboarding_page.dart';

const String _kUserId = '11111111-1111-4111-8111-111111111111';
const String _kPeriodId = '22222222-2222-4222-8222-222222222221';

class _RecoveryTestAuthService implements AuthService {
  _RecoveryTestAuthService(this._controller);

  final StreamController<SdkAuthEvent> _controller;
  String token = 'initial-jwt';

  @override
  Stream<SdkAuthEvent> get events => _controller.stream;

  @override
  bool get hasValidSession => true;

  @override
  String? get validAccessToken => token;

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signUp({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signOut() async =>
      _controller.add(const SdkAuthEvent.signedOut());
}

http.Response _ok(Object? data) => http.Response(
  jsonEncode(<String, Object?>{'success': true, 'message': 'ok', 'data': data}),
  200,
  headers: const <String, String>{'content-type': 'application/json'},
);

http.Response _err(int statusCode, String code, String message) =>
    http.Response(
      jsonEncode(<String, Object?>{
        'success': false,
        'error_code': code,
        'message': message,
      }),
      statusCode,
      headers: const <String, String>{'content-type': 'application/json'},
    );

void main() {
  testWidgets(
    'ConsentGate enters apiError on initial failure, recovers once on tokenRefreshed, and restores DashboardPage',
    (tester) async {
      final authStream = StreamController<SdkAuthEvent>.broadcast();
      final authService = _RecoveryTestAuthService(authStream);
      final session = SessionController(authService);

      var failConsentApi = true;
      var profileCalls = 0;

      final api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => session.validAccessToken,
          httpClient: MockClient((request) async {
            switch (request.url.path) {
              case '/api/v1/profile':
                profileCalls += 1;
                if (failConsentApi) {
                  return _err(401, 'UNAUTHORIZED', 'Unauthorized');
                }
                return _ok(<String, Object?>{
                  'id': _kUserId,
                  'display_name': 'Alya',
                  'education_level': 'Mahasiswa',
                  'age_group': '19-20',
                  'created_at': '2026-11-01T00:00:00Z',
                });
              case '/api/v1/consents':
                return _ok(<Object?>[
                  <String, Object?>{
                    'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                    'consent_type': 'privacy_notice',
                    'status': 'accepted',
                    'policy_version': '1.0',
                    'recorded_at': '2026-11-01T00:00:00Z',
                  },
                ]);
              case '/api/v1/periods':
                return _ok(<Object?>[
                  <String, Object?>{
                    'id': _kPeriodId,
                    'name': 'Desember 2026',
                    'start_date': '2026-12-01',
                    'end_date': '2026-12-31',
                    'opening_balance': 500000,
                    'status': 'ACTIVE',
                  },
                ]);
              case '/api/v1/dashboard/summary':
                return _ok(<String, Object?>{
                  'period_id': _kPeriodId,
                  'opening_balance': 500000,
                  'total_income': 1000000,
                  'total_expense': 200000,
                  'available_balance': 1300000,
                  'budget_status': const <Object?>[],
                  'tracking_status': 'COMPLETE',
                });
              default:
                return _ok(const <Object?>[]);
            }
          }),
        ),
      );
      final consent = ConsentGateController(api);
      addTearDown(() async {
        consent.dispose();
        session.dispose();
        await authStream.close();
      });

      await tester.pumpWidget(
        SakuvaApp(
          sessionController: session,
          financialApi: api,
          consentController: consent,
        ),
      );

      // Cold-start recovery stays on /auth/loading while recovering expired token.
      authStream.add(
        const SdkAuthEvent.initialSession(
          hasSession: false,
          isRecovering: true,
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(profileCalls, 0);

      // Recovery completes; initial ConsentGate call hits 401 -> apiError fail-closed.
      authStream.add(const SdkAuthEvent.tokenRefreshed());
      await tester.pumpAndSettle();

      expect(consent.phase, ConsentLoadPhase.loaded);
      expect(consent.gate.failureReason, ConsentGateFailureReason.apiError);
      expect(consent.isSatisfied, isFalse);
      expect(find.byType(DashboardPage), findsNothing);
      expect(
        find.text('Sesi Anda telah berakhir. Silakan masuk kembali.'),
        findsOneWidget,
      );
      expect(profileCalls, 1);

      // Next token refresh succeeds -> ConsentGate automatically recovers once.
      failConsentApi = false;
      authService.token = 'refreshed-jwt';
      authStream.add(const SdkAuthEvent.tokenRefreshed());
      await tester.pumpAndSettle();

      expect(consent.isSatisfied, isTrue);
      expect(profileCalls, 2);
      expect(find.byType(DashboardPage), findsOneWidget);

      // Subsequent token refresh when already satisfied must NOT re-query profile.
      authStream.add(const SdkAuthEvent.tokenRefreshed());
      await tester.pumpAndSettle();
      expect(profileCalls, 2);
    },
  );

  testWidgets(
    'ConsentGate stays fail-closed and routes to Onboarding when recovered profile has missing consent',
    (tester) async {
      final authStream = StreamController<SdkAuthEvent>.broadcast();
      final authService = _RecoveryTestAuthService(authStream);
      final session = SessionController(authService);

      var failFirst = true;
      final api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => session.validAccessToken,
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/v1/profile') {
              if (failFirst) {
                return _err(502, 'UPSTREAM_UNAVAILABLE', 'Upstream down');
              }
              return _ok(<String, Object?>{
                'id': _kUserId,
                'display_name': 'Alya',
                'education_level': 'Mahasiswa',
                'age_group': '19-20',
                'created_at': '2026-11-01T00:00:00Z',
              });
            }
            if (request.url.path == '/api/v1/consents') {
              return _ok(const <Object?>[]);
            }
            return _ok(const <Object?>[]);
          }),
        ),
      );
      final consent = ConsentGateController(api);
      addTearDown(() async {
        consent.dispose();
        session.dispose();
        await authStream.close();
      });

      await tester.pumpWidget(
        SakuvaApp(
          sessionController: session,
          financialApi: api,
          consentController: consent,
        ),
      );

      authStream.add(const SdkAuthEvent.initialSession(hasSession: true));
      await tester.pumpAndSettle();
      expect(consent.gate.failureReason, ConsentGateFailureReason.apiError);
      expect(find.byType(DashboardPage), findsNothing);

      failFirst = false;
      authStream.add(const SdkAuthEvent.tokenRefreshed());
      await tester.pumpAndSettle();

      expect(consent.isSatisfied, isFalse);
      expect(
        consent.gate.failureReason,
        ConsentGateFailureReason.consentMissing,
      );
      expect(find.byType(OnboardingPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
    },
  );
}
