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
  test('unauthenticated /app/insights redirects to /login', () {
    expect(authRedirect(AuthStatus.signedOut, '/app/insights'), '/login');
    expect(authRedirect(AuthStatus.failure, '/app/insights'), '/login');
    expect(authRedirect(AuthStatus.signedIn, '/app/insights'), isNull);
  });

  test('unsatisfied consent redirects /app/insights to /app/onboarding', () {
    expect(
      consentRedirect(
        phase: ConsentLoadPhase.loaded,
        gate: const ConsentGateStatus(
          isSatisfied: false,
          profileMissing: false,
          requiresGuardianAcknowledgement: false,
          hasAcceptedPrivacyNotice: false,
          hasAcceptedGuardianAcknowledgement: false,
          missingConsents: <String>['privacy_notice'],
          failureReason: ConsentGateFailureReason.consentMissing,
        ),
        location: '/app/insights',
      ),
      '/app/onboarding',
    );
    expect(
      consentRedirect(
        phase: ConsentLoadPhase.loaded,
        gate: const ConsentGateStatus(
          isSatisfied: true,
          profileMissing: false,
          requiresGuardianAcknowledgement: false,
          hasAcceptedPrivacyNotice: true,
          hasAcceptedGuardianAcknowledgement: false,
          missingConsents: <String>[],
          failureReason: null,
        ),
        location: '/app/insights',
      ),
      isNull,
    );
  });

  testWidgets(
    'Dashboard CTA navigates to /app/insights while keeping exact 5 bottom tabs unchanged',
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
              case '/api/v1/categories':
                return _jsonOk(const <Object?>[]);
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
              case '/api/v1/dashboard/categories':
              case '/api/v1/dashboard/trends':
              case '/api/v1/intelligence/behavior/insights':
                return _jsonOk(const <Object?>[]);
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

      // Verify exact 5 bottom navigation tabs on Dashboard.
      final NavigationBar navBefore = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      expect(navBefore.destinations.length, 5);
      expect(
        navBefore.destinations
            .map((d) => (d as NavigationDestination).label)
            .toList(),
        <String>[
          'Dashboard',
          'Transaksi',
          'Anggaran',
          'Tracking',
          'Pengaturan',
        ],
      );

      // Tap Dashboard CTA to navigate to /app/insights.
      final Finder insightsCta = find.byKey(
        const Key('dashboard_insights_cta'),
      );
      expect(insightsCta, findsOneWidget);
      await tester.tap(insightsCta);
      await tester.pumpAndSettle();

      expect(find.byType(InsightsPage), findsOneWidget);
      expect(find.text('Ritme Saku'), findsOneWidget);

      // Verify exact 5 bottom navigation tabs remain unchanged on /app/insights.
      final NavigationBar navAfter = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      expect(navAfter.destinations.length, 5);
    },
  );
}
