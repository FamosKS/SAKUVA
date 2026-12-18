import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/app.dart';
import 'package:sakuva/app/router.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/auth/auth_service.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/session_controller.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/health_check/health_check_page.dart';
import 'package:sakuva/features/insights/insights_page.dart';
import 'package:sakuva/features/profile/consent_gate.dart';

class _TestAuthService implements AuthService {
  _TestAuthService(this._controller, {this.token});

  final StreamController<SdkAuthEvent> _controller;
  final String? token;

  @override
  Stream<SdkAuthEvent> get events => _controller.stream;

  @override
  bool get hasValidSession => token != null && token!.isNotEmpty;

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
  Future<void> signOut() async {
    _controller.add(const SdkAuthEvent.signedOut());
  }
}

http.Response _jsonOk(Object? data) {
  return http.Response(
    jsonEncode(<String, Object?>{
      'success': true,
      'message': 'ok',
      'data': data,
    }),
    200,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

void main() {
  test('unauthenticated /app/health-check redirects to /login', () {
    expect(authRedirect(AuthStatus.signedOut, '/app/health-check'), '/login');
    expect(authRedirect(AuthStatus.failure, '/app/health-check'), '/login');
    expect(authRedirect(AuthStatus.signedIn, '/app/health-check'), isNull);
  });

  test('unsatisfied under-18 consent redirects /app/health-check to /app/onboarding', () {
    expect(
      consentRedirect(
        phase: ConsentLoadPhase.loaded,
        gate: const ConsentGateStatus(
          isSatisfied: false,
          profileMissing: false,
          requiresGuardianAcknowledgement: true,
          hasAcceptedPrivacyNotice: true,
          hasAcceptedGuardianAcknowledgement: false,
          missingConsents: <String>['guardian_acknowledgement'],
          failureReason: ConsentGateFailureReason.consentMissing,
        ),
        location: '/app/health-check',
      ),
      '/app/onboarding',
    );
  });

  testWidgets(
    'InsightsPage CTA navigates to /app/health-check inside ShellRoute and preserves exact 5 bottom tabs',
    (tester) async {
      final StreamController<SdkAuthEvent> stream =
          StreamController<SdkAuthEvent>.broadcast();
      final SessionController session = SessionController(
        _TestAuthService(stream, token: 'valid-user-jwt'),
      );
      const String periodId = '11111111-1111-4111-8111-111111111111';

      final SakuvaFinancialApi api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => session.validAccessToken,
          httpClient: MockClient((request) async {
            switch (request.url.path) {
              case '/api/v1/profile':
                return _jsonOk(<String, Object?>{
                  'id': 'user-1',
                  'display_name': 'Alya',
                  'education_level': 'Mahasiswa',
                  'age_group': '19-20',
                  'created_at': '2026-11-01T00:00:00Z',
                });
              case '/api/v1/consents':
                return _jsonOk(<Object?>[
                  <String, Object?>{
                    'id': 'c-1',
                    'consent_type': 'privacy_notice',
                    'status': 'accepted',
                    'policy_version': '1.0',
                    'recorded_at': '2026-11-01T00:00:00Z',
                  },
                ]);
              case '/api/v1/periods':
                return _jsonOk(<Object?>[
                  <String, Object?>{
                    'id': periodId,
                    'name': 'November 2026',
                    'start_date': '2026-11-01',
                    'end_date': '2026-11-30',
                    'opening_balance': 1000000,
                    'status': 'ACTIVE',
                  },
                ]);
              case '/api/v1/dashboard/summary':
                return _jsonOk(<String, Object?>{
                  'period_id': periodId,
                  'opening_balance': 1000000,
                  'total_income': 0,
                  'total_expense': 200000,
                  'available_balance': 800000,
                  'budget_status': const <Object?>[],
                  'tracking_status': 'COMPLETE',
                });
              case '/api/v1/intelligence/health-check':
                return _jsonOk(<String, Object?>{
                  'algorithm_version': 'HEALTH_CHECK_V1',
                  'as_of_date': '2026-11-10',
                  'period_id': periodId,
                  'period_name': 'November 2026',
                  'evaluation_start_date': '2026-11-01',
                  'evaluation_end_date': '2026-11-10',
                  'readiness_status': 'SUFFICIENT',
                  'confirmed_days': 8,
                  'elapsed_days': 10,
                  'detail_confirmed_days': 8,
                  'summary_confirmed_days': 0,
                  'unconfirmed_days': 2,
                  'overall_score': 82,
                  'score_band': 'Kebiasaan Terjaga Baik',
                  'score_suppressed': false,
                  'has_limitation_banner': false,
                  'suppression_reason': null,
                  'summary_explanation': 'Data lengkap.',
                  'indicators': const <Object?>[],
                  'limitations': const <String>[],
                  'recommendations': const <Object?>[],
                });
              default:
                return _jsonOk(const <Object?>[]);
            }
          }),
        ),
      );

      final ConsentGateController consent = ConsentGateController(api);
      addTearDown(() async {
        consent.dispose();
        session.dispose();
        await stream.close();
      });

      await tester.pumpWidget(
        SakuvaApp(
          sessionController: session,
          financialApi: api,
          consentController: consent,
        ),
      );
      stream.add(const SdkAuthEvent.initialSession(hasSession: true));
      await tester.pumpAndSettle();

      // Navigate Dashboard -> /app/insights
      await tester.tap(find.byKey(const Key('dashboard_insights_cta')));
      await tester.pumpAndSettle();
      expect(find.byType(InsightsPage), findsOneWidget);

      // Verify InsightsPage secondary CTA >= 44dp and navigate to /app/health-check
      final Finder hcCta = find.byKey(const Key('insights_health_check_cta'));
      expect(hcCta, findsOneWidget);
      await tester.ensureVisible(hcCta);
      await tester.pumpAndSettle();
      expect(tester.getSize(hcCta).height, greaterThanOrEqualTo(44));

      await tester.tap(hcCta);
      await tester.pumpAndSettle();
      expect(find.byType(HealthCheckPage), findsOneWidget);
      expect(find.text('Cek Kesehatan Keuangan'), findsOneWidget);
      expect(find.text('82'), findsOneWidget);

      // Verify exact 5 bottom tabs preserved unchanged
      final NavigationBar navBar = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      expect(navBar.selectedIndex, 3);
      expect(
        navBar.destinations
            .map((d) => (d as NavigationDestination).label)
            .toList(),
        <String>['Beranda', 'Transaksi', 'Anggaran', 'Insight', 'Profil'],
      );
    },
  );
}
