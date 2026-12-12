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
import 'package:sakuva/features/profile/consent_gate.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_page.dart';
import 'package:sakuva/features/what_if/what_if_page.dart';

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

SakuvaFinancialApi _buildMockApi() {
  return SakuvaFinancialApi(
    SakuvaApiClient(
      config: const ApiConfig(baseUrl: 'http://127.0.0.1:8000'),
      tokenProvider: () => 'valid-jwt',
      httpClient: MockClient((request) async {
        final p = request.url.path;
        if (p == '/api/v1/profile') {
          return _jsonOk(<String, Object?>{
            'id': 'u-1',
            'display_name': 'Raka',
            'education_level': 'Mahasiswa S1',
            'age_group': '18-20',
            'created_at': '2026-11-01T00:00:00Z',
          });
        }
        if (p == '/api/v1/consents') {
          return _jsonOk(<Object?>[
            <String, Object?>{
              'id': 'c-1',
              'consent_type': 'privacy_notice',
              'status': 'accepted',
              'policy_version': 'v1.0',
              'recorded_at': '2026-11-01T00:00:00Z',
            },
          ]);
        }
        if (p == '/api/v1/periods') {
          return _jsonOk(<Object?>[
            <String, Object?>{
              'id': 'p-1',
              'name': 'Desember 2026',
              'start_date': '2026-11-18',
              'end_date': '2026-12-17',
              'opening_balance': 200000,
              'status': 'ACTIVE',
            },
          ]);
        }
        if (p == '/api/v1/categories' || p == '/api/v1/budgets') {
          return _jsonOk(const <Object?>[]);
        }
        if (p == '/api/v1/dashboard/summary') {
          return _jsonOk(<String, Object?>{
            'period_id': 'p-1',
            'opening_balance': 200000,
            'total_income': 1500000,
            'total_expense': 700000,
            'available_balance': 800000,
            'budget_status': const <Object?>[],
            'tracking_status': 'COMPLETE',
          });
        }
        return _jsonOk(const <Object?>[]);
      }),
    ),
  );
}

void main() {
  test('unauthenticated /app/scenario-lab redirects to /login', () {
    expect(authRedirect(AuthStatus.signedOut, '/app/scenario-lab'), '/login');
    expect(authRedirect(AuthStatus.failure, '/app/scenario-lab'), '/login');
    expect(
      authRedirect(AuthStatus.loading, '/app/scenario-lab'),
      '/auth/loading',
    );
    expect(authRedirect(AuthStatus.signedIn, '/app/scenario-lab'), isNull);
  });

  test(
    'unsatisfied consent redirects /app/scenario-lab to /app/onboarding',
    () {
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
          location: '/app/scenario-lab',
        ),
        '/app/onboarding',
      );
    },
  );

  testWidgets(
    'BudgetsPage CTA navigates to /app/scenario-lab preserving 5 bottom tabs, index 2, and intact /app/what-if',
    (tester) async {
      final authStream = StreamController<SdkAuthEvent>.broadcast();
      addTearDown(authStream.close);

      final session = SessionController(
        _TestAuthService(authStream, token: 'valid-jwt'),
      );
      addTearDown(session.dispose);

      final api = _buildMockApi();
      final consent = ConsentGateController(api);
      addTearDown(consent.dispose);

      await tester.pumpWidget(
        SakuvaApp(
          sessionController: session,
          financialApi: api,
          consentController: consent,
        ),
      );
      authStream.add(const SdkAuthEvent.initialSession(hasSession: true));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Anggaran'));
      await tester.pumpAndSettle();

      // Verify both CTAs coexist cleanly with >= 44dp height
      final whatIfCta = find.byKey(const Key('budgets_what_if_cta'));
      final scenarioCta = find.byKey(const Key('budgets_scenario_lab_cta'));
      expect(whatIfCta, findsOneWidget);
      expect(scenarioCta, findsOneWidget);
      expect(tester.getSize(scenarioCta).height, greaterThanOrEqualTo(44));

      await tester.ensureVisible(scenarioCta);
      await tester.tap(scenarioCta);
      await tester.pumpAndSettle();

      expect(find.byType(ScenarioLabPage), findsOneWidget);
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(navBar.destinations.length, 5);
      expect(navBar.selectedIndex, 2);

      // Return to Anggaran and confirm /app/what-if still launches cleanly
      await tester.tap(find.text('Anggaran'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(whatIfCta);
      await tester.tap(whatIfCta);
      await tester.pumpAndSettle();
      expect(find.byType(WhatIfPage), findsOneWidget);
    },
  );
}
