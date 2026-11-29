import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/transactions/quick_add_page.dart';
import 'package:sakuva/features/transactions/transactions_controller.dart';

const String _kPeriodId = '22222222-2222-4222-8222-222222222222';
const String _kExpenseCategoryId = '33333333-3333-4333-8333-333333333331';
const String _kSecondExpenseCategoryId = '33333333-3333-4333-8333-333333333332';
const String _kIncomeCategoryId = '33333333-3333-4333-8333-333333333333';
const String _kTemplateId = '44444444-4444-4444-8444-444444444441';

http.Response _jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

http.Response _errorResponse({
  required int statusCode,
  required String errorCode,
  required String message,
}) {
  return _jsonResponse(<String, dynamic>{
    'success': false,
    'error_code': errorCode,
    'message': message,
  }, statusCode: statusCode);
}

Map<String, dynamic> _periodJson({
  String id = _kPeriodId,
  String name = 'November 2026',
  String startDate = '2026-11-01',
  String endDate = '2026-11-30',
}) {
  return <String, dynamic>{
    'id': id,
    'name': name,
    'start_date': startDate,
    'end_date': endDate,
    'opening_balance': 500000,
    'status': 'ACTIVE',
  };
}

List<Map<String, dynamic>> _defaultCategoriesJson() {
  return <Map<String, dynamic>>[
    <String, dynamic>{
      'id': _kExpenseCategoryId,
      'name': 'Makan & Minum',
      'transaction_type': 'EXPENSE',
      'is_active': true,
    },
    <String, dynamic>{
      'id': _kSecondExpenseCategoryId,
      'name': 'Transportasi',
      'transaction_type': 'EXPENSE',
      'is_active': true,
    },
    <String, dynamic>{
      'id': _kIncomeCategoryId,
      'name': 'Uang Saku',
      'transaction_type': 'INCOME',
      'is_active': true,
    },
  ];
}

Map<String, dynamic> _templateJson({
  String id = _kTemplateId,
  String name = 'Kopi Pagi',
  String categoryId = _kExpenseCategoryId,
  int? suggestedAmount = 15000,
}) {
  return <String, dynamic>{
    'id': id,
    'name': name,
    'category_id': categoryId,
    'suggested_amount': suggestedAmount,
    'last_used_at': '2026-11-23T01:00:00Z',
    'use_count': 3,
  };
}

Map<String, dynamic> _expenseJson({
  required String id,
  int amount = 25000,
  String date = '2026-11-24',
  String? note = 'Makan siang',
}) {
  return <String, dynamic>{
    'id': id,
    'period_id': _kPeriodId,
    'category_id': _kExpenseCategoryId,
    'amount': amount,
    'transaction_date': date,
    'note': note,
    'entry_mode': 'QUICK_ADD',
    'created_at': '2026-11-24T05:00:00Z',
  };
}

Map<String, dynamic> _expenseCreatedJson({
  String id = '55555555-5555-4555-8555-555555555551',
  int amount = 25000,
  String date = '2026-11-24',
}) {
  return <String, dynamic>{
    'transaction_id': id,
    'amount': amount,
    'category': <String, dynamic>{
      'id': _kExpenseCategoryId,
      'name': 'Makan & Minum',
      'transaction_type': 'EXPENSE',
      'is_active': true,
    },
    'transaction_date': date,
    'entry_mode': 'QUICK_ADD',
    'created_at': '2026-11-24T05:00:00Z',
  };
}

Map<String, dynamic> _incomeJson({
  required String id,
  int amount = 300000,
  String date = '2026-11-24',
  String? note = 'Kiriman bulanan',
}) {
  return <String, dynamic>{
    'id': id,
    'period_id': _kPeriodId,
    'category_id': _kIncomeCategoryId,
    'amount': amount,
    'transaction_date': date,
    'note': note,
    'created_at': '2026-11-24T04:00:00Z',
  };
}

SakuvaFinancialApi _buildApi(MockClientHandler handler) {
  final client = SakuvaApiClient(
    config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
    tokenProvider: () => 'test-token',
    httpClient: MockClient(handler),
  );
  return SakuvaFinancialApi(client);
}

void main() {
  group('QuickAddPage widget behavior', () {
    testWidgets(
      'submits Quick Add expense with description, QUICK_ADD entry_mode, and injected Asia/Jakarta date',
      (WidgetTester tester) async {
        Map<String, dynamic>? capturedPayload;

        final api = _buildApi((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[_periodJson()],
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.method == 'GET' &&
              (request.url.path == '/api/v1/transaction-templates' ||
                  request.url.path ==
                      '/api/v1/transaction-templates/suggestions')) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[_templateJson()],
            });
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/expenses') {
            capturedPayload = jsonDecode(request.body) as Map<String, dynamic>;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': _expenseCreatedJson(amount: 25000, date: '2026-11-24'),
            }, statusCode: 201);
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/expenses') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          fail('Unexpected request: ${request.method} ${request.url}');
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: QuickAddPage(
                api: api,
                now: () => DateTime.utc(2026, 11, 24, 15, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final dateField = tester.widget<TextField>(
          find.byKey(const Key('quick_add_date')),
        );
        expect(dateField.controller?.text, '2026-11-24');

        await tester.enterText(
          find.byKey(const Key('quick_add_amount')),
          '25.000',
        );
        await tester.enterText(
          find.byKey(const Key('quick_add_description')),
          'Nasi Padang',
        );
        await tester.ensureVisible(find.byKey(const Key('quick_add_submit')));
        await tester.tap(find.byKey(const Key('quick_add_submit')));
        await tester.pumpAndSettle();

        expect(capturedPayload, isNotNull);
        expect(capturedPayload!['period_id'], _kPeriodId);
        expect(capturedPayload!['category_id'], _kExpenseCategoryId);
        expect(capturedPayload!['amount'], 25000);
        expect(capturedPayload!['transaction_date'], '2026-11-24');
        expect(capturedPayload!['description'], 'Nasi Padang');
        expect(capturedPayload!['entry_mode'], 'QUICK_ADD');
        expect(capturedPayload!.containsKey('template_id'), isFalse);
      },
    );

    testWidgets(
      'template chip prefills only with 0 POST calls until explicit save, and category change clears template_id',
      (WidgetTester tester) async {
        var expensePostCount = 0;
        Map<String, dynamic>? capturedPayload;

        final api = _buildApi((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[_periodJson()],
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.method == 'GET' &&
              (request.url.path == '/api/v1/transaction-templates' ||
                  request.url.path ==
                      '/api/v1/transaction-templates/suggestions')) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[_templateJson()],
            });
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/expenses') {
            expensePostCount += 1;
            capturedPayload = jsonDecode(request.body) as Map<String, dynamic>;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': _expenseCreatedJson(amount: 15000, date: '2026-11-24'),
            }, statusCode: 201);
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/expenses') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          fail('Unexpected request: ${request.method} ${request.url}');
        });

        final controller = TransactionsController(
          api: api,
          now: () => DateTime.utc(2026, 11, 24, 15, 0),
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: QuickAddPage(api: api, controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tapping a template suggestion prefills form inputs only (0 POST calls).
        await tester.tap(
          find.byKey(const Key('quick_add_template_$_kTemplateId')),
        );
        await tester.pumpAndSettle();

        expect(expensePostCount, 0);
        expect(controller.selectedTemplateId, _kTemplateId);
        final amountField = tester.widget<TextField>(
          find.byKey(const Key('quick_add_amount')),
        );
        final descriptionField = tester.widget<TextField>(
          find.byKey(const Key('quick_add_description')),
        );
        expect(amountField.controller?.text, '15000');
        expect(descriptionField.controller?.text, 'Kopi Pagi');

        // Explicit save sends template_id + description.
        await tester.ensureVisible(find.byKey(const Key('quick_add_submit')));
        await tester.tap(find.byKey(const Key('quick_add_submit')));
        await tester.pumpAndSettle();

        expect(expensePostCount, 1);
        expect(capturedPayload!['template_id'], _kTemplateId);
        expect(capturedPayload!['description'], 'Kopi Pagi');
        expect(capturedPayload!['entry_mode'], 'QUICK_ADD');

        // Selecting a template then changing category clears template_id.
        controller.selectTemplateSuggestion(
          controller.templateSuggestions.first,
        );
        expect(controller.selectedTemplateId, _kTemplateId);
        controller.handleQuickAddCategoryChanged(_kSecondExpenseCategoryId);
        expect(controller.selectedTemplateId, isNull);
      },
    );
  });

  group('TransactionsController validation, CRUD, pagination, and races', () {
    test('rejects zero, negative, decimal, and non-numeric Rupiah with 0 HTTP calls', () async {
      var calls = 0;
      final api = _buildApi((request) async {
        calls += 1;
        return _jsonResponse(<String, dynamic>{}, statusCode: 500);
      });
      final controller = TransactionsController(api: api);
      addTearDown(controller.dispose);

      for (final invalid in const <String>['0', '-5000', '12.5', 'abc', '']) {
        final ok = await controller.submitQuickExpense(
          periodId: _kPeriodId,
          categoryId: _kExpenseCategoryId,
          amountInput: invalid,
          transactionDate: '2026-11-24',
        );
        expect(ok, isFalse);
        expect(controller.mutationErrorMessage, isNotNull);
      }
      expect(calls, 0);
    });

    test('supports income/expense/template CRUD contracts (note field, 204 delete, PATCH omit null suggested_amount, 409 conflict)', () async {
      final recordedRequests =
          <({String method, String path, Map<String, dynamic>? body})>[];
      var triggerConflict = false;

      final api = _buildApi((request) async {
        final body = request.body.isEmpty
            ? null
            : jsonDecode(request.body) as Map<String, dynamic>;
        recordedRequests.add((
          method: request.method,
          path: request.url.path,
          body: body,
        ));

        if (triggerConflict && request.method == 'POST') {
          return _errorResponse(
            statusCode: 409,
            errorCode: 'CONFLICT',
            message: 'Daily summary and detailed expenses cannot exist on the same date',
          );
        }

        if (request.method == 'GET') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        }
        if (request.method == 'POST' && request.url.path == '/api/v1/incomes') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': _incomeJson(id: 'inc-1'),
          }, statusCode: 201);
        }
        if (request.method == 'PUT' &&
            request.url.path == '/api/v1/incomes/inc-1') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Updated',
            'data': _incomeJson(id: 'inc-1', amount: 350000),
          });
        }
        if (request.method == 'PUT' &&
            request.url.path == '/api/v1/expenses/exp-1') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Updated',
            'data': _expenseJson(id: 'exp-1', amount: 30000),
          });
        }
        if (request.method == 'PATCH' &&
            request.url.path == '/api/v1/transaction-templates/$_kTemplateId') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Updated',
            'data': _templateJson(name: 'Kopi Sore'),
          });
        }
        if (request.method == 'DELETE') {
          return http.Response('', 204);
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final controller = TransactionsController(api: api);
      addTearDown(controller.dispose);

      expect(
        await controller.createIncome(
          periodId: _kPeriodId,
          categoryId: _kIncomeCategoryId,
          amountInput: '300000',
          transactionDate: '2026-11-24',
          note: 'Uang bulanan',
        ),
        isTrue,
      );
      expect(
        await controller.updateIncome(
          incomeId: 'inc-1',
          periodId: _kPeriodId,
          categoryId: _kIncomeCategoryId,
          amountInput: '350000',
          transactionDate: '2026-11-24',
          note: 'Tambahan',
        ),
        isTrue,
      );
      expect(
        await controller.updateExpense(
          expenseId: 'exp-1',
          periodId: _kPeriodId,
          categoryId: _kExpenseCategoryId,
          amountInput: '30000',
          transactionDate: '2026-11-24',
          note: 'Koreksi',
        ),
        isTrue,
      );
      expect(
        await controller.updateTemplate(
          templateId: _kTemplateId,
          name: 'Kopi Sore',
          categoryId: _kExpenseCategoryId,
          suggestedAmountInput: '   ',
        ),
        isTrue,
      );
      expect(await controller.deleteExpense('exp-1'), isTrue);
      expect(await controller.deleteIncome('inc-1'), isTrue);
      expect(await controller.deleteTemplate(_kTemplateId), isTrue);

      final postIncome = recordedRequests.firstWhere(
        (r) => r.method == 'POST' && r.path == '/api/v1/incomes',
      );
      expect(postIncome.body!['note'], 'Uang bulanan');
      expect(postIncome.body!.containsKey('description'), isFalse);

      final putExpense = recordedRequests.firstWhere(
        (r) => r.method == 'PUT' && r.path == '/api/v1/expenses/exp-1',
      );
      expect(putExpense.body!['note'], 'Koreksi');
      expect(putExpense.body!.containsKey('description'), isFalse);

      final patchTemplate = recordedRequests.firstWhere(
        (r) =>
            r.method == 'PATCH' &&
            r.path == '/api/v1/transaction-templates/$_kTemplateId',
      );
      expect(patchTemplate.body!.containsKey('suggested_amount'), isFalse);

      // 409 conflict surfaces supportive message.
      triggerConflict = true;
      final conflictOk = await controller.submitQuickExpense(
        periodId: _kPeriodId,
        categoryId: _kExpenseCategoryId,
        amountInput: '15000',
        transactionDate: '2026-11-24',
      );
      expect(conflictOk, isFalse);
      expect(controller.mutationErrorMessage, contains('konflik data'));
      expect(
        controller.mutationErrorMessage,
        contains(
          'Daily summary and detailed expenses cannot exist on the same date',
        ),
      );
    });

    test('pagination appends with ID deduplication, page 1 replaces cleanly, and failed page 2 preserves loaded items and hasMore', () async {
      var failPage2 = false;

      final api = _buildApi((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v1/expenses') {
          final page = int.parse(request.url.queryParameters['page'] ?? '1');
          if (page == 1) {
            final items = List<Map<String, dynamic>>.generate(
              kTransactionsPageSize,
              (i) => _expenseJson(id: 'exp-${i + 1}', amount: 10000 + i),
            );
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': items,
            });
          }
          if (page == 2) {
            if (failPage2) {
              return _errorResponse(
                statusCode: 500,
                errorCode: 'INTERNAL_ERROR',
                message: 'Gagal memuat halaman berikutnya',
              );
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                // Overlapping ID from page 1 must be deduplicated.
                _expenseJson(id: 'exp-20', amount: 10019),
                _expenseJson(id: 'exp-21', amount: 21000),
                _expenseJson(id: 'exp-22', amount: 22000),
              ],
            });
          }
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final controller = TransactionsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadExpenses(page: 1);
      expect(controller.expenses.length, 20);
      expect(controller.expensePage, 1);
      expect(controller.hasMoreExpenses, isTrue);

      // Failed page 2 preserves existing page 1 items, page index, and hasMore.
      failPage2 = true;
      await controller.loadNextExpensesPage();
      expect(controller.expenses.length, 20);
      expect(controller.expensePage, 1);
      expect(controller.hasMoreExpenses, isTrue);
      expect(controller.expenseErrorMessage, isNotNull);

      // Retrying page 2 appends and deduplicates exp-20.
      failPage2 = false;
      await controller.loadNextExpensesPage();
      expect(controller.expenses.length, 22);
      expect(controller.expensePage, 2);
      expect(controller.hasMoreExpenses, isFalse);
      expect(controller.expenseErrorMessage, isNull);

      // Reloading page 1 replaces rather than appends.
      await controller.loadExpenses(page: 1);
      expect(controller.expenses.length, 20);
      expect(controller.expensePage, 1);
      expect(controller.hasMoreExpenses, isTrue);
    });

    test('applyFilters validates dates, resets both pagination streams to page 1, and keeps expense/income streams independent', () async {
      var failExpenseStream = false;
      final capturedQueries = <Uri>[];

      final api = _buildApi((request) async {
        capturedQueries.add(request.url);
        if (request.method == 'GET' && request.url.path == '/api/v1/expenses') {
          if (failExpenseStream) {
            return _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_ERROR',
              message: 'Expense list failed',
            );
          }
          final period = request.url.queryParameters['period_id'];
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _expenseJson(id: 'exp-${period ?? 'all'}'),
            ],
          });
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/incomes') {
          final period = request.url.queryParameters['period_id'];
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _incomeJson(id: 'inc-${period ?? 'all'}'),
            ],
          });
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final controller = TransactionsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadExpenses(page: 1);
      await controller.loadIncomes(page: 1);
      expect(controller.expenses.single.id, 'exp-all');
      expect(controller.incomes.single.id, 'inc-all');

      // Invalid date range blocks filter without issuing HTTP calls.
      final beforeInvalidCount = capturedQueries.length;
      final badRange = await controller.applyFilters(
        startDate: '2026-11-20',
        endDate: '2026-11-10',
      );
      expect(badRange, isFalse);
      expect(capturedQueries.length, beforeInvalidCount);

      // Valid filter with expense failure leaves income stream healthy and resets pages to 1.
      failExpenseStream = true;
      final ok = await controller.applyFilters(
        periodId: 'period-2',
        startDate: '2026-11-01',
        endDate: '2026-11-15',
      );
      expect(ok, isTrue);
      expect(controller.expensePage, 1);
      expect(controller.incomePage, 1);
      expect(controller.expenses, isEmpty);
      expect(controller.expenseErrorMessage, isNotNull);
      expect(controller.incomes.single.id, 'inc-period-2');
      expect(controller.incomeErrorMessage, isNull);
    });

    test('stale read and stale 500 error completing after mutation + reload are discarded without corrupting current state', () async {
      final staleReadCompleter = Completer<http.Response>();
      final staleErrorCompleter = Completer<http.Response>();
      var expenseGetCalls = 0;

      final api = _buildApi((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v1/expenses') {
          expenseGetCalls += 1;
          if (expenseGetCalls == 1) {
            return staleReadCompleter.future;
          }
          if (expenseGetCalls == 2) {
            // Post-mutation fresh page 1 reload.
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _expenseJson(id: 'exp-fresh', amount: 45000),
              ],
            });
          }
          if (expenseGetCalls == 3) {
            return staleErrorCompleter.future;
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _expenseJson(id: 'exp-latest', amount: 55000),
            ],
          });
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/expenses') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': _expenseCreatedJson(id: 'exp-fresh', amount: 45000),
          }, statusCode: 201);
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final controller = TransactionsController(api: api);
      addTearDown(controller.dispose);

      // Start a slow pre-mutation read.
      final slowReadFuture = controller.loadExpenses(page: 1);

      // Perform mutation which invalidates older counter and reloads fresh data.
      final saved = await controller.submitQuickExpense(
        periodId: _kPeriodId,
        categoryId: _kExpenseCategoryId,
        amountInput: '45000',
        transactionDate: '2026-11-24',
      );
      expect(saved, isTrue);
      expect(controller.expenses.single.id, 'exp-fresh');

      // Resolve stale read late; it must be discarded.
      staleReadCompleter.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <Map<String, dynamic>>[
            _expenseJson(id: 'exp-stale', amount: 1000),
          ],
        }),
      );
      await slowReadFuture;
      expect(controller.expenses.single.id, 'exp-fresh');
      expect(controller.isLoadingExpenses, isFalse);

      // Now start a superseded read that will fail with 500 after a newer read succeeds.
      final staleErrFuture = controller.loadExpenses(page: 1);
      await controller.loadExpenses(page: 1);
      expect(controller.expenses.single.id, 'exp-latest');
      expect(controller.expenseErrorMessage, isNull);

      staleErrorCompleter.complete(
        _errorResponse(
          statusCode: 500,
          errorCode: 'INTERNAL_ERROR',
          message: 'Stale error should be ignored',
        ),
      );
      await staleErrFuture;
      expect(controller.expenses.single.id, 'exp-latest');
      expect(controller.expenseErrorMessage, isNull);
      expect(controller.isLoadingExpenses, isFalse);
    });

    test('single-flight blocks concurrent mutations and disposal during in-flight submit is safe', () async {
      final firstPostCompleter = Completer<http.Response>();
      final firstPostReachedTransport = Completer<void>();
      var postCalls = 0;

      final api = _buildApi((request) async {
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/expenses') {
          postCalls += 1;
          if (!firstPostReachedTransport.isCompleted) {
            firstPostReachedTransport.complete();
          }
          return firstPostCompleter.future;
        }
        if (request.method == 'GET') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final controller = TransactionsController(api: api);
      var notificationsAfterDispose = 0;
      var disposed = false;
      controller.addListener(() {
        if (disposed) {
          notificationsAfterDispose += 1;
        }
      });

      final firstSubmit = controller.submitQuickExpense(
        periodId: _kPeriodId,
        categoryId: _kExpenseCategoryId,
        amountInput: '20000',
        transactionDate: '2026-11-24',
      );

      // Concurrent duplicate call must be blocked immediately before first completes.
      final duplicateSubmit = await controller.submitQuickExpense(
        periodId: _kPeriodId,
        categoryId: _kExpenseCategoryId,
        amountInput: '20000',
        transactionDate: '2026-11-24',
      );
      expect(duplicateSubmit, isFalse);

      await firstPostReachedTransport.future;
      expect(postCalls, 1);

      // Dispose while the first POST is still in flight.
      disposed = true;
      controller.dispose();

      firstPostCompleter.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Created',
          'data': _expenseCreatedJson(amount: 20000),
        }, statusCode: 201),
      );

      expect(await firstSubmit, isTrue);
      expect(postCalls, 1);
      expect(notificationsAfterDispose, 0);
    });
  });
}
