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
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/forecast/forecast_page.dart';
import 'package:sakuva/features/profile/consent_gate.dart';
import 'package:sakuva/features/scenario_lab/scenario_lab_page.dart';

const String _kPeriodId = '22222222-2222-4222-8222-222222222221';

class _TestAuthService implements AuthService {
  _TestAuthService(this._ctrl);
  final StreamController<SdkAuthEvent> _ctrl;

  @override
  Stream<SdkAuthEvent> get events => _ctrl.stream;

  @override
  bool get hasValidSession => true;

  @override
  String? get validAccessToken => 'synthetic-jwt';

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
  Future<void> signOut() async => _ctrl.add(const SdkAuthEvent.signedOut());
}

http.Response _ok(Object? data) => http.Response(
  jsonEncode(<String, Object?>{'success': true, 'message': 'ok', 'data': data}),
  200,
  headers: const <String, String>{'content-type': 'application/json'},
);

SakuvaFinancialApi _buildApi(SessionController session) {
  return SakuvaFinancialApi(
    SakuvaApiClient(
      config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
      tokenProvider: () => session.validAccessToken,
      httpClient: MockClient((request) async {
        switch (request.url.path) {
          case '/api/v1/profile':
            return _ok(<String, Object?>{
              'id': '11111111-1111-4111-8111-111111111111',
              'display_name': 'Alya Pratama',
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
              'total_income': 3000000,
              'total_expense': 919250,
              'available_balance': 2580750,
              'budget_status': const <Object?>[],
              'tracking_status': 'COMPLETE',
            });
          default:
            return _ok(const <Object?>[]);
        }
      }),
    ),
  );
}

void main() {
  testWidgets(
    'VA-FL-01: 360x820dp @ 1.3x text scale renders 5 approved nav tabs, uncrushed guidance banner, and single-line transaction segments',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1640); // 360x820dp @ 2x
      tester.view.devicePixelRatio = 2.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.reset();
      });

      final stream = StreamController<SdkAuthEvent>.broadcast();
      final session = SessionController(_TestAuthService(stream));
      final api = _buildApi(session);
      final consent = ConsentGateController(api);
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

      // Verify exact 5 navigation tabs and UX-F04 non-colliding labels at 360dp @ 1.3x.
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(
        navBar.destinations
            .map((d) => (d as NavigationDestination).label)
            .toList(),
        <String>['Beranda', 'Transaksi', 'Anggaran', 'Insight', 'Profil'],
      );
      final Rect transaksiNavRect = tester.getRect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Transaksi'),
        ),
      );
      final Rect anggaranNavRect = tester.getRect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Anggaran'),
        ),
      );
      expect(transaksiNavRect.right, lessThan(anggaranNavRect.left));

      // Verify M-02 Beranda Hero Balance Card with spacious Pemasukan/Pengeluaran presentation.
      final heroCard = find.byKey(const Key('dashboard_hero_balance_card'));
      expect(heroCard, findsOneWidget);
      expect(
        find.descendant(of: heroCard, matching: find.text('SALDO TERSEDIA')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heroCard, matching: find.text('Pemasukan')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: heroCard, matching: find.text('Pengeluaran')),
        findsOneWidget,
      );

      // The lean dashboard promotes one primary entry into Ritme Saku & Prediksi.
      final ritmeSakuEntry = find.byKey(
        const Key('dashboard_insights_cta'),
      );
      expect(ritmeSakuEntry, findsOneWidget);
      expect(tester.getSize(ritmeSakuEntry).height, greaterThanOrEqualTo(44));

      // Navigate to Transaksi and verify UX-F02 uncrushed header, M-03 summary card, SegmentedButton & short date labels.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Transaksi'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final Size transaksiSubtitleSize = tester.getSize(
        find.text('Catatan kecil, gambaran besar.'),
      );
      expect(transaksiSubtitleSize.width, greaterThanOrEqualTo(200));

      expect(
        find.byKey(const Key('transactions_summary_card')),
        findsOneWidget,
      );
      final segmented = tester.widget<SegmentedButton<dynamic>>(
        find.byWidgetPredicate((w) => w is SegmentedButton),
      );
      expect(segmented.showSelectedIcon, isFalse);
      expect(find.text('Dari'), findsOneWidget);
      expect(find.text('Sampai'), findsOneWidget);

      // Navigate to Profil and verify M-06 profile hero card.
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Profil'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        find.byKey(const Key('settings_profile_hero_card')),
        findsOneWidget,
      );
      expect(find.text('Profil terverifikasi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'UX-F03 & UX-F08: Forecast as_of_date stays single-line and Scenario Lab cards do not clip at 360x820dp',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1640);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final stream = StreamController<SdkAuthEvent>.broadcast();
      final session = SessionController(_TestAuthService(stream));
      final api = _buildApi(session);
      addTearDown(() async {
        session.dispose();
        await stream.close();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ForecastPage(api: api)),
        ),
      );
      await tester.pumpAndSettle();

      final Finder dateFinder = find.byKey(
        const Key('forecast_as_of_date_value'),
      );
      expect(dateFinder, findsOneWidget);
      // Single-line ISO date must stay compact in height (< 32dp) without mid-date wrap.
      expect(tester.getSize(dateFinder).height, lessThan(32));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: ScenarioLabPage())),
      );
      await tester.pumpAndSettle();

      final Finder sl01 = find.byKey(const Key('scenario_lab_pick_SL-01'));
      expect(sl01, findsOneWidget);
      expect(tester.getRect(sl01).right, lessThanOrEqualTo(360));
      expect(tester.getSize(sl01).height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    },
  );
}
