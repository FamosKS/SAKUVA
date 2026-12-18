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
import 'package:sakuva/features/forecast/forecast_page.dart';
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

http.Response _jsonNotFound(String message) {
  return http.Response(
    jsonEncode(<String, Object?>{
      'success': false,
      'error_code': 'NOT_FOUND',
      'message': message,
    }),
    404,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

void main() {
  test('unauthenticated /app/forecast redirects to /login', () {
    expect(authRedirect(AuthStatus.signedOut, '/app/forecast'), '/login');
    expect(authRedirect(AuthStatus.failure, '/app/forecast'), '/login');
    expect(authRedirect(AuthStatus.loading, '/app/forecast'), '/auth/loading');
    expect(authRedirect(AuthStatus.signedIn, '/app/forecast'), isNull);
  });

  test('unsatisfied consent redirects /app/forecast to /app/onboarding', () {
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
        location: '/app/forecast',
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
        location: '/app/forecast',
      ),
      isNull,
    );
  });

  testWidgets(
    'Ritme Saku opens Prediksi Saku as the next step and keeps the Insight tab selected',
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
                  'tracking_status': 'UNKNOWN',
                });
              case '/api/v1/dashboard/categories':
              case '/api/v1/dashboard/trends':
              case '/api/v1/forecast/history':
                return _jsonOk(const <Object?>[]);
              case '/api/v1/forecast/latest':
                return _jsonNotFound('Belum ada prediksi.');
              default:
                return _jsonOk(const <Object?>[]);
            }
          }),
        ),
      );
      final ConsentGateController consentController = ConsentGateController(
        api,
      );

      addTearDown(() async {
        consentController.dispose();
        session.dispose();
        await stream.close();
      });

      await tester.pumpWidget(
        SakuvaApp(
          sessionController: session,
          financialApi: api,
          consentController: consentController,
        ),
      );
      stream.add(const SdkAuthEvent.initialSession(hasSession: true));
      await tester.pumpAndSettle();

      // Dashboard exposes only the entry point to the analysis workflow.
      expect(find.byKey(const Key('dashboard_insights_cta')), findsOneWidget);
      expect(find.byKey(const Key('dashboard_forecast_cta')), findsNothing);
      expect(find.byKey(const Key('dashboard_health_check_cta')), findsNothing);
      expect(find.byKey(const Key('dashboard_guidance_cta')), findsNothing);
      expect(
        find.byKey(const Key('dashboard_safe_to_spend_card')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('dashboard_insights_cta')));
      await tester.pumpAndSettle();
      expect(find.text('Ritme Saku'), findsOneWidget);

      // Prediksi Saku is now reached from Ritme Saku, with an accessible touch target.
      final Finder forecastCta = find.byKey(
        const Key('insights_forecast_cta'),
      );
      expect(forecastCta, findsOneWidget);
      expect(tester.getSize(forecastCta).height, greaterThanOrEqualTo(44));
      await tester.ensureVisible(forecastCta);

      await tester.tap(forecastCta);
      await tester.pumpAndSettle();

      expect(find.byType(ForecastPage), findsOneWidget);
      expect(find.text('Prediksi Saku'), findsOneWidget);

      // Confirm exact 5 bottom navigation destinations and Insight index 3 selected
      final NavigationBar navBar = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      expect(navBar.destinations.length, 5);
      expect(navBar.selectedIndex, 3);
      expect(
        navBar.destinations
            .map((Widget w) => (w as NavigationDestination).label)
            .toList(),
        <String>['Beranda', 'Transaksi', 'Anggaran', 'Insight', 'Profil'],
      );
    },
  );
}
