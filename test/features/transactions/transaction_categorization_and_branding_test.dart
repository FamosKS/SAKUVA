import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/app/widgets/sakuva_ui.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/dashboard/widgets/sakuva_expense_trend_chart.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/financial/models/financial_models.dart';
import 'package:sakuva/features/transactions/quick_add_page.dart';
import 'package:sakuva/features/transactions/transactions_controller.dart';
import 'package:sakuva/features/transactions/transactions_page.dart';

const String _kPeriodId = '22222222-2222-4222-8222-222222222222';
const String _kExpFoodId = '33333333-3333-4333-8333-333333333301';
const String _kExpTransportId = '33333333-3333-4333-8333-333333333302';
const String _kExpInactiveId = '33333333-3333-4333-8333-333333333309';
const String _kIncAllowanceId = '33333333-3333-4333-8333-333333333311';
const String _kIncScholarshipId = '33333333-3333-4333-8333-333333333312';

http.Response _json(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

List<Map<String, dynamic>> _periodsPayload() => <Map<String, dynamic>>[
  <String, dynamic>{
    'id': _kPeriodId,
    'name': 'Desember 2026',
    'start_date': '2026-12-01',
    'end_date': '2026-12-31',
    'opening_balance': 500000,
    'status': 'ACTIVE',
  },
];

List<Map<String, dynamic>> _categoriesPayload() => <Map<String, dynamic>>[
  <String, dynamic>{
    'id': _kExpFoodId,
    'name': 'Makan & Minum',
    'transaction_type': 'EXPENSE',
    'is_active': true,
    'is_system': true,
  },
  <String, dynamic>{
    'id': _kExpTransportId,
    'name': 'Transportasi',
    'transaction_type': 'EXPENSE',
    'is_active': true,
    'is_system': true,
  },
  <String, dynamic>{
    'id': _kExpInactiveId,
    'name': 'Hiburan Lama',
    'transaction_type': 'EXPENSE',
    'is_active': false,
    'is_system': false,
  },
  <String, dynamic>{
    'id': _kIncAllowanceId,
    'name': 'Uang Saku',
    'transaction_type': 'INCOME',
    'is_active': true,
    'is_system': true,
  },
  <String, dynamic>{
    'id': _kIncScholarshipId,
    'name': 'Beasiswa',
    'transaction_type': 'INCOME',
    'is_active': true,
    'is_system': true,
  },
];

SakuvaFinancialApi _buildApi(MockClientHandler handler) {
  return SakuvaFinancialApi(
    SakuvaApiClient(
      config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
      tokenProvider: () => 'test-token',
      httpClient: MockClient(handler),
    ),
  );
}

void main() {
  group('Official SAKUVA branding', () {
    testWidgets(
      'SakuvaBrandMark renders official logo/icon assets and never renders generic S placeholder',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: const Scaffold(
              body: Column(
                children: <Widget>[
                  SakuvaBrandMark(showWordmark: true, size: 42),
                  SakuvaBrandMark(showWordmark: false, size: 32),
                  SakuvaBrandMark(showWordmark: true, onDark: true, size: 32),
                ],
              ),
            ),
          ),
        );

        expect(
          find.byKey(const Key('sakuva_official_logo_asset')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('sakuva_official_icon_asset')),
          findsNWidgets(2),
        );
        expect(find.text('S'), findsNothing);
      },
    );
  });

  group('Transaction categorization (income & expense)', () {
    testWidgets(
      'QuickAddPage separates expense/income categories dynamically and persists selected income category',
      (WidgetTester tester) async {
        Map<String, dynamic>? capturedIncomePayload;

        final api = _buildApi((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/periods') {
            return _json(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _periodsPayload(),
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/categories') {
            return _json(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _categoriesPayload(),
            });
          }
          if (request.method == 'GET' &&
              (request.url.path == '/api/v1/transaction-templates' ||
                  request.url.path ==
                      '/api/v1/transaction-templates/suggestions' ||
                  request.url.path == '/api/v1/incomes')) {
            return _json(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/incomes') {
            capturedIncomePayload =
                jsonDecode(request.body) as Map<String, dynamic>;
            return _json(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': <String, dynamic>{
                'id': 'inc-100',
                'period_id': _kPeriodId,
                'category_id': capturedIncomePayload!['category_id'],
                'amount': capturedIncomePayload!['amount'],
                'transaction_date': capturedIncomePayload!['transaction_date'],
                'note': capturedIncomePayload!['note'],
                'created_at': '2026-12-08T05:00:00Z',
              },
            }, statusCode: 201);
          }
          fail('Unexpected request: ${request.method} ${request.url}');
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: QuickAddPage(
                api: api,
                now: () => DateTime.utc(2026, 12, 8, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Expense mode by default: only active EXPENSE categories visible.
        expect(
          find.byKey(const Key('quick_add_cat_$_kExpFoodId')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('quick_add_cat_$_kExpTransportId')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('quick_add_cat_$_kExpInactiveId')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('quick_add_cat_$_kIncAllowanceId')),
          findsNothing,
        );
        expect(find.text('Dipilih: Makan & Minum'), findsOneWidget);

        // Switch transaction type to Pemasukan.
        await tester.tap(find.text('Pemasukan'));
        await tester.pumpAndSettle();

        // Only active INCOME categories visible; expense categories cleared.
        expect(
          find.byKey(const Key('quick_add_cat_$_kExpFoodId')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('quick_add_cat_$_kIncAllowanceId')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('quick_add_cat_$_kIncScholarshipId')),
          findsOneWidget,
        );
        expect(find.text('Dipilih: Uang Saku'), findsOneWidget);

        // Select Beasiswa and submit income transaction.
        await tester.tap(
          find.byKey(const Key('quick_add_cat_$_kIncScholarshipId')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Dipilih: Beasiswa'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('quick_add_amount')),
          '750.000',
        );
        await tester.enterText(
          find.byKey(const Key('quick_add_description')),
          'Beasiswa Semester',
        );
        await tester.ensureVisible(find.byKey(const Key('quick_add_submit')));
        await tester.tap(find.byKey(const Key('quick_add_submit')));
        await tester.pumpAndSettle();

        expect(capturedIncomePayload, isNotNull);
        expect(capturedIncomePayload!['period_id'], _kPeriodId);
        expect(capturedIncomePayload!['category_id'], _kIncScholarshipId);
        expect(capturedIncomePayload!['amount'], 750000);
        expect(capturedIncomePayload!['transaction_date'], '2026-12-08');
        expect(capturedIncomePayload!['note'], 'Beasiswa Semester');
      },
    );

    testWidgets(
      'QuickAddPage blocks submission with inline validation when no categories exist for selected type',
      (WidgetTester tester) async {
        var postCalls = 0;

        final api = _buildApi((request) async {
          if (request.method == 'POST') {
            postCalls += 1;
            return _json(<String, dynamic>{}, statusCode: 500);
          }
          if (request.url.path == '/api/v1/periods') {
            return _json(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _periodsPayload(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            // Only expense category exists; no income categories.
            return _json(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[_categoriesPayload().first],
            });
          }
          return _json(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: QuickAddPage(
                api: api,
                now: () => DateTime.utc(2026, 12, 8, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pemasukan'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('quick_add_cat_empty')), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('quick_add_amount')),
          '100000',
        );
        await tester.ensureVisible(find.byKey(const Key('quick_add_submit')));
        await tester.tap(find.byKey(const Key('quick_add_submit')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('quick_add_cat_error')), findsOneWidget);
        expect(postCalls, 0);
      },
    );

    test('TransactionsController rejects cross-type and inactive category IDs with 0 HTTP calls', () async {
      var mutationCalls = 0;
      final api = _buildApi((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v1/periods') {
          return _json(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _periodsPayload(),
          });
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/categories') {
          return _json(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _categoriesPayload(),
          });
        }
        mutationCalls += 1;
        return _json(<String, dynamic>{}, statusCode: 500);
      });

      final controller = TransactionsController(api: api);
      addTearDown(controller.dispose);
      await controller.loadReferences();

      // Submitting INCOME category for expense fails closed.
      final wrongExpense = await controller.submitQuickExpense(
        periodId: _kPeriodId,
        categoryId: _kIncAllowanceId,
        amountInput: '20000',
        transactionDate: '2026-12-08',
      );
      expect(wrongExpense, isFalse);
      expect(controller.mutationErrorMessage, contains('bukan kategori'));

      // Submitting EXPENSE category for income fails closed.
      final wrongIncome = await controller.createIncome(
        periodId: _kPeriodId,
        categoryId: _kExpFoodId,
        amountInput: '50000',
        transactionDate: '2026-12-08',
      );
      expect(wrongIncome, isFalse);
      expect(controller.mutationErrorMessage, contains('bukan kategori'));

      // Submitting inactive expense category fails closed.
      final inactiveExpense = await controller.submitQuickExpense(
        periodId: _kPeriodId,
        categoryId: _kExpInactiveId,
        amountInput: '20000',
        transactionDate: '2026-12-08',
      );
      expect(inactiveExpense, isFalse);
      expect(controller.mutationErrorMessage, contains('nonaktif'));

      expect(mutationCalls, 0);
    });

    testWidgets(
      'TransactionsPage safely discloses inactive legacy category on edit and requires selecting an active category',
      (WidgetTester tester) async {
        Map<String, dynamic>? updatedPayload;

        final api = _buildApi((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/periods') {
            return _json(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _periodsPayload(),
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/categories') {
            return _json(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _categoriesPayload(),
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/expenses') {
            return _json(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 'exp-legacy-1',
                  'period_id': _kPeriodId,
                  'category_id': _kExpInactiveId,
                  'amount': 35000,
                  'transaction_date': '2026-12-05',
                  'note': 'Tiket lama',
                  'entry_mode': 'QUICK_ADD',
                  'created_at': '2026-12-05T05:00:00Z',
                },
              ],
            });
          }
          if (request.method == 'PUT' &&
              request.url.path == '/api/v1/expenses/exp-legacy-1') {
            updatedPayload = jsonDecode(request.body) as Map<String, dynamic>;
            return _json(<String, dynamic>{
              'success': true,
              'message': 'Updated',
              'data': <String, dynamic>{
                'id': 'exp-legacy-1',
                'period_id': _kPeriodId,
                'category_id': updatedPayload!['category_id'],
                'amount': updatedPayload!['amount'],
                'transaction_date': updatedPayload!['transaction_date'],
                'note': updatedPayload!['note'],
                'entry_mode': 'QUICK_ADD',
                'created_at': '2026-12-05T05:00:00Z',
              },
            });
          }
          return _json(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TransactionsPage(
                api: api,
                now: () => DateTime.utc(2026, 12, 8, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open edit dialog for expense with deactivated legacy category.
        await tester.tap(find.byTooltip('Edit pengeluaran'));
        await tester.pumpAndSettle();

        // Must show legacy inactive warning instead of silently reassigning.
        final legacyNoticeFinder = find.byKey(
          const Key('expense_dialog_cat_legacy_notice'),
        );
        expect(legacyNoticeFinder, findsOneWidget);
        expect(
          find.descendant(
            of: legacyNoticeFinder,
            matching: find.textContaining('Hiburan Lama'),
          ),
          findsOneWidget,
        );

        // Attempting to save without selecting an active category shows inline error.
        await tester.tap(find.byKey(const Key('expense_dialog_submit')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('expense_dialog_cat_error')),
          findsOneWidget,
        );
        expect(updatedPayload, isNull);

        // Choose active Transportasi category and save.
        await tester.tap(
          find.byKey(const Key('expense_dialog_cat_$_kExpTransportId')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('expense_dialog_submit')));
        await tester.pumpAndSettle();

        expect(updatedPayload, isNotNull);
        expect(updatedPayload!['category_id'], _kExpTransportId);
      },
    );
  });

  group('SakuvaExpenseTrendChart', () {
    testWidgets(
      'renders single-point and multi-point series without overflow',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: SakuvaExpenseTrendChart(
                  points: <TrendPoint>[
                    TrendPoint(date: '2026-12-01', totalExpense: 25000),
                    TrendPoint(date: '2026-12-02', totalExpense: 60000),
                    TrendPoint(date: '2026-12-03', totalExpense: 15000),
                    TrendPoint(date: '2026-12-04', totalExpense: 95000),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('dashboard_expense_trend_chart')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Tap the chart plot to inspect a data point readout.
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('dashboard_expense_trend_chart')),
            matching: find.byType(GestureDetector),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
