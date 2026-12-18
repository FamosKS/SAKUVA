import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/app.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/format/rupiah_formatter.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/auth/auth_service.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/session_controller.dart';
import 'package:sakuva/features/budgets/budgets_page.dart';
import 'package:sakuva/features/dashboard/dashboard_page.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/insights/insights_page.dart';
import 'package:sakuva/features/profile/consent_gate.dart';
import 'package:sakuva/features/profile/onboarding_page.dart';
import 'package:sakuva/features/profile/settings_page.dart';
import 'package:sakuva/features/tracking/tracking_page.dart';

const String _kUserId = '11111111-1111-4111-8111-111111111111';
const String _kPeriodId = '22222222-2222-4222-8222-222222222221';
const String _kCategoryId = '33333333-3333-4333-8333-333333333331';

class _TestAuthService implements AuthService {
  _TestAuthService(this._controller);

  final StreamController<SdkAuthEvent> _controller;

  @override
  Stream<SdkAuthEvent> get events => _controller.stream;

  @override
  bool get hasValidSession => true;

  @override
  String? get validAccessToken => 'valid-user-jwt';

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

enum _ConsentRefreshPhase { bootstrap, settingsIdle, postPut, shellRetry }

http.Response _jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

http.Response _okResponse(Object? data, {int statusCode = 200}) {
  return _jsonResponse(<String, Object?>{
    'success': true,
    'message': 'OK',
    'data': data,
  }, statusCode: statusCode);
}

http.Response _errorResponse({
  required int statusCode,
  required String errorCode,
  required String message,
}) {
  return _jsonResponse(<String, Object?>{
    'success': false,
    'error_code': errorCode,
    'message': message,
  }, statusCode: statusCode);
}

Map<String, Object?> _profileJson({
  String displayName = 'Alya',
  String educationLevel = 'Mahasiswa',
  String ageGroup = '19-20',
}) {
  return <String, Object?>{
    'id': _kUserId,
    'display_name': displayName,
    'education_level': educationLevel,
    'age_group': ageGroup,
    'created_at': '2026-11-01T00:00:00Z',
  };
}

Map<String, Object?> _consentJson({
  required String id,
  required String consentType,
  String status = 'accepted',
  String policyVersion = '1.0',
  String recordedAt = '2026-11-24T01:00:00Z',
}) {
  return <String, Object?>{
    'id': id,
    'consent_type': consentType,
    'status': status,
    'policy_version': policyVersion,
    'recorded_at': recordedAt,
  };
}

Map<String, Object?> _periodJson() {
  return <String, Object?>{
    'id': _kPeriodId,
    'name': 'November 2026',
    'start_date': '2026-11-01',
    'end_date': '2026-11-30',
    'opening_balance': 500000,
    'status': 'ACTIVE',
  };
}

Map<String, Object?> _categoryJson() {
  return <String, Object?>{
    'id': _kCategoryId,
    'name': 'Makan & Minum',
    'transaction_type': 'EXPENSE',
    'is_active': true,
  };
}

Map<String, Object?> _dashboardSummaryJson({
  String? periodId = _kPeriodId,
  int? openingBalance = 500000,
  int totalIncome = 150000,
  int totalExpense = 200000,
  int availableBalance = 450000,
}) {
  return <String, Object?>{
    'period_id': periodId,
    'opening_balance': openingBalance,
    'total_income': totalIncome,
    'total_expense': totalExpense,
    'available_balance': availableBalance,
    'budget_status': const <Object?>[],
    'tracking_status': 'UNKNOWN',
  };
}

SakuvaFinancialApi _buildApi(
  SessionController session,
  MockClientHandler handler,
) {
  return SakuvaFinancialApi(
    SakuvaApiClient(
      config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
      tokenProvider: () => session.validAccessToken,
      httpClient: MockClient(handler),
    ),
  );
}

Future<void> _tapNavTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

int _selectedNavIndex(WidgetTester tester) {
  return tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
}

void main() {
  group('Stage 2B-4 production router integration', () {
    testWidgets(
      'Test 1: NavigationBar exposes exact 5 labels (Beranda, Transaksi, Anggaran, Insight, Profil), visits Budgets, Insight, and Profil, and remounts a fresh DashboardPage on return',
      (tester) async {
        var dashboardSummaryCalls = 0;

        final stream = StreamController<SdkAuthEvent>.broadcast();
        final session = SessionController(_TestAuthService(stream));
        final api = _buildApi(session, (request) async {
          final path = request.url.path;
          if (path == '/api/v1/profile' && request.method == 'GET') {
            return _okResponse(_profileJson());
          }
          if (path == '/api/v1/consents' && request.method == 'GET') {
            return _okResponse(<Object?>[
              _consentJson(
                id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                consentType: 'privacy_notice',
              ),
            ]);
          }
          if (path == '/api/v1/periods' && request.method == 'GET') {
            return _okResponse(<Object?>[_periodJson()]);
          }
          if (path == '/api/v1/categories' && request.method == 'GET') {
            return _okResponse(<Object?>[_categoryJson()]);
          }
          if (path == '/api/v1/budgets' && request.method == 'GET') {
            return _okResponse(const <Object?>[]);
          }
          if (path.startsWith('/api/v1/tracking/days/') &&
              request.method == 'GET') {
            final date = path.substring('/api/v1/tracking/days/'.length);
            return _okResponse(<String, Object?>{
              'tracking_date': date,
              'status': 'UNKNOWN',
              'confirmed_at': null,
            });
          }
          if (path == '/api/v1/dashboard/summary' && request.method == 'GET') {
            dashboardSummaryCalls += 1;
            return _okResponse(
              _dashboardSummaryJson(
                availableBalance: dashboardSummaryCalls == 1 ? 450000 : 700000,
              ),
            );
          }
          if (path == '/api/v1/dashboard/categories' ||
              path == '/api/v1/dashboard/trends' ||
              path == '/api/v1/intelligence/behavior/insights') {
            return _okResponse(const <Object?>[]);
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unhandled ${request.method} $path',
          );
        });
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

        // Initial DashboardPage mount -> 1 summary request.
        expect(find.byType(DashboardPage), findsOneWidget);
        expect(_selectedNavIndex(tester), 0);
        expect(dashboardSummaryCalls, 1);
        expect(
          find.textContaining(RupiahFormatter.format(450000)),
          findsWidgets,
        );
        final originalDashboardState = tester.state(find.byType(DashboardPage));

        // Verify exact 5 bottom navigation labels per approved Design System decision.
        final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
        expect(
          navBar.destinations
              .map((d) => (d as NavigationDestination).label)
              .toList(),
          <String>['Beranda', 'Transaksi', 'Anggaran', 'Insight', 'Profil'],
        );
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Dashboard'),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Pengaturan'),
          ),
          findsNothing,
        );

        // Navigate across tabs.
        await _tapNavTab(tester, 'Anggaran');
        expect(find.byType(BudgetsPage), findsOneWidget);
        expect(_selectedNavIndex(tester), 2);

        await _tapNavTab(tester, 'Insight');
        expect(find.byType(InsightsPage), findsOneWidget);
        expect(_selectedNavIndex(tester), 3);

        await _tapNavTab(tester, 'Profil');
        expect(find.byType(SettingsPage), findsOneWidget);
        expect(_selectedNavIndex(tester), 4);
        expect(dashboardSummaryCalls, 1);

        // Return to Beranda -> fresh State + 2nd summary request + updated KPI.
        await _tapNavTab(tester, 'Beranda');
        expect(find.byType(DashboardPage), findsOneWidget);
        expect(_selectedNavIndex(tester), 0);
        expect(dashboardSummaryCalls, 2);

        final remountedDashboardState = tester.state(
          find.byType(DashboardPage),
        );
        expect(
          identical(remountedDashboardState, originalDashboardState),
          isFalse,
        );
        expect(
          find.textContaining(RupiahFormatter.format(700000)),
          findsWidgets,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Test 2: Settings age_group change to 17-18 refreshes consent while unmounting SettingsPage and redirects fail-closed to /app/onboarding',
      (tester) async {
        var currentAgeGroup = '19-20';
        var putProfileCalls = 0;
        var holdNextConsent = false;
        final consentReached = Completer<void>();
        final consentGate = Completer<http.Response>();

        final stream = StreamController<SdkAuthEvent>.broadcast();
        final session = SessionController(_TestAuthService(stream));
        final api = _buildApi(session, (request) async {
          final path = request.url.path;
          if (path == '/api/v1/profile' && request.method == 'GET') {
            return _okResponse(_profileJson(ageGroup: currentAgeGroup));
          }
          if (path == '/api/v1/profile' && request.method == 'PUT') {
            putProfileCalls += 1;
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            currentAgeGroup = body['age_group'] as String;
            holdNextConsent = true;
            return _okResponse(
              _profileJson(
                displayName: body['display_name'] as String,
                educationLevel: body['education_level'] as String,
                ageGroup: currentAgeGroup,
              ),
            );
          }
          if (path == '/api/v1/consents' && request.method == 'GET') {
            if (holdNextConsent) {
              holdNextConsent = false;
              consentReached.complete();
              return consentGate.future;
            }
            return _okResponse(<Object?>[
              _consentJson(
                id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                consentType: 'privacy_notice',
              ),
            ]);
          }
          if (path == '/api/v1/periods' ||
              path == '/api/v1/categories' ||
              path == '/api/v1/dashboard/categories' ||
              path == '/api/v1/dashboard/trends') {
            return _okResponse(const <Object?>[]);
          }
          if (path == '/api/v1/dashboard/summary') {
            return _okResponse(_dashboardSummaryJson(periodId: null));
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unhandled ${request.method} $path',
          );
        });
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

        await _tapNavTab(tester, 'Profil');
        expect(find.byType(SettingsPage), findsOneWidget);

        await tester.tap(find.byKey(const Key('settings_age_group_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('17–18 tahun').last);
        await tester.pumpAndSettle();

        final saveButton = find.byKey(
          const Key('settings_save_profile_button'),
        );
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);

        await consentReached.future;
        await tester.pump();
        await tester.pump();

        // Shell replaces SettingsPage with loading indicator while refresh is pending.
        expect(
          find.text('Memverifikasi profil dan persetujuan...'),
          findsOneWidget,
        );
        expect(find.byType(SettingsPage), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);

        consentGate.complete(
          _okResponse(<Object?>[
            _consentJson(
              id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
              consentType: 'privacy_notice',
            ),
          ]),
        );
        await tester.pumpAndSettle();

        expect(putProfileCalls, 1);
        expect(consent.isSatisfied, isFalse);
        expect(
          consent.gate.failureReason,
          ConsentGateFailureReason.consentMissing,
        );
        expect(find.byType(OnboardingPage), findsOneWidget);
        expect(find.byType(SettingsPage), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Test 3: isolates bootstrap, post-PUT, and shell Coba Lagi consent refreshes without duplicating PUT /profile',
      (tester) async {
        var phase = _ConsentRefreshPhase.bootstrap;
        var bootstrapConsentGets = 0;
        var postPutConsentGets = 0;
        var retryConsentGets = 0;
        var putProfileCalls = 0;
        var persistedDisplayName = 'Alya';

        final postPutConsentReached = Completer<void>();
        final postPutConsentGate = Completer<http.Response>();

        final stream = StreamController<SdkAuthEvent>.broadcast();
        final session = SessionController(_TestAuthService(stream));
        final api = _buildApi(session, (request) async {
          final path = request.url.path;
          if (path == '/api/v1/profile' && request.method == 'GET') {
            return _okResponse(_profileJson(displayName: persistedDisplayName));
          }
          if (path == '/api/v1/profile' && request.method == 'PUT') {
            putProfileCalls += 1;
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            persistedDisplayName = body['display_name'] as String;
            return _okResponse(
              _profileJson(
                displayName: persistedDisplayName,
                educationLevel: body['education_level'] as String,
                ageGroup: body['age_group'] as String,
              ),
            );
          }
          if (path == '/api/v1/consents' && request.method == 'GET') {
            switch (phase) {
              case _ConsentRefreshPhase.bootstrap:
                bootstrapConsentGets += 1;
                return _okResponse(<Object?>[
                  _consentJson(
                    id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                    consentType: 'privacy_notice',
                  ),
                ]);
              case _ConsentRefreshPhase.settingsIdle:
                fail('Unexpected consent GET while opening SettingsPage');
              case _ConsentRefreshPhase.postPut:
                postPutConsentGets += 1;
                postPutConsentReached.complete();
                return postPutConsentGate.future;
              case _ConsentRefreshPhase.shellRetry:
                retryConsentGets += 1;
                return _okResponse(<Object?>[
                  _consentJson(
                    id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                    consentType: 'privacy_notice',
                  ),
                ]);
            }
          }
          if (path == '/api/v1/periods' ||
              path == '/api/v1/categories' ||
              path == '/api/v1/dashboard/categories' ||
              path == '/api/v1/dashboard/trends') {
            return _okResponse(const <Object?>[]);
          }
          if (path == '/api/v1/dashboard/summary') {
            return _okResponse(_dashboardSummaryJson(periodId: null));
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unhandled ${request.method} $path',
          );
        });
        final consent = ConsentGateController(api);
        addTearDown(() async {
          consent.dispose();
          session.dispose();
          await stream.close();
        });

        // Phase 1: Bootstrap settled (1, 0, 0, 0).
        await tester.pumpWidget(
          SakuvaApp(
            sessionController: session,
            financialApi: api,
            consentController: consent,
          ),
        );
        stream.add(const SdkAuthEvent.initialSession(hasSession: true));
        await tester.pumpAndSettle();

        expect(bootstrapConsentGets, 1);
        expect(postPutConsentGets, 0);
        expect(retryConsentGets, 0);
        expect(putProfileCalls, 0);
        expect(consent.isSatisfied, isTrue);

        // Phase 2: SettingsPage opened (1, 0, 0, 0).
        phase = _ConsentRefreshPhase.settingsIdle;
        await _tapNavTab(tester, 'Profil');
        expect(find.byType(SettingsPage), findsOneWidget);
        expect(bootstrapConsentGets, 1);
        expect(postPutConsentGets, 0);
        expect(retryConsentGets, 0);
        expect(putProfileCalls, 0);

        // Phase 3: Profile PUT completed; post-PUT consent refresh pending (1, 1, 0, 1).
        await tester.enterText(
          find.byKey(const Key('settings_display_name_input')),
          'Alya Terbaru',
        );
        phase = _ConsentRefreshPhase.postPut;
        final saveButton = find.byKey(
          const Key('settings_save_profile_button'),
        );
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);

        await postPutConsentReached.future;
        await tester.pump();
        await tester.pump();

        expect(bootstrapConsentGets, 1);
        expect(postPutConsentGets, 1);
        expect(retryConsentGets, 0);
        expect(putProfileCalls, 1);
        expect(
          find.text('Memverifikasi profil dan persetujuan...'),
          findsOneWidget,
        );
        expect(find.byType(SettingsPage), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);

        // Phase 4: Post-PUT consent refresh returns 500 apiError (1, 1, 0, 1).
        postPutConsentGate.complete(
          _errorResponse(
            statusCode: 500,
            errorCode: 'UPSTREAM_UNAVAILABLE',
            message: 'Consent service unavailable',
          ),
        );
        await tester.pumpAndSettle();

        expect(bootstrapConsentGets, 1);
        expect(postPutConsentGets, 1);
        expect(retryConsentGets, 0);
        expect(putProfileCalls, 1);
        expect(consent.isSatisfied, isFalse);
        expect(consent.gate.failureReason, ConsentGateFailureReason.apiError);
        expect(find.text('Coba Lagi'), findsOneWidget);
        expect(find.byType(SettingsPage), findsNothing);
        expect(find.byType(OnboardingPage), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);
        expect(tester.takeException(), isNull);

        // Phase 5: Shell retry succeeds without repeating PUT /profile (1, 1, 1, 1).
        phase = _ConsentRefreshPhase.shellRetry;
        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(bootstrapConsentGets, 1);
        expect(postPutConsentGets, 1);
        expect(retryConsentGets, 1);
        expect(putProfileCalls, 1);
        expect(consent.isSatisfied, isTrue);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(_selectedNavIndex(tester), 4);
        expect(find.byType(SettingsPage), findsOneWidget);
        final displayNameField = tester.widget<TextField>(
          find.byKey(const Key('settings_display_name_input')),
        );
        expect(displayNameField.controller?.text, 'Alya Terbaru');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Test 4: invalidData and truncatedHistory consent refreshes fail closed via production consentRedirect with verified 5x100 pagination',
      (tester) async {
        // Sub-case A: invalidData (malformed recorded_at) during post-PUT refresh.
        {
          var postPutActive = false;
          final consentReached = Completer<void>();
          final consentGate = Completer<http.Response>();

          final stream = StreamController<SdkAuthEvent>.broadcast();
          final session = SessionController(_TestAuthService(stream));
          final api = _buildApi(session, (request) async {
            final path = request.url.path;
            if (path == '/api/v1/profile' && request.method == 'GET') {
              return _okResponse(_profileJson());
            }
            if (path == '/api/v1/profile' && request.method == 'PUT') {
              postPutActive = true;
              return _okResponse(_profileJson(displayName: 'Alya Invalid'));
            }
            if (path == '/api/v1/consents' && request.method == 'GET') {
              if (!postPutActive) {
                return _okResponse(<Object?>[
                  _consentJson(
                    id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                    consentType: 'privacy_notice',
                  ),
                ]);
              }
              consentReached.complete();
              return consentGate.future;
            }
            if (path == '/api/v1/periods' ||
                path == '/api/v1/categories' ||
                path == '/api/v1/dashboard/categories' ||
                path == '/api/v1/dashboard/trends') {
              return _okResponse(const <Object?>[]);
            }
            if (path == '/api/v1/dashboard/summary') {
              return _okResponse(_dashboardSummaryJson(periodId: null));
            }
            return _errorResponse(
              statusCode: 404,
              errorCode: 'NOT_FOUND',
              message: 'Unhandled',
            );
          });
          final consent = ConsentGateController(api);
          try {
            await tester.pumpWidget(
              SakuvaApp(
                sessionController: session,
                financialApi: api,
                consentController: consent,
              ),
            );
            stream.add(const SdkAuthEvent.initialSession(hasSession: true));
            await tester.pumpAndSettle();

            await _tapNavTab(tester, 'Profil');
            final saveButton = find.byKey(
              const Key('settings_save_profile_button'),
            );
            await tester.ensureVisible(saveButton);
            await tester.tap(saveButton);

            await consentReached.future;
            await tester.pump();
            await tester.pump();
            expect(find.byType(SettingsPage), findsNothing);
            expect(find.byType(NavigationBar), findsNothing);

            consentGate.complete(
              _okResponse(<Object?>[
                _consentJson(
                  id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2',
                  consentType: 'privacy_notice',
                  recordedAt: 'not-a-timestamp',
                ),
              ]),
            );
            await tester.pumpAndSettle();

            expect(consent.isSatisfied, isFalse);
            expect(
              consent.gate.failureReason,
              ConsentGateFailureReason.invalidData,
            );
            expect(find.byType(OnboardingPage), findsOneWidget);
            expect(find.byType(SettingsPage), findsNothing);
            expect(find.byType(NavigationBar), findsNothing);
            expect(tester.takeException(), isNull);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
            consent.dispose();
            session.dispose();
            await stream.close();
          }
        }

        // Sub-case B: truncatedHistory across exact 5 pages x 100 valid
        // ALLOWED_CONSENT_TYPES records (adult 19-20 receiving
        // guardian_acknowledgement while privacy_notice stays unresolved).
        {
          var postPutActive = false;
          final requestedPages = <int>[];
          final requestedPageSizes = <String?>[];
          final page1Reached = Completer<void>();
          final page1Gate = Completer<http.Response>();

          List<Map<String, Object?>> buildPageItems(int page) {
            return List<Map<String, Object?>>.generate(
              kConsentPageSize,
              (index) => _consentJson(
                id:
                    '00000000-0000-4000-8000-'
                    '${(page * 1000 + index).toString().padLeft(12, '0')}',
                consentType: 'guardian_acknowledgement',
                status: 'accepted',
                policyVersion: '1.0',
                recordedAt: '2026-11-24T01:00:00Z',
              ),
            );
          }

          final stream = StreamController<SdkAuthEvent>.broadcast();
          final session = SessionController(_TestAuthService(stream));
          final api = _buildApi(session, (request) async {
            final path = request.url.path;
            if (path == '/api/v1/profile' && request.method == 'GET') {
              return _okResponse(_profileJson(ageGroup: '19-20'));
            }
            if (path == '/api/v1/profile' && request.method == 'PUT') {
              postPutActive = true;
              return _okResponse(
                _profileJson(displayName: 'Alya Truncated', ageGroup: '19-20'),
              );
            }
            if (path == '/api/v1/consents' && request.method == 'GET') {
              if (!postPutActive) {
                return _okResponse(<Object?>[
                  _consentJson(
                    id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                    consentType: 'privacy_notice',
                  ),
                ]);
              }
              final page = int.parse(
                request.url.queryParameters['page'] ?? '0',
              );
              requestedPages.add(page);
              requestedPageSizes.add(request.url.queryParameters['page_size']);
              if (page == 1) {
                page1Reached.complete();
                return page1Gate.future;
              }
              return _okResponse(buildPageItems(page));
            }
            if (path == '/api/v1/periods' ||
                path == '/api/v1/categories' ||
                path == '/api/v1/dashboard/categories' ||
                path == '/api/v1/dashboard/trends') {
              return _okResponse(const <Object?>[]);
            }
            if (path == '/api/v1/dashboard/summary') {
              return _okResponse(_dashboardSummaryJson(periodId: null));
            }
            return _errorResponse(
              statusCode: 404,
              errorCode: 'NOT_FOUND',
              message: 'Unhandled',
            );
          });
          final consent = ConsentGateController(api);
          try {
            await tester.pumpWidget(
              SakuvaApp(
                sessionController: session,
                financialApi: api,
                consentController: consent,
              ),
            );
            stream.add(const SdkAuthEvent.initialSession(hasSession: true));
            await tester.pumpAndSettle();

            await _tapNavTab(tester, 'Profil');
            final saveButton = find.byKey(
              const Key('settings_save_profile_button'),
            );
            await tester.ensureVisible(saveButton);
            await tester.tap(saveButton);

            await page1Reached.future;
            await tester.pump();
            await tester.pump();
            expect(find.byType(SettingsPage), findsNothing);
            expect(find.byType(NavigationBar), findsNothing);

            page1Gate.complete(_okResponse(buildPageItems(1)));
            await tester.pumpAndSettle();

            expect(requestedPages, <int>[1, 2, 3, 4, 5]);
            expect(requestedPages.length, kMaxConsentPages);
            expect(requestedPageSizes, everyElement('100'));
            expect(consent.isSatisfied, isFalse);
            expect(
              consent.gate.failureReason,
              ConsentGateFailureReason.truncatedHistory,
            );
            expect(find.byType(OnboardingPage), findsOneWidget);
            expect(find.byType(SettingsPage), findsNothing);
            expect(find.byType(NavigationBar), findsNothing);
            expect(tester.takeException(), isNull);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
            consent.dispose();
            session.dispose();
            await stream.close();
          }
        }
      },
    );

    testWidgets(
      'Test 5: satisfied profile update unmounts SettingsPage during pending refresh and cleanly remounts persisted profile',
      (tester) async {
        var persistedDisplayName = 'Alya';
        var putProfileCalls = 0;
        var holdNextConsent = false;
        final consentReached = Completer<void>();
        final consentGate = Completer<http.Response>();

        final stream = StreamController<SdkAuthEvent>.broadcast();
        final session = SessionController(_TestAuthService(stream));
        final api = _buildApi(session, (request) async {
          final path = request.url.path;
          if (path == '/api/v1/profile' && request.method == 'GET') {
            return _okResponse(_profileJson(displayName: persistedDisplayName));
          }
          if (path == '/api/v1/profile' && request.method == 'PUT') {
            putProfileCalls += 1;
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            persistedDisplayName = body['display_name'] as String;
            holdNextConsent = true;
            return _okResponse(
              _profileJson(
                displayName: persistedDisplayName,
                educationLevel: body['education_level'] as String,
                ageGroup: body['age_group'] as String,
              ),
            );
          }
          if (path == '/api/v1/consents' && request.method == 'GET') {
            if (holdNextConsent) {
              holdNextConsent = false;
              consentReached.complete();
              return consentGate.future;
            }
            return _okResponse(<Object?>[
              _consentJson(
                id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                consentType: 'privacy_notice',
              ),
            ]);
          }
          if (path == '/api/v1/periods' ||
              path == '/api/v1/categories' ||
              path == '/api/v1/dashboard/categories' ||
              path == '/api/v1/dashboard/trends') {
            return _okResponse(const <Object?>[]);
          }
          if (path == '/api/v1/dashboard/summary') {
            return _okResponse(_dashboardSummaryJson(periodId: null));
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unhandled',
          );
        });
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

        await _tapNavTab(tester, 'Profil');
        await tester.enterText(
          find.byKey(const Key('settings_display_name_input')),
          'Alya Selesai',
        );
        final saveButton = find.byKey(
          const Key('settings_save_profile_button'),
        );
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);

        await consentReached.future;
        await tester.pump();
        await tester.pump();

        expect(
          find.text('Memverifikasi profil dan persetujuan...'),
          findsOneWidget,
        );
        expect(find.byType(SettingsPage), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);

        consentGate.complete(
          _okResponse(<Object?>[
            _consentJson(
              id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
              consentType: 'privacy_notice',
            ),
          ]),
        );
        await tester.pumpAndSettle();

        expect(putProfileCalls, 1);
        expect(consent.isSatisfied, isTrue);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(_selectedNavIndex(tester), 4);
        expect(find.byType(SettingsPage), findsOneWidget);
        final displayNameField = tester.widget<TextField>(
          find.byKey(const Key('settings_display_name_input')),
        );
        expect(displayNameField.controller?.text, 'Alya Selesai');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Test 6: preserves _StageOneRouteSlot fallbacks when financialApi is null or consentController is null',
      (tester) async {
        // Sub-case A: financialApi == null and consentController == null.
        {
          final stream = StreamController<SdkAuthEvent>.broadcast();
          final session = SessionController(_TestAuthService(stream));
          try {
            await tester.pumpWidget(SakuvaApp(sessionController: session));
            stream.add(const SdkAuthEvent.initialSession(hasSession: true));
            await tester.pumpAndSettle();

            await _tapNavTab(tester, 'Anggaran');
            expect(find.byType(BudgetsPage), findsNothing);
            expect(
              find.text('Pengelolaan anggaran periode dan kategori.'),
              findsOneWidget,
            );

            await _tapNavTab(tester, 'Insight');
            expect(find.byType(InsightsPage), findsNothing);
            expect(find.text('Ritme Saku'), findsOneWidget);
            expect(
              find.text('Wawasan pola pengeluaran berbasis aturan.'),
              findsOneWidget,
            );

            await _tapNavTab(tester, 'Profil');
            expect(find.byType(SettingsPage), findsNothing);
            expect(
              find.text('Profil, periode keuangan, dan kategori.'),
              findsOneWidget,
            );
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
            session.dispose();
            await stream.close();
          }
        }

        // Sub-case B: financialApi != null and consentController == null.
        {
          final stream = StreamController<SdkAuthEvent>.broadcast();
          final session = SessionController(_TestAuthService(stream));
          final api = _buildApi(session, (request) async {
            final path = request.url.path;
            if (path == '/api/v1/periods' ||
                path == '/api/v1/categories' ||
                path == '/api/v1/budgets' ||
                path == '/api/v1/dashboard/categories' ||
                path == '/api/v1/dashboard/trends' ||
                path == '/api/v1/intelligence/behavior/insights') {
              return _okResponse(const <Object?>[]);
            }
            if (path == '/api/v1/dashboard/summary') {
              return _okResponse(_dashboardSummaryJson(periodId: null));
            }
            if (path.startsWith('/api/v1/tracking/days/')) {
              return _errorResponse(
                statusCode: 404,
                errorCode: 'NOT_FOUND',
                message: 'No covering period',
              );
            }
            return _errorResponse(
              statusCode: 404,
              errorCode: 'NOT_FOUND',
              message: 'Unhandled',
            );
          });
          try {
            await tester.pumpWidget(
              SakuvaApp(sessionController: session, financialApi: api),
            );
            stream.add(const SdkAuthEvent.initialSession(hasSession: true));
            await tester.pumpAndSettle();

            await _tapNavTab(tester, 'Anggaran');
            expect(find.byType(BudgetsPage), findsOneWidget);

            await _tapNavTab(tester, 'Insight');
            expect(find.byType(InsightsPage), findsOneWidget);

            await _tapNavTab(tester, 'Profil');
            expect(find.byType(SettingsPage), findsNothing);
            expect(
              find.text('Profil, periode keuangan, dan kategori.'),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
            session.dispose();
            await stream.close();
          }
        }
      },
    );

    testWidgets(
      'Test 7: BudgetsPage and TrackingPage empty/uncovered CTAs navigate to /app/settings through production router',
      (tester) async {
        final stream = StreamController<SdkAuthEvent>.broadcast();
        final session = SessionController(_TestAuthService(stream));
        final api = _buildApi(session, (request) async {
          final path = request.url.path;
          if (path == '/api/v1/profile' && request.method == 'GET') {
            return _okResponse(_profileJson());
          }
          if (path == '/api/v1/consents' && request.method == 'GET') {
            return _okResponse(<Object?>[
              _consentJson(
                id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                consentType: 'privacy_notice',
              ),
            ]);
          }
          if (path == '/api/v1/periods' ||
              path == '/api/v1/categories' ||
              path == '/api/v1/budgets' ||
              path == '/api/v1/dashboard/categories' ||
              path == '/api/v1/dashboard/trends') {
            return _okResponse(const <Object?>[]);
          }
          if (path == '/api/v1/dashboard/summary') {
            return _okResponse(_dashboardSummaryJson(periodId: null));
          }
          if (path.startsWith('/api/v1/tracking/days/')) {
            return _errorResponse(
              statusCode: 404,
              errorCode: 'NOT_FOUND',
              message: 'No covering period',
            );
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unhandled',
          );
        });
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

        Future<void> pumpRouteTransition() async {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
        }

        Future<void> tapTabWithoutWaitingForIndefiniteAnimations(
          String label,
        ) async {
          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(label),
            ),
          );
          await pumpRouteTransition();
        }

        // BudgetsPage empty-period CTA -> /app/settings.
        await tapTabWithoutWaitingForIndefiniteAnimations('Anggaran');
        expect(find.byType(BudgetsPage), findsOneWidget);
        final emptyPeriodCard = find.byKey(
          const Key('budgets_empty_period'),
        );
        for (var attempt = 0;
            attempt < 20 && emptyPeriodCard.evaluate().isEmpty;
            attempt++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(emptyPeriodCard, findsOneWidget);
        final budgetsToSettings = find.byKey(
          const Key('budgets_go_settings_button'),
        );
        expect(budgetsToSettings, findsOneWidget);
        await tester.ensureVisible(budgetsToSettings);
        await tester.tap(budgetsToSettings);
        await pumpRouteTransition();

        expect(find.byType(SettingsPage), findsOneWidget);
        expect(_selectedNavIndex(tester), 4);

        // TrackingPage remains reachable from Beranda CTA and routes to /app/settings.
        await tapTabWithoutWaitingForIndefiniteAnimations('Beranda');
        final trackingCta = find.byKey(
          const Key('dashboard_tracking_status_cta'),
        );
        expect(trackingCta, findsOneWidget);
        await tester.ensureVisible(trackingCta);
        await tester.tap(trackingCta);
        await pumpRouteTransition();
        expect(find.byType(TrackingPage), findsOneWidget);
        final trackingToSettings = find.byKey(
          const Key('tracking_go_settings_button'),
        );
        expect(trackingToSettings, findsOneWidget);
        await tester.ensureVisible(trackingToSettings);
        await tester.tap(trackingToSettings);
        await pumpRouteTransition();

        expect(find.byType(SettingsPage), findsOneWidget);
        expect(_selectedNavIndex(tester), 4);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
