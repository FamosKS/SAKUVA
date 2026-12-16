import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/app.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/auth/auth_service.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/session_controller.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/profile/consent_gate.dart';
import 'package:sakuva/features/profile/settings_page.dart';
import 'package:sakuva/features/transactions/quick_add_page.dart';

const String _kPeriodId = '22222222-2222-4222-8222-222222222222';
const String _kExpFoodId = '33333333-3333-4333-8333-333333333301';
const String _kIncAllowanceId = '33333333-3333-4333-8333-333333333311';

class _FakeAuthService implements AuthService {
  _FakeAuthService(this._ctrl);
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

http.Response _json(Object body, {int statusCode = 200}) => http.Response(
  jsonEncode(body),
  statusCode,
  headers: const <String, String>{'content-type': 'application/json'},
);

Future<void> _pumpKeyboardCollapseFrames(WidgetTester tester) async {
  for (int i = 0; i < 12; i++) {
    tester.view.viewInsets = FakeViewPadding(
      bottom: (320 - i * 30).clamp(0, 320).toDouble(),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
  tester.view.resetViewInsets();
  await tester.pumpAndSettle();
}

void main() {
  group('QuickAddPage category creation lifecycle & regression tests', () {
    testWidgets(
      'creates & persists expense and income categories without disposed-controller or _dependents.isEmpty crash during pop + keyboard collapse',
      (WidgetTester tester) async {
        final createdPayloads = <Map<String, dynamic>>[];
        final categories = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': _kExpFoodId,
            'name': 'Makan & Minum',
            'transaction_type': 'EXPENSE',
            'is_active': true,
          },
          <String, dynamic>{
            'id': _kIncAllowanceId,
            'name': 'Uang Saku',
            'transaction_type': 'INCOME',
            'is_active': true,
          },
        ];

        final api = SakuvaFinancialApi(
          SakuvaApiClient(
            config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
            tokenProvider: () => 'test-token',
            httpClient: MockClient((request) async {
              if (request.url.path == '/api/v1/periods') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'id': _kPeriodId,
                      'name': 'Desember 2026',
                      'start_date': '2026-12-01',
                      'end_date': '2026-12-31',
                      'opening_balance': 500000,
                      'status': 'ACTIVE',
                    },
                  ],
                });
              }
              if (request.method == 'GET' &&
                  request.url.path == '/api/v1/categories') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': categories,
                });
              }
              if (request.method == 'POST' &&
                  request.url.path == '/api/v1/categories') {
                final body = jsonDecode(request.body) as Map<String, dynamic>;
                createdPayloads.add(body);
                final created = <String, dynamic>{
                  'id':
                      '33333333-3333-4333-8333-33333333339${createdPayloads.length}',
                  'name': body['name'],
                  'transaction_type': body['transaction_type'],
                  'is_active': true,
                };
                categories.add(created);
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'Created',
                  'data': created,
                }, statusCode: 201);
              }
              return _json(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': const <Object>[],
              });
            }),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: QuickAddPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Create EXPENSE category while simulating open keyboard collapsing on Save.
        await tester.tap(find.byKey(const Key('quick_add_cat_add_btn')));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('quick_add_new_category_name')),
          'Buku Kuliah',
        );
        await tester.tap(find.byKey(const Key('quick_add_new_category_save')));
        await _pumpKeyboardCollapseFrames(tester);

        expect(tester.takeException(), isNull);
        expect(createdPayloads, hasLength(1));
        expect(createdPayloads.first, <String, dynamic>{
          'name': 'Buku Kuliah',
          'transaction_type': 'EXPENSE',
        });
        expect(find.text('Dipilih: Buku Kuliah'), findsOneWidget);

        // 2. Switch to Pemasukan and create INCOME category.
        await tester.tap(find.text('Pemasukan'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('quick_add_cat_add_btn')));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('quick_add_new_category_name')),
          'Bonus Proyek',
        );
        await tester.tap(find.byKey(const Key('quick_add_new_category_save')));
        await _pumpKeyboardCollapseFrames(tester);

        expect(tester.takeException(), isNull);
        expect(createdPayloads, hasLength(2));
        expect(createdPayloads.last, <String, dynamic>{
          'name': 'Bonus Proyek',
          'transaction_type': 'INCOME',
        });
        expect(find.text('Dipilih: Bonus Proyek'), findsOneWidget);
      },
    );

    testWidgets(
      'handles validation errors, cancel dismissal, database/API errors, and rapid duplicate Save taps safely',
      (WidgetTester tester) async {
        var postCalls = 0;
        var failDatabase = false;
        Completer<http.Response>? slowCreate;

        final api = SakuvaFinancialApi(
          SakuvaApiClient(
            config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
            tokenProvider: () => 'test-token',
            httpClient: MockClient((request) async {
              if (request.url.path == '/api/v1/periods') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'id': _kPeriodId,
                      'name': 'Desember 2026',
                      'start_date': '2026-12-01',
                      'end_date': '2026-12-31',
                      'opening_balance': 500000,
                      'status': 'ACTIVE',
                    },
                  ],
                });
              }
              if (request.method == 'GET' &&
                  request.url.path == '/api/v1/categories') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'id': _kExpFoodId,
                      'name': 'Makan & Minum',
                      'transaction_type': 'EXPENSE',
                      'is_active': true,
                    },
                  ],
                });
              }
              if (request.method == 'POST' &&
                  request.url.path == '/api/v1/categories') {
                postCalls += 1;
                if (failDatabase) {
                  return _json(<String, dynamic>{
                    'success': false,
                    'error_code': 'INTERNAL_SERVER_ERROR',
                    'message': 'Database write failed',
                  }, statusCode: 500);
                }
                final pending = slowCreate;
                if (pending != null) {
                  return pending.future;
                }
                final body = jsonDecode(request.body) as Map<String, dynamic>;
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'Created',
                  'data': <String, dynamic>{
                    'id': '33333333-3333-4333-8333-333333333388',
                    'name': body['name'],
                    'transaction_type': body['transaction_type'],
                    'is_active': true,
                  },
                }, statusCode: 201);
              }
              return _json(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': const <Object>[],
              });
            }),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: QuickAddPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Validation failures (blank & >100 chars) -> 0 HTTP calls.
        await tester.tap(find.byKey(const Key('quick_add_cat_add_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('quick_add_new_category_save')));
        await tester.pumpAndSettle();
        expect(find.text('Nama kategori wajib diisi.'), findsOneWidget);
        expect(postCalls, 0);

        await tester.enterText(
          find.byKey(const Key('quick_add_new_category_name')),
          'k' * 101,
        );
        await tester.tap(find.byKey(const Key('quick_add_new_category_save')));
        await tester.pumpAndSettle();
        expect(
          find.text('Nama kategori maksimal 100 karakter.'),
          findsOneWidget,
        );
        expect(postCalls, 0);

        // 2. Cancel dialog safely with keyboard collapse -> 0 HTTP calls, 0 exceptions.
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pump();
        await tester.tap(
          find.byKey(const Key('quick_add_new_category_cancel')),
        );
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(postCalls, 0);

        // 3. Database 500 error handled gracefully without crash.
        failDatabase = true;
        await tester.tap(find.byKey(const Key('quick_add_cat_add_btn')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('quick_add_new_category_name')),
          'Kategori Gagal DB',
        );
        await tester.tap(find.byKey(const Key('quick_add_new_category_save')));
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(postCalls, 1);

        // 4. Rapid double-tap on Simpan during pop animation submits strictly once.
        failDatabase = false;
        slowCreate = Completer<http.Response>();
        await tester.tap(find.byKey(const Key('quick_add_cat_add_btn')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('quick_add_new_category_name')),
          'Kategori Unik',
        );
        final saveBtn = find.byKey(const Key('quick_add_new_category_save'));
        await tester.tap(saveBtn);
        // Immediate second tap before dialog route finishes popping.
        await tester.tap(saveBtn, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 16));
        expect(postCalls, 2);

        slowCreate.complete(
          _json(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': <String, dynamic>{
              'id': '33333333-3333-4333-8333-333333333377',
              'name': 'Kategori Unik',
              'transaction_type': 'EXPENSE',
              'is_active': true,
            },
          }, statusCode: 201),
        );
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(postCalls, 2);
        expect(find.text('Dipilih: Kategori Unik'), findsOneWidget);
      },
    );
  });

  group('SettingsPage category management lifecycle & regression tests', () {
    testWidgets(
      'creates & persists income and expense categories inside SakuvaApp, validates blank input, prevents duplicate Save taps, and handles DB error cleanly',
      (WidgetTester tester) async {
        final stream = StreamController<SdkAuthEvent>.broadcast();
        final session = SessionController(_FakeAuthService(stream));
        final createdPayloads = <Map<String, dynamic>>[];
        var failDatabase = false;
        final categories = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': _kExpFoodId,
            'name': 'Makan & Minum',
            'transaction_type': 'EXPENSE',
            'is_active': true,
          },
        ];

        final api = SakuvaFinancialApi(
          SakuvaApiClient(
            config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
            tokenProvider: () => 'test-token',
            httpClient: MockClient((request) async {
              if (request.url.path == '/api/v1/profile') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <String, dynamic>{
                    'id': '11111111-1111-4111-8111-111111111111',
                    'display_name': 'Alya',
                    'education_level': 'Mahasiswa',
                    'age_group': '19-20',
                    'created_at': '2026-11-01T00:00:00Z',
                  },
                });
              }
              if (request.url.path == '/api/v1/consents') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                      'consent_type': 'privacy_notice',
                      'status': 'accepted',
                      'policy_version': '1.0',
                      'recorded_at': '2026-11-01T00:00:00Z',
                    },
                  ],
                });
              }
              if (request.url.path == '/api/v1/periods') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'id': _kPeriodId,
                      'name': 'Desember 2026',
                      'start_date': '2026-12-01',
                      'end_date': '2026-12-31',
                      'opening_balance': 500000,
                      'status': 'ACTIVE',
                    },
                  ],
                });
              }
              if (request.url.path == '/api/v1/dashboard/summary') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <String, dynamic>{
                    'period_id': _kPeriodId,
                    'opening_balance': 500000,
                    'total_income': 0,
                    'total_expense': 0,
                    'available_balance': 500000,
                    'budget_status': const <Object>[],
                    'tracking_status': 'COMPLETE',
                  },
                });
              }
              if (request.method == 'GET' &&
                  request.url.path == '/api/v1/categories') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': categories,
                });
              }
              if (request.method == 'POST' &&
                  request.url.path == '/api/v1/categories') {
                if (failDatabase) {
                  return _json(<String, dynamic>{
                    'success': false,
                    'error_code': 'INTERNAL_SERVER_ERROR',
                    'message': 'Database error',
                  }, statusCode: 500);
                }
                final body = jsonDecode(request.body) as Map<String, dynamic>;
                createdPayloads.add(body);
                final created = <String, dynamic>{
                  'id':
                      '33333333-3333-4333-8333-33333333339${createdPayloads.length}',
                  'name': body['name'],
                  'transaction_type': body['transaction_type'],
                  'is_active': true,
                };
                categories.add(created);
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'Created',
                  'data': created,
                }, statusCode: 201);
              }
              return _json(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': const <Object>[],
              });
            }),
          ),
        );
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

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Profil'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SettingsPage), findsOneWidget);

        // 1. Open dialog, test blank validation (0 POST calls), then create INCOME category with rapid double-tap.
        final addBtn = find.byKey(const Key('settings_add_category_button'));
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pumpAndSettle();

        final saveBtn = find.byKey(const Key('category_dialog_save'));
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();
        expect(find.text('Nama kategori wajib diisi.'), findsOneWidget);
        expect(createdPayloads, isEmpty);

        await tester.enterText(
          find.byKey(const Key('category_dialog_name')),
          'Beasiswa Riset',
        );
        await tester.tap(find.byKey(const Key('category_dialog_type')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pemasukan (INCOME)').last);
        await tester.pumpAndSettle();

        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.tap(saveBtn);
        await tester.tap(saveBtn, warnIfMissed: false);
        await _pumpKeyboardCollapseFrames(tester);

        expect(tester.takeException(), isNull);
        expect(createdPayloads, hasLength(1));
        expect(createdPayloads.first, <String, dynamic>{
          'name': 'Beasiswa Riset',
          'transaction_type': 'INCOME',
        });
        expect(find.text('Beasiswa Riset'), findsOneWidget);

        // 2. Create EXPENSE category and verify persistence.
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('category_dialog_name')),
          'Fotokopi',
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.tap(saveBtn);
        await _pumpKeyboardCollapseFrames(tester);

        expect(tester.takeException(), isNull);
        expect(createdPayloads, hasLength(2));
        expect(createdPayloads.last, <String, dynamic>{
          'name': 'Fotokopi',
          'transaction_type': 'EXPENSE',
        });
        expect(find.text('Fotokopi'), findsOneWidget);

        // 3. Database 500 error displays error banner cleanly without crashing.
        failDatabase = true;
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('category_dialog_name')),
          'Gagal Simpan',
        );
        await tester.tap(saveBtn);
        await _pumpKeyboardCollapseFrames(tester);

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('settings_mutation_error_banner')),
          findsOneWidget,
        );
      },
    );
  });
}
