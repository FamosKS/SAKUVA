import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/app.dart';
import 'package:sakuva/app/router.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/auth/auth_service.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/session_controller.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/profile/consent_gate.dart';
import 'package:sakuva/features/team/team_data.dart';
import 'package:sakuva/features/team/team_page.dart';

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
      'message': 'OK',
      'data': data,
    }),
    200,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

SakuvaFinancialApi _buildSettingsApi() {
  final client = SakuvaApiClient(
    config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
    tokenProvider: () => 'valid-test-jwt',
    httpClient: MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/profile') {
        return _jsonOk(<String, Object?>{
          'id': '11111111-1111-4111-8111-111111111111',
          'display_name': 'Alya',
          'education_level': 'Mahasiswa',
          'age_group': '19-20',
          'created_at': '2026-11-01T00:00:00Z',
        });
      }
      if (path == '/api/v1/consents') {
        return _jsonOk(<Object?>[
          <String, Object?>{
            'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
            'consent_type': 'privacy_notice',
            'status': 'accepted',
            'policy_version': '1.0',
            'recorded_at': '2026-11-01T01:00:00Z',
          },
        ]);
      }
      if (path == '/api/v1/dashboard/summary') {
        return _jsonOk(<String, Object?>{
          'period_id': null,
          'opening_balance': 0,
          'total_income': 0,
          'total_expense': 0,
          'available_balance': 0,
          'budget_status': const <Object?>[],
          'tracking_status': 'UNKNOWN',
        });
      }
      return _jsonOk(const <Object?>[]);
    }),
  );
  return SakuvaFinancialApi(client);
}

void main() {
  test('unauthenticated /app/team redirects to /login cleanly', () {
    expect(authRedirect(AuthStatus.signedOut, '/app/team'), '/login');
    expect(authRedirect(AuthStatus.failure, '/app/team'), '/login');
    expect(authRedirect(AuthStatus.loading, '/app/team'), '/auth/loading');
    expect(authRedirect(AuthStatus.signedIn, '/app/team'), isNull);
  });

  testWidgets(
    'DevelopmentTeamPage displays verified SAKUVA team members, academic icons, and 44dp+ back button',
    (tester) async {
      var backTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: SakuvaTheme.light(),
          home: Scaffold(
            body: DevelopmentTeamPage(onBack: () => backTapped = true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('team_header_banner')), findsOneWidget);
      expect(find.text('Tim Pengembang'), findsOneWidget);
      expect(find.text(kSakuvaTeamDescription), findsOneWidget);

      for (final member in kSakuvaTeamMembers) {
        expect(
          find.byKey(Key('team_member_card_${member.nim}')),
          findsOneWidget,
        );
        expect(find.text(member.fullName), findsOneWidget);
        expect(find.text('NIM ${member.nim}'), findsOneWidget);
        expect(find.text(member.contribution), findsOneWidget);
      }

      // Consistent academic icons (1 in header pill + 1 per member card)
      expect(find.byIcon(Icons.school_outlined), findsNWidgets(3));
      expect(find.text('Pengembang'), findsNWidgets(2));
      expect(find.text('Program Studi Informatika'), findsNWidgets(3));

      final backButton = find.byKey(const Key('team_back_button'));
      expect(tester.getSize(backButton).height, greaterThanOrEqualTo(44));
      await tester.tap(backButton);
      await tester.pumpAndSettle();
      expect(backTapped, isTrue);
    },
  );

  testWidgets(
    'DevelopmentTeamPage renders responsively without overflow at 320x640, 360x820 @ 1.3x, and 900x800',
    (tester) async {
      final scenarios = <({Size physical, double dpr, double scale})>[
        (physical: const Size(320, 640), dpr: 1.0, scale: 1.0),
        (physical: const Size(720, 1640), dpr: 2.0, scale: 1.3),
        (physical: const Size(900, 800), dpr: 1.0, scale: 1.0),
      ];

      for (final s in scenarios) {
        tester.view.physicalSize = s.physical;
        tester.view.devicePixelRatio = s.dpr;
        tester.platformDispatcher.textScaleFactorTestValue = s.scale;
        addTearDown(() {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          tester.view.reset();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: const Scaffold(body: DevelopmentTeamPage()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Profil (/app/settings) navigates to /app/team preserving 5 bottom tabs and returns cleanly on Back',
    (tester) async {
      final authStream = StreamController<SdkAuthEvent>.broadcast();
      addTearDown(authStream.close);

      final session = SessionController(
        _TestAuthService(authStream, token: 'valid-test-jwt'),
      );
      addTearDown(session.dispose);

      final api = _buildSettingsApi();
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

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      final teamEntry = find.byKey(const Key('settings_team_entry_button'));
      await tester.scrollUntilVisible(
        teamEntry,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(teamEntry, findsOneWidget);

      await tester.tap(teamEntry);
      await tester.pumpAndSettle();

      expect(find.byType(DevelopmentTeamPage), findsOneWidget);
      expect(find.byKey(const Key('team_header_banner')), findsOneWidget);
      expect(find.text('Famos Kinlyvent Sarumaha'), findsOneWidget);
      expect(find.text('Muhammad Zahran'), findsOneWidget);

      // 5 bottom navigation tabs remain intact with Profil selected
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(navBar.destinations.length, 5);
      expect(navBar.selectedIndex, 4);

      await tester.tap(find.byKey(const Key('team_back_button')));
      await tester.pumpAndSettle();

      expect(find.text('Pengaturan'), findsOneWidget);
      expect(find.byType(DevelopmentTeamPage), findsNothing);
    },
  );
}
