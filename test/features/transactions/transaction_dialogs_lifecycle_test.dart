import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/transactions/transactions_page.dart';

const String _kPeriodId = '22222222-2222-4222-8222-222222222222';
const String _kExpFoodId = '33333333-3333-4333-8333-333333333301';
const String _kExpTransportId = '33333333-3333-4333-8333-333333333302';
const String _kIncAllowanceId = '33333333-3333-4333-8333-333333333311';
const String _kIncScholarshipId = '33333333-3333-4333-8333-333333333312';
const String _kTemplateId = '44444444-4444-4444-8444-444444444401';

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

class _RecordedMutation {
  const _RecordedMutation(this.method, this.path, this.body);
  final String method;
  final String path;
  final Map<String, dynamic> body;
}

class _Harness {
  _Harness({
    this.omitIncomeCategoriesInitially = false,
    this.omitExpenseCategoriesInitially = false,
    this.deferredCategoriesRetry,
  }) {
    api = SakuvaFinancialApi(
      SakuvaApiClient(
        config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
        tokenProvider: () => 'test-token',
        httpClient: MockClient(_handle),
      ),
    );
  }

  late final SakuvaFinancialApi api;
  final bool omitIncomeCategoriesInitially;
  final bool omitExpenseCategoriesInitially;
  final Completer<http.Response>? deferredCategoriesRetry;
  bool failMutations = false;

  final List<_RecordedMutation> mutations = <_RecordedMutation>[];
  var _categoryFetchCount = 0;

  final List<Map<String, dynamic>> expenses = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'exp-1',
      'period_id': _kPeriodId,
      'category_id': _kExpFoodId,
      'amount': 25000,
      'transaction_date': '2026-12-08',
      'note': 'Makan siang',
      'entry_mode': 'QUICK_ADD',
      'created_at': '2026-12-08T05:00:00Z',
    },
  ];

  final List<Map<String, dynamic>> incomes = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'inc-1',
      'period_id': _kPeriodId,
      'category_id': _kIncAllowanceId,
      'amount': 500000,
      'transaction_date': '2026-12-01',
      'note': 'Kiriman awal',
      'created_at': '2026-12-01T05:00:00Z',
    },
  ];

  final List<Map<String, dynamic>> templates = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': _kTemplateId,
      'name': 'Kopi Pagi',
      'category_id': _kExpFoodId,
      'suggested_amount': 15000,
      'last_used_at': '2026-12-08T01:00:00Z',
      'use_count': 2,
    },
  ];

  Future<http.Response> _handle(http.Request request) async {
    if (request.method == 'GET' && request.url.path == '/api/v1/periods') {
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
    if (request.method == 'GET' && request.url.path == '/api/v1/categories') {
      _categoryFetchCount += 1;
      if (_categoryFetchCount > 1 && deferredCategoriesRetry != null) {
        return deferredCategoriesRetry!.future;
      }
      return _json(<String, dynamic>{
        'success': true,
        'message': 'OK',
        'data': <Map<String, dynamic>>[
          if (!omitExpenseCategoriesInitially) ...<Map<String, dynamic>>[
            <String, dynamic>{
              'id': _kExpFoodId,
              'name': 'Makan & Minum',
              'transaction_type': 'EXPENSE',
              'is_active': true,
            },
            <String, dynamic>{
              'id': _kExpTransportId,
              'name': 'Transportasi',
              'transaction_type': 'EXPENSE',
              'is_active': true,
            },
          ],
          if (!omitIncomeCategoriesInitially) ...<Map<String, dynamic>>[
            <String, dynamic>{
              'id': _kIncAllowanceId,
              'name': 'Uang Saku',
              'transaction_type': 'INCOME',
              'is_active': true,
            },
            <String, dynamic>{
              'id': _kIncScholarshipId,
              'name': 'Beasiswa',
              'transaction_type': 'INCOME',
              'is_active': true,
            },
          ],
        ],
      });
    }
    if (request.method == 'GET' && request.url.path == '/api/v1/expenses') {
      return _json(<String, dynamic>{
        'success': true,
        'message': 'OK',
        'data': expenses,
      });
    }
    if (request.method == 'GET' && request.url.path == '/api/v1/incomes') {
      return _json(<String, dynamic>{
        'success': true,
        'message': 'OK',
        'data': incomes,
      });
    }
    if (request.method == 'GET' &&
        (request.url.path == '/api/v1/transaction-templates' ||
            request.url.path == '/api/v1/transaction-templates/suggestions')) {
      return _json(<String, dynamic>{
        'success': true,
        'message': 'OK',
        'data': templates,
      });
    }

    final body = request.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;
    mutations.add(_RecordedMutation(request.method, request.url.path, body));

    if (failMutations) {
      return _json(<String, dynamic>{
        'success': false,
        'error_code': 'INTERNAL_SERVER_ERROR',
        'message': 'Database unavailable',
      }, statusCode: 500);
    }

    if (request.method == 'POST' && request.url.path == '/api/v1/incomes') {
      final created = <String, dynamic>{
        'id': 'inc-${incomes.length + 1}',
        'period_id': body['period_id'],
        'category_id': body['category_id'],
        'amount': body['amount'],
        'transaction_date': body['transaction_date'],
        'note': body['note'],
        'created_at': '2026-12-08T06:00:00Z',
      };
      incomes.insert(0, created);
      return _json(<String, dynamic>{
        'success': true,
        'message': 'Created',
        'data': created,
      }, statusCode: 201);
    }

    if (request.method == 'PUT' &&
        request.url.path.startsWith('/api/v1/expenses/')) {
      final updated = <String, dynamic>{
        'id': 'exp-1',
        'period_id': body['period_id'],
        'category_id': body['category_id'],
        'amount': body['amount'],
        'transaction_date': body['transaction_date'],
        'note': body['note'],
        'entry_mode': 'QUICK_ADD',
        'created_at': '2026-12-08T05:00:00Z',
      };
      expenses[0] = updated;
      return _json(<String, dynamic>{
        'success': true,
        'message': 'Updated',
        'data': updated,
      });
    }

    if (request.method == 'POST' &&
        request.url.path == '/api/v1/transaction-templates') {
      final created = <String, dynamic>{
        'id': 'tpl-${templates.length + 1}',
        'name': body['name'],
        'category_id': body['category_id'],
        'suggested_amount': body['suggested_amount'],
        'last_used_at': '2026-12-08T06:00:00Z',
        'use_count': 0,
      };
      templates.insert(0, created);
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
  }
}

void main() {
  group('TransactionsPage dialog lifecycle hardening', () {
    testWidgets(
      'Income dialog: Save & Cancel with keyboard collapse, rapid double-tap Save, rapid double-tap open, validation & DB error',
      (WidgetTester tester) async {
        final harness = _Harness();
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TransactionsPage(
                api: harness.api,
                now: () => DateTime.utc(2026, 12, 8, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pemasukan').last);
        await tester.pumpAndSettle();

        // 1. Rapid repeated dialog-opening taps open strictly one AlertDialog.
        final addIncomeBtn = find.byKey(const Key('transactions_add_income'));
        await tester.tap(addIncomeBtn);
        await tester.tap(addIncomeBtn, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);

        // 2. Cancel while keyboard is open and collapsing -> 0 mutations, 0 exceptions.
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('income_dialog_amount')),
          '150000',
        );
        await tester.tap(find.byKey(const Key('income_dialog_cancel')));
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(harness.mutations, isEmpty);

        // 3. Submit with rapid double-tap Simpan while keyboard collapses -> strictly 1 POST, persisted & rendered.
        await tester.tap(addIncomeBtn);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('income_dialog_amount')),
          '750000',
        );
        await tester.tap(
          find.byKey(const Key('income_dialog_cat_$_kIncScholarshipId')),
        );
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('income_dialog_note')),
          'Beasiswa Riset',
        );
        final submitBtn = find.byKey(const Key('income_dialog_submit'));
        await tester.tap(submitBtn);
        await tester.tap(submitBtn, warnIfMissed: false);
        await _pumpKeyboardCollapseFrames(tester);

        expect(tester.takeException(), isNull);
        expect(harness.mutations, hasLength(1));
        expect(harness.mutations.first.method, 'POST');
        expect(harness.mutations.first.path, '/api/v1/incomes');
        expect(harness.mutations.first.body['amount'], 750000);
        expect(harness.mutations.first.body['category_id'], _kIncScholarshipId);
        expect(find.text('Beasiswa Riset'), findsOneWidget);

        // 4. Validation failure (amount 0) -> 0 additional HTTP calls, safe dismissal & banner.
        await tester.ensureVisible(addIncomeBtn);
        await tester.tap(addIncomeBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('income_dialog_amount')),
          '0',
        );
        await tester.tap(submitBtn);
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(harness.mutations, hasLength(1));
        expect(find.textContaining('Periksa kembali nominal'), findsOneWidget);

        // 5. Backend 500 error -> handled gracefully without crash.
        harness.failMutations = true;
        await tester.ensureVisible(addIncomeBtn);
        await tester.tap(addIncomeBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('income_dialog_amount')),
          '200000',
        );
        await tester.tap(submitBtn);
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(harness.mutations, hasLength(2));
      },
    );

    testWidgets(
      'Expense editing dialog: Save & Cancel with keyboard collapse, rapid double-tap Save, and DB error',
      (WidgetTester tester) async {
        final harness = _Harness();
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TransactionsPage(
                api: harness.api,
                now: () => DateTime.utc(2026, 12, 8, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Cancel with open keyboard collapsing -> 0 mutations, 0 lifecycle errors.
        await tester.tap(find.byTooltip('Edit pengeluaran'));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('expense_dialog_amount')),
          '42000',
        );
        await tester.tap(find.byKey(const Key('expense_dialog_cancel')));
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(harness.mutations, isEmpty);

        // 2. Edit category + amount and rapid double-tap Simpan while keyboard collapses -> strictly 1 PUT.
        await tester.tap(find.byTooltip('Edit pengeluaran'));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('expense_dialog_amount')),
          '38000',
        );
        await tester.tap(
          find.byKey(const Key('expense_dialog_cat_$_kExpTransportId')),
        );
        await tester.pump();
        final submitBtn = find.byKey(const Key('expense_dialog_submit'));
        await tester.tap(submitBtn);
        await tester.tap(submitBtn, warnIfMissed: false);
        await _pumpKeyboardCollapseFrames(tester);

        expect(tester.takeException(), isNull);
        expect(harness.mutations, hasLength(1));
        expect(harness.mutations.first.method, 'PUT');
        expect(harness.mutations.first.path, '/api/v1/expenses/exp-1');
        expect(harness.mutations.first.body['amount'], 38000);
        expect(harness.mutations.first.body['category_id'], _kExpTransportId);

        // 3. Database 500 error handled safely.
        harness.failMutations = true;
        final editExpenseBtn = find.byTooltip('Edit pengeluaran');
        await tester.ensureVisible(editExpenseBtn);
        await tester.tap(editExpenseBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(harness.mutations, hasLength(2));
      },
    );

    testWidgets(
      'Template dialog: Save & Cancel with keyboard collapse, rapid double-tap Save, validation & DB error',
      (WidgetTester tester) async {
        final harness = _Harness();
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TransactionsPage(
                api: harness.api,
                now: () => DateTime.utc(2026, 12, 8, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Template').last);
        await tester.pumpAndSettle();

        // 1. Cancel with open keyboard collapsing -> 0 mutations, 0 exceptions.
        final addTemplateBtn = find.byKey(
          const Key('transactions_add_template'),
        );
        await tester.tap(addTemplateBtn);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('template_dialog_name')),
          'Sarapan Pagi',
        );
        await tester.tap(find.byKey(const Key('template_dialog_cancel')));
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(harness.mutations, isEmpty);

        // 2. Submit with rapid double-tap Simpan while keyboard collapses -> strictly 1 POST.
        await tester.tap(addTemplateBtn);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('template_dialog_name')),
          'Ojek Kampus',
        );
        await tester.tap(
          find.byKey(const Key('template_dialog_cat_$_kExpTransportId')),
        );
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('template_dialog_amount')),
          '12000',
        );
        final submitBtn = find.byKey(const Key('template_dialog_submit'));
        await tester.tap(submitBtn);
        await tester.tap(submitBtn, warnIfMissed: false);
        await _pumpKeyboardCollapseFrames(tester);

        expect(tester.takeException(), isNull);
        expect(harness.mutations, hasLength(1));
        expect(harness.mutations.first.method, 'POST');
        expect(harness.mutations.first.path, '/api/v1/transaction-templates');
        expect(harness.mutations.first.body['name'], 'Ojek Kampus');
        expect(harness.mutations.first.body['category_id'], _kExpTransportId);
        expect(harness.mutations.first.body['suggested_amount'], 12000);
        expect(find.text('Ojek Kampus'), findsOneWidget);

        // 3. Blank template name validation -> 0 additional HTTP calls.
        await tester.tap(addTemplateBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(harness.mutations, hasLength(1));

        // 4. DB 500 error handled safely.
        harness.failMutations = true;
        await tester.tap(addTemplateBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('template_dialog_name')),
          'Template Gagal',
        );
        await tester.tap(submitBtn);
        await _pumpKeyboardCollapseFrames(tester);
        expect(tester.takeException(), isNull);
        expect(harness.mutations, hasLength(2));
      },
    );

    testWidgets(
      'Async onRetry completing after dialog dismissal does not call setState on disposed Income or Expense dialog',
      (WidgetTester tester) async {
        // 1. Income dialog async retry completing after Cancel.
        final incomeRetryCompleter = Completer<http.Response>();
        final incomeHarness = _Harness(
          omitIncomeCategoriesInitially: true,
          deferredCategoriesRetry: incomeRetryCompleter,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: TransactionsPage(api: incomeHarness.api)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pemasukan').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('transactions_add_income')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Muat Ulang'));
        await tester.pump();
        await tester.tap(find.byKey(const Key('income_dialog_cancel')));
        await tester.pumpAndSettle();

        incomeRetryCompleter.complete(
          _json(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': _kIncAllowanceId,
                'name': 'Uang Saku',
                'transaction_type': 'INCOME',
                'is_active': true,
              },
            ],
          }),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 2. Expense edit dialog async retry completing after Cancel.
        final expenseRetryCompleter = Completer<http.Response>();
        final expenseHarness = _Harness(
          omitExpenseCategoriesInitially: true,
          deferredCategoriesRetry: expenseRetryCompleter,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TransactionsPage(
                key: const ValueKey<String>('expense_retry_page'),
                api: expenseHarness.api,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final editExpenseBtn = find.byTooltip('Edit pengeluaran');
        await tester.ensureVisible(editExpenseBtn);
        await tester.tap(editExpenseBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Muat Ulang'));
        await tester.pump();
        await tester.tap(find.byKey(const Key('expense_dialog_cancel')));
        await tester.pumpAndSettle();

        expenseRetryCompleter.complete(
          _json(<String, dynamic>{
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
          }),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
