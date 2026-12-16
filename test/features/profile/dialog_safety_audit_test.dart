import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/budgets/budgets_page.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/profile/consent_gate.dart';
import 'package:sakuva/features/profile/settings_page.dart';

const String _kPeriodA = '22222222-2222-4222-8222-222222222221';
const String _kCatFood = '33333333-3333-4333-8333-333333333301';
const String _kBudgetId = '66666666-6666-4666-8666-666666666601';

http.Response _json(Object body, {int statusCode = 200}) => http.Response(
  jsonEncode(body),
  statusCode,
  headers: const <String, String>{'content-type': 'application/json'},
);

void main() {
  group('SettingsPage _PeriodDialog & Delete Confirmation safety', () {
    testWidgets(
      'prevents duplicate dialog opening, double-pop on Save/Delete, handles errors, and stays safe when unmounted during in-flight mutation',
      (WidgetTester tester) async {
        var periodPostCount = 0;
        var periodDeleteCount = 0;
        var failNextPeriodPost = false;
        Completer<http.Response>? deferredDelete;

        final periods = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': _kPeriodA,
            'name': 'November 2026',
            'start_date': '2026-11-01',
            'end_date': '2026-11-30',
            'opening_balance': 500000,
            'status': 'ACTIVE',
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
              if (request.method == 'GET' &&
                  request.url.path == '/api/v1/periods') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': periods,
                });
              }
              if (request.method == 'POST' &&
                  request.url.path == '/api/v1/periods') {
                periodPostCount += 1;
                if (failNextPeriodPost) {
                  return _json(<String, dynamic>{
                    'success': false,
                    'error_code': 'CONFLICT',
                    'message': 'Overlapping period',
                  }, statusCode: 409);
                }
                final body = jsonDecode(request.body) as Map<String, dynamic>;
                final created = <String, dynamic>{
                  'id': '22222222-2222-4222-8222-22222222229$periodPostCount',
                  'name': body['name'],
                  'start_date': body['start_date'],
                  'end_date': body['end_date'],
                  'opening_balance': body['opening_balance'],
                  'status': 'ACTIVE',
                };
                periods.add(created);
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'Created',
                  'data': created,
                }, statusCode: 201);
              }
              if (request.method == 'DELETE' &&
                  request.url.path == '/api/v1/periods/$_kPeriodA') {
                periodDeleteCount += 1;
                final pending = deferredDelete;
                if (pending != null) {
                  return pending.future;
                }
                periods.removeWhere((p) => p['id'] == _kPeriodA);
                return http.Response('', 204);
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
        addTearDown(consent.dispose);
        await consent.refresh();

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: SettingsPage(api: api, consentController: consent),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Rapid double-tap on Tambah Periode opens strictly 1 dialog.
        final addPeriodBtn = find.byKey(
          const Key('settings_add_period_button'),
        );
        await tester.ensureVisible(addPeriodBtn);
        await tester.tap(addPeriodBtn);
        await tester.tap(addPeriodBtn, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);

        // 2. Rapid double-tap on Simpan closes dialog once and triggers strictly 1 POST.
        await tester.enterText(
          find.byKey(const Key('period_dialog_name')),
          'Desember 2026',
        );
        await tester.enterText(
          find.byKey(const Key('period_dialog_start_date')),
          '2026-12-01',
        );
        await tester.enterText(
          find.byKey(const Key('period_dialog_end_date')),
          '2026-12-31',
        );
        await tester.enterText(
          find.byKey(const Key('period_dialog_opening_balance')),
          '250000',
        );
        final saveBtn = find.byKey(const Key('period_dialog_save'));
        await tester.tap(saveBtn);
        await tester.tap(saveBtn, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(periodPostCount, 1);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(SettingsPage), findsOneWidget);

        // 3. Server error on period creation displays error banner safely.
        failNextPeriodPost = true;
        await tester.ensureVisible(addPeriodBtn);
        await tester.tap(addPeriodBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('period_dialog_name')),
          'Konflik',
        );
        await tester.enterText(
          find.byKey(const Key('period_dialog_start_date')),
          '2026-12-05',
        );
        await tester.enterText(
          find.byKey(const Key('period_dialog_end_date')),
          '2026-12-20',
        );
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('settings_mutation_error_banner')),
          findsOneWidget,
        );

        // 4. Rapid double-tap on Delete confirm fires strictly 1 DELETE and survives page unmount while in-flight.
        deferredDelete = Completer<http.Response>();
        final deleteBtn = find.byKey(
          const Key('settings_delete_period_$_kPeriodA'),
        );
        await tester.ensureVisible(deleteBtn);
        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();
        final confirmDeleteBtn = find.byKey(
          const Key('period_delete_confirm_button'),
        );
        await tester.tap(confirmDeleteBtn);
        await tester.tap(confirmDeleteBtn, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(periodDeleteCount, 1);
        expect(find.byType(AlertDialog), findsNothing);

        // Unmount SettingsPage before DELETE resolves -> zero post-disposal errors!
        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        deferredDelete.complete(http.Response('', 204));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('BudgetsPage _BudgetDialog & Delete Confirmation safety', () {
    testWidgets(
      'prevents duplicate dialog opening, double-pop on Save/Delete, handles errors, and stays safe when unmounted during in-flight mutation',
      (WidgetTester tester) async {
        var budgetPostCount = 0;
        var budgetDeleteCount = 0;
        var failNextBudgetPost = false;
        Completer<http.Response>? deferredDelete;

        final budgets = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': _kBudgetId,
            'period_id': _kPeriodA,
            'category_id': _kCatFood,
            'configured': true,
            'budget_amount': 300000,
            'actual_expense': 100000,
            'utilization': 0.33,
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
                      'id': _kPeriodA,
                      'name': 'Desember 2026',
                      'start_date': '2026-12-01',
                      'end_date': '2026-12-31',
                      'opening_balance': 500000,
                      'status': 'ACTIVE',
                    },
                  ],
                });
              }
              if (request.url.path == '/api/v1/categories') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'id': _kCatFood,
                      'name': 'Makan & Minum',
                      'transaction_type': 'EXPENSE',
                      'is_active': true,
                    },
                  ],
                });
              }
              if (request.url.path == '/api/v1/dashboard/summary') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <String, dynamic>{
                    'period_id': _kPeriodA,
                    'opening_balance': 500000,
                    'total_income': 0,
                    'total_expense': 100000,
                    'available_balance': 400000,
                    'tracking_status': 'COMPLETE',
                    'budget_status': budgets
                        .map(
                          (b) => <String, dynamic>{
                            'id': b['id'],
                            'period_id': b['period_id'],
                            'category_id': b['category_id'],
                            'budget_amount': b['budget_amount'],
                            'actual_expense': 100000,
                            'utilization': 0.33,
                            'configured': true,
                          },
                        )
                        .toList(),
                  },
                });
              }
              if (request.method == 'GET' &&
                  request.url.path == '/api/v1/budgets') {
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': budgets,
                });
              }
              if (request.method == 'POST' &&
                  request.url.path == '/api/v1/budgets') {
                budgetPostCount += 1;
                if (failNextBudgetPost) {
                  return _json(<String, dynamic>{
                    'success': false,
                    'error_code': 'INTERNAL_SERVER_ERROR',
                    'message': 'Budget save failed',
                  }, statusCode: 500);
                }
                final body = jsonDecode(request.body) as Map<String, dynamic>;
                final amount = (body['amount'] as num).toInt();
                final created = <String, dynamic>{
                  'id': '66666666-6666-4666-8666-66666666669$budgetPostCount',
                  'period_id': body['period_id'],
                  'category_id': body['category_id'],
                  'configured': true,
                  'budget_amount': amount,
                  'actual_expense': 0,
                  'utilization': 0.0,
                };
                budgets.add(created);
                return _json(<String, dynamic>{
                  'success': true,
                  'message': 'Created',
                  'data': created,
                }, statusCode: 201);
              }
              if (request.method == 'DELETE' &&
                  request.url.path == '/api/v1/budgets/$_kBudgetId') {
                budgetDeleteCount += 1;
                final pending = deferredDelete;
                if (pending != null) {
                  return pending.future;
                }
                budgets.removeWhere((b) => b['id'] == _kBudgetId);
                return http.Response('', 204);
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
            home: Scaffold(body: BudgetsPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Rapid double-tap on Tambah Anggaran opens strictly 1 dialog.
        final addBudgetBtn = find.byKey(const Key('budgets_add_button'));
        await tester.ensureVisible(addBudgetBtn);
        await tester.tap(addBudgetBtn);
        await tester.tap(addBudgetBtn, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);

        // 2. Rapid double-tap on Simpan closes dialog once and triggers strictly 1 POST.
        await tester.enterText(
          find.byKey(const Key('budget_dialog_amount')),
          '600000',
        );
        final saveBtn = find.byKey(const Key('budget_dialog_save'));
        await tester.tap(saveBtn);
        await tester.tap(saveBtn, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(budgetPostCount, 1);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(BudgetsPage), findsOneWidget);

        // 3. Server error on budget creation handled cleanly.
        failNextBudgetPost = true;
        await tester.ensureVisible(addBudgetBtn);
        await tester.tap(addBudgetBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('budget_dialog_amount')),
          '450000',
        );
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(budgetPostCount, 2);

        // 4. Rapid double-tap on Delete confirm fires strictly 1 DELETE and survives unmount.
        deferredDelete = Completer<http.Response>();
        final deleteIcon = find.byTooltip('Hapus anggaran').first;
        await tester.ensureVisible(deleteIcon);
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();
        final confirmDeleteBtn = find.byKey(
          const Key('budget_confirm_delete_button'),
        );
        await tester.tap(confirmDeleteBtn);
        await tester.tap(confirmDeleteBtn, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(budgetDeleteCount, 1);
        expect(find.byType(AlertDialog), findsNothing);

        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        deferredDelete.complete(http.Response('', 204));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
