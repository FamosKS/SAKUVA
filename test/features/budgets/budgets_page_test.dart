import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/budgets/budgets_controller.dart';
import 'package:sakuva/features/budgets/budgets_page.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';

const String _kPeriodA = '22222222-2222-4222-8222-222222222221';
const String _kPeriodB = '22222222-2222-4222-8222-222222222222';
const String _kCatFood = '33333333-3333-4333-8333-333333333331';
const String _kCatTransport = '33333333-3333-4333-8333-333333333332';
const String _kCatIncome = '33333333-3333-4333-8333-333333333333';
const String _kCatInactive = '33333333-3333-4333-8333-333333333334';
const String _kBudgetTotal = '44444444-4444-4444-8444-444444444441';
const String _kBudgetFood = '44444444-4444-4444-8444-444444444442';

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

SakuvaFinancialApi _buildApi(MockClientHandler handler) {
  final client = SakuvaApiClient(
    config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
    tokenProvider: () => 'test-token',
    httpClient: MockClient(handler),
  );
  return SakuvaFinancialApi(client);
}

Map<String, dynamic> _periodJson({
  required String id,
  required String name,
  String startDate = '2026-11-01',
  String endDate = '2026-11-30',
  int openingBalance = 500000,
  String status = 'ACTIVE',
}) {
  return <String, dynamic>{
    'id': id,
    'name': name,
    'start_date': startDate,
    'end_date': endDate,
    'opening_balance': openingBalance,
    'status': status,
  };
}

Map<String, dynamic> _categoryJson({
  required String id,
  required String name,
  String transactionType = 'EXPENSE',
  bool isActive = true,
}) {
  return <String, dynamic>{
    'id': id,
    'name': name,
    'transaction_type': transactionType,
    'is_active': isActive,
  };
}

Map<String, dynamic> _configuredBudgetStatusJson({
  required String id,
  required String periodId,
  String? categoryId,
  required int budgetAmount,
  required int actualExpense,
  required double utilization,
}) {
  return <String, dynamic>{
    'id': id,
    'period_id': periodId,
    'category_id': categoryId,
    'configured': true,
    'budget_amount': budgetAmount,
    'actual_expense': actualExpense,
    'utilization': utilization,
  };
}

Map<String, dynamic> _unconfiguredBudgetStatusJson({
  required String periodId,
  String? categoryId,
  required int actualExpense,
}) {
  return <String, dynamic>{
    'id': null,
    'period_id': periodId,
    'category_id': categoryId,
    'configured': false,
    'budget_amount': null,
    'actual_expense': actualExpense,
    'utilization': null,
  };
}

List<Map<String, dynamic>> _defaultPeriodsJson() => <Map<String, dynamic>>[
  _periodJson(
    id: _kPeriodA,
    name: 'Oktober 2026',
    startDate: '2026-10-01',
    endDate: '2026-10-31',
    status: 'CLOSED',
  ),
  _periodJson(id: _kPeriodB, name: 'November 2026', status: 'ACTIVE'),
];

List<Map<String, dynamic>> _defaultCategoriesJson() => <Map<String, dynamic>>[
  _categoryJson(id: _kCatFood, name: 'Makan & Minum'),
  _categoryJson(id: _kCatTransport, name: 'Transportasi'),
  _categoryJson(id: _kCatIncome, name: 'Uang Saku', transactionType: 'INCOME'),
  _categoryJson(
    id: _kCatInactive,
    name: 'Kategori Arsip',
    transactionType: 'EXPENSE',
    isActive: false,
  ),
];

void main() {
  group('BudgetsController validation and CRUD', () {
    test('rejects invalid, zero, negative, decimal Rupiah, empty period, and non-expense/inactive categories with zero HTTP calls', () async {
      var mutationCalls = 0;
      final api = _buildApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _defaultPeriodsJson(),
          });
        }
        if (request.url.path == '/api/v1/categories') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _defaultCategoriesJson(),
          });
        }
        if (request.url.path == '/api/v1/budgets' && request.method == 'GET') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        }
        mutationCalls += 1;
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': const <String, dynamic>{},
        });
      });

      final controller = BudgetsController(api: api);
      addTearDown(controller.dispose);
      await controller.loadInitial();

      for (final invalidAmount in const <String>[
        '',
        '   ',
        '0',
        '-50000',
        '12500.5',
        '12500,5',
        'seratus',
      ]) {
        final created = await controller.createBudget(
          periodId: _kPeriodB,
          categoryId: _kCatFood,
          amountInput: invalidAmount,
        );
        expect(created, isFalse, reason: 'amount=$invalidAmount');
        expect(controller.mutationErrorMessage, isNotNull);
      }

      expect(
        await controller.createBudget(
          periodId: '   ',
          categoryId: null,
          amountInput: '250000',
        ),
        isFalse,
      );
      expect(
        await controller.createBudget(
          periodId: _kPeriodB,
          categoryId: _kCatIncome,
          amountInput: '250000',
        ),
        isFalse,
      );
      expect(
        await controller.createBudget(
          periodId: _kPeriodB,
          categoryId: _kCatInactive,
          amountInput: '250000',
        ),
        isFalse,
      );
      expect(
        await controller.updateBudget(
          budgetId: '   ',
          periodId: _kPeriodB,
          categoryId: _kCatFood,
          amountInput: '250000',
        ),
        isFalse,
      );
      expect(
        await controller.updateBudget(
          budgetId: _kBudgetFood,
          periodId: _kPeriodB,
          categoryId: _kCatFood,
          amountInput: '0',
        ),
        isFalse,
      );
      expect(await controller.deleteBudget('  '), isFalse);

      expect(mutationCalls, 0);
    });

    test('supports create (total null category & category), update, delete 204, and 409 duplicate conflict', () async {
      final recordedRequests = <String>[];
      Map<String, dynamic>? lastPostBody;
      Map<String, dynamic>? lastPutBody;
      var currentBudgets = <Map<String, dynamic>>[];

      final api = _buildApi((request) async {
        recordedRequests.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/v1/periods') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _defaultPeriodsJson(),
          });
        }
        if (request.url.path == '/api/v1/categories') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _defaultCategoriesJson(),
          });
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/budgets') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': currentBudgets,
          });
        }
        if (request.method == 'POST' && request.url.path == '/api/v1/budgets') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          lastPostBody = body;
          if (body['category_id'] == _kCatTransport) {
            return _errorResponse(
              statusCode: 409,
              errorCode: 'CONFLICT',
              message: 'Resource already exists',
            );
          }
          final newId = body['category_id'] == null
              ? _kBudgetTotal
              : _kBudgetFood;
          currentBudgets = <Map<String, dynamic>>[
            ...currentBudgets,
            _configuredBudgetStatusJson(
              id: newId,
              periodId: body['period_id'] as String,
              categoryId: body['category_id'] as String?,
              budgetAmount: body['budget_amount'] as int,
              actualExpense: 100000,
              utilization: 100000 / (body['budget_amount'] as int),
            ),
          ];
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Budget created',
            'data': <String, dynamic>{
              'id': newId,
              'period_id': body['period_id'],
              'category_id': body['category_id'],
              'budget_amount': body['budget_amount'],
            },
          }, statusCode: 201);
        }
        if (request.method == 'PUT' &&
            request.url.path == '/api/v1/budgets/$_kBudgetTotal') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          lastPutBody = body;
          currentBudgets = <Map<String, dynamic>>[
            _configuredBudgetStatusJson(
              id: _kBudgetTotal,
              periodId: body['period_id'] as String,
              categoryId: body['category_id'] as String?,
              budgetAmount: body['budget_amount'] as int,
              actualExpense: 100000,
              utilization: 0.125,
            ),
          ];
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Budget updated',
            'data': <String, dynamic>{
              'id': _kBudgetTotal,
              'period_id': body['period_id'],
              'category_id': body['category_id'],
              'budget_amount': body['budget_amount'],
            },
          });
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/api/v1/budgets/$_kBudgetTotal') {
          currentBudgets = <Map<String, dynamic>>[];
          return http.Response('', 204);
        }
        return _errorResponse(
          statusCode: 404,
          errorCode: 'NOT_FOUND',
          message: 'Unexpected path',
        );
      });

      final controller = BudgetsController(api: api);
      addTearDown(controller.dispose);
      await controller.loadInitial();

      // Create total period budget (category_id: null)
      final createdTotal = await controller.createBudget(
        periodId: _kPeriodB,
        categoryId: null,
        amountInput: 'Rp 500.000',
      );
      expect(createdTotal, isTrue);
      expect(lastPostBody, <String, dynamic>{
        'period_id': _kPeriodB,
        'category_id': null,
        'budget_amount': 500000,
      });
      expect(controller.budgets, hasLength(1));
      expect(controller.budgets.first.categoryId, isNull);
      expect(controller.mutationSuccessMessage, isNotNull);
      expect(controller.mutationErrorMessage, isNull);

      // 409 duplicate conflict does NOT trigger follow-up GET /budgets
      final getsBeforeConflict = recordedRequests
          .where((entry) => entry == 'GET /api/v1/budgets')
          .length;
      final duplicateResult = await controller.createBudget(
        periodId: _kPeriodB,
        categoryId: _kCatTransport,
        amountInput: '150000',
      );
      final getsAfterConflict = recordedRequests
          .where((entry) => entry == 'GET /api/v1/budgets')
          .length;
      expect(duplicateResult, isFalse);
      expect(getsAfterConflict, getsBeforeConflict);
      expect(controller.mutationErrorMessage, contains('konflik data'));
      expect(
        controller.mutationErrorMessage,
        contains('Resource already exists'),
      );
      expect(controller.mutationSuccessMessage, isNull);

      // Update total budget
      final updated = await controller.updateBudget(
        budgetId: _kBudgetTotal,
        periodId: _kPeriodB,
        categoryId: null,
        amountInput: '800000',
      );
      expect(updated, isTrue);
      expect(lastPutBody, <String, dynamic>{
        'period_id': _kPeriodB,
        'category_id': null,
        'budget_amount': 800000,
      });
      expect(controller.budgets.first.budgetAmount, 800000);

      // Delete budget (204 No Content)
      final deleted = await controller.deleteBudget(_kBudgetTotal);
      expect(deleted, isTrue);
      expect(controller.budgets, isEmpty);
      expect(controller.mutationSuccessMessage, isNotNull);
    });
  });

  group(
    'BudgetsController P2 per-loader pagination (periods, categories, budgets)',
    () {
      test('periods loader: early termination on <100 with deduplication, page-10 truncation cap, and page-2 500 error', () async {
        // 1) Early termination + deduplication
        final requestedPeriodPages1 = <int>[];
        final apiEarly = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            requestedPeriodPages1.add(page);
            if (page == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': List<Map<String, dynamic>>.generate(
                  100,
                  (i) => _periodJson(id: 'p-$i', name: 'Periode $i'),
                ),
              });
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _periodJson(id: 'p-99', name: 'Periode 99 Duplikat'),
                _periodJson(id: 'p-100', name: 'Periode 100'),
              ],
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });
        final ctrlEarly = BudgetsController(api: apiEarly);
        addTearDown(ctrlEarly.dispose);
        await ctrlEarly.loadReferences();

        expect(requestedPeriodPages1, <int>[1, 2]);
        expect(ctrlEarly.periods, hasLength(101));
        expect(ctrlEarly.isPeriodsTruncated, isFalse);
        expect(ctrlEarly.referenceErrorMessage, isNull);

        // 2) Truncation when page 10 returns 100 items
        final requestedPeriodPages2 = <int>[];
        final apiTruncated = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            requestedPeriodPages2.add(page);
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': List<Map<String, dynamic>>.generate(
                100,
                (i) => _periodJson(id: 'p-$page-$i', name: 'Periode $page-$i'),
              ),
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });
        final ctrlTruncated = BudgetsController(api: apiTruncated);
        addTearDown(ctrlTruncated.dispose);
        await ctrlTruncated.loadReferences();

        expect(requestedPeriodPages2, List<int>.generate(10, (i) => i + 1));
        expect(ctrlTruncated.periods, hasLength(1000));
        expect(ctrlTruncated.isPeriodsTruncated, isTrue);
        expect(ctrlTruncated.hasTruncatedData, isTrue);

        // 3) Page-2 500 failure surfaces error and never presents partial page 1 as complete
        final apiFailPage2 = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            if (page == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': List<Map<String, dynamic>>.generate(
                  100,
                  (i) => _periodJson(id: 'p-$i', name: 'Periode $i'),
                ),
              });
            }
            return _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_SERVER_ERROR',
              message: 'Period page 2 failed',
            );
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });
        final ctrlFail = BudgetsController(api: apiFailPage2);
        addTearDown(ctrlFail.dispose);
        await ctrlFail.loadReferences();

        expect(ctrlFail.referenceErrorMessage, isNotNull);
        expect(ctrlFail.periods, isEmpty);
        expect(ctrlFail.isPeriodsTruncated, isFalse);
      });

      test('categories loader: early termination on <100 with deduplication, page-10 truncation cap, and page-2 500 error', () async {
        // 1) Early termination + deduplication
        final requestedCatPages1 = <int>[];
        final apiEarly = _buildApi((request) async {
          if (request.url.path == '/api/v1/categories') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            requestedCatPages1.add(page);
            if (page == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': List<Map<String, dynamic>>.generate(
                  100,
                  (i) => _categoryJson(id: 'c-$i', name: 'Kategori $i'),
                ),
              });
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _categoryJson(id: 'c-99', name: 'Kategori 99 Duplikat'),
                _categoryJson(id: 'c-100', name: 'Kategori 100'),
              ],
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });
        final ctrlEarly = BudgetsController(api: apiEarly);
        addTearDown(ctrlEarly.dispose);
        await ctrlEarly.loadReferences();

        expect(requestedCatPages1, <int>[1, 2]);
        expect(ctrlEarly.categories, hasLength(101));
        expect(ctrlEarly.isCategoriesTruncated, isFalse);
        expect(ctrlEarly.referenceErrorMessage, isNull);

        // 2) Truncation when page 10 returns 100 items
        final requestedCatPages2 = <int>[];
        final apiTruncated = _buildApi((request) async {
          if (request.url.path == '/api/v1/categories') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            requestedCatPages2.add(page);
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': List<Map<String, dynamic>>.generate(
                100,
                (i) =>
                    _categoryJson(id: 'c-$page-$i', name: 'Kategori $page-$i'),
              ),
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });
        final ctrlTruncated = BudgetsController(api: apiTruncated);
        addTearDown(ctrlTruncated.dispose);
        await ctrlTruncated.loadReferences();

        expect(requestedCatPages2, List<int>.generate(10, (i) => i + 1));
        expect(ctrlTruncated.categories, hasLength(1000));
        expect(ctrlTruncated.isCategoriesTruncated, isTrue);
        expect(ctrlTruncated.hasTruncatedData, isTrue);

        // 3) Page-2 500 failure surfaces error and never presents partial page 1 as complete
        final apiFailPage2 = _buildApi((request) async {
          if (request.url.path == '/api/v1/categories') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            if (page == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': List<Map<String, dynamic>>.generate(
                  100,
                  (i) => _categoryJson(id: 'c-$i', name: 'Kategori $i'),
                ),
              });
            }
            return _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_SERVER_ERROR',
              message: 'Category page 2 failed',
            );
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });
        final ctrlFail = BudgetsController(api: apiFailPage2);
        addTearDown(ctrlFail.dispose);
        await ctrlFail.loadReferences();

        expect(ctrlFail.referenceErrorMessage, isNotNull);
        expect(ctrlFail.categories, isEmpty);
        expect(ctrlFail.isCategoriesTruncated, isFalse);
      });

      test('budgets loader: early termination on <100 with deduplication, page-10 truncation cap, and page-2 500 error', () async {
        // 1) Early termination + deduplication
        final requestedBudgetPages1 = <int>[];
        final apiEarly = _buildApi((request) async {
          if (request.url.path == '/api/v1/budgets') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            requestedBudgetPages1.add(page);
            if (page == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': List<Map<String, dynamic>>.generate(
                  100,
                  (i) => _configuredBudgetStatusJson(
                    id: 'b-$i',
                    periodId: _kPeriodB,
                    categoryId: 'cat-$i',
                    budgetAmount: 100000,
                    actualExpense: 25000,
                    utilization: 0.25,
                  ),
                ),
              });
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _configuredBudgetStatusJson(
                  id: 'b-99-dup',
                  periodId: _kPeriodB,
                  categoryId: 'cat-99',
                  budgetAmount: 100000,
                  actualExpense: 25000,
                  utilization: 0.25,
                ),
                _configuredBudgetStatusJson(
                  id: 'b-100',
                  periodId: _kPeriodB,
                  categoryId: 'cat-100',
                  budgetAmount: 100000,
                  actualExpense: 25000,
                  utilization: 0.25,
                ),
              ],
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });
        final ctrlEarly = BudgetsController(api: apiEarly);
        addTearDown(ctrlEarly.dispose);
        final okEarly = await ctrlEarly.loadBudgets();

        expect(okEarly, isTrue);
        expect(requestedBudgetPages1, <int>[1, 2]);
        expect(ctrlEarly.budgets, hasLength(101));
        expect(ctrlEarly.isBudgetsTruncated, isFalse);
        expect(ctrlEarly.budgetsErrorMessage, isNull);

        // 2) Truncation when page 10 returns 100 items
        final requestedBudgetPages2 = <int>[];
        final apiTruncated = _buildApi((request) async {
          if (request.url.path == '/api/v1/budgets') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            requestedBudgetPages2.add(page);
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': List<Map<String, dynamic>>.generate(
                100,
                (i) => _configuredBudgetStatusJson(
                  id: 'b-$page-$i',
                  periodId: _kPeriodB,
                  categoryId: 'cat-$page-$i',
                  budgetAmount: 100000,
                  actualExpense: 25000,
                  utilization: 0.25,
                ),
              ),
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });
        final ctrlTruncated = BudgetsController(api: apiTruncated);
        addTearDown(ctrlTruncated.dispose);
        final okTruncated = await ctrlTruncated.loadBudgets();

        expect(okTruncated, isTrue);
        expect(requestedBudgetPages2, List<int>.generate(10, (i) => i + 1));
        expect(ctrlTruncated.budgets, hasLength(1000));
        expect(ctrlTruncated.isBudgetsTruncated, isTrue);
        expect(ctrlTruncated.hasTruncatedData, isTrue);

        // 3) Page-2 500 failure surfaces error and never presents partial page 1 as complete
        final apiFailPage2 = _buildApi((request) async {
          if (request.url.path == '/api/v1/budgets') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            if (page == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': List<Map<String, dynamic>>.generate(
                  100,
                  (i) => _configuredBudgetStatusJson(
                    id: 'b-$i',
                    periodId: _kPeriodB,
                    categoryId: 'cat-$i',
                    budgetAmount: 100000,
                    actualExpense: 25000,
                    utilization: 0.25,
                  ),
                ),
              });
            }
            return _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_SERVER_ERROR',
              message: 'Budget page 2 failed',
            );
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });
        final ctrlFail = BudgetsController(api: apiFailPage2);
        addTearDown(ctrlFail.dispose);
        final okFail = await ctrlFail.loadBudgets();

        expect(okFail, isFalse);
        expect(ctrlFail.budgetsErrorMessage, isNotNull);
        expect(ctrlFail.budgets, isEmpty);
        expect(ctrlFail.isBudgetsTruncated, isFalse);
      });
    },
  );

  group(
    'BudgetsController 3-outcome contract, P1 disposal, and concurrency',
    () {
      test('confirmed mutation + follow-up GET /budgets 500 returns true with success message, needsRefresh, and refreshWarningMessage (no mutationErrorMessage)', () async {
        var budgetGetCount = 0;
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/budgets') {
            budgetGetCount += 1;
            if (budgetGetCount == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': <Map<String, dynamic>>[
                  _configuredBudgetStatusJson(
                    id: _kBudgetTotal,
                    periodId: _kPeriodB,
                    categoryId: null,
                    budgetAmount: 500000,
                    actualExpense: 200000,
                    utilization: 0.4,
                  ),
                ],
              });
            }
            return _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_SERVER_ERROR',
              message: 'Temporary reload failure',
            );
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/budgets') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': <String, dynamic>{
                'id': _kBudgetFood,
                'period_id': _kPeriodB,
                'category_id': _kCatFood,
                'budget_amount': 300000,
              },
            }, statusCode: 201);
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        final controller = BudgetsController(api: api);
        addTearDown(controller.dispose);
        await controller.loadInitial();
        expect(controller.budgets, hasLength(1));

        final result = await controller.createBudget(
          periodId: _kPeriodB,
          categoryId: _kCatFood,
          amountInput: '300000',
        );

        expect(result, isTrue);
        expect(controller.mutationSuccessMessage, isNotNull);
        expect(controller.needsRefresh, isTrue);
        expect(controller.refreshWarningMessage, contains('Muat Ulang'));
        expect(controller.mutationErrorMessage, isNull);
        expect(controller.isSubmitting, isFalse);
        // Zero optimistic local mutation fabricated
        expect(controller.budgets, hasLength(1));
        expect(controller.budgets.first.id, _kBudgetTotal);
      });

      test('P1 Case 3a: dispose while createBudget, updateBudget, and deleteBudget writes are pending -> confirmed 201/200/204 returns true with 0 follow-up GETs and 0 post-disposal notifications', () async {
        // Test all three write types
        for (final mode in const <String>['create', 'update', 'delete']) {
          final writeReached = Completer<void>();
          final writeResponse = Completer<http.Response>();
          var postDisposeBudgetGets = 0;
          var disposed = false;

          final api = _buildApi((request) async {
            if (request.url.path == '/api/v1/periods') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _defaultPeriodsJson(),
              });
            }
            if (request.url.path == '/api/v1/categories') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _defaultCategoriesJson(),
              });
            }
            if (request.method == 'GET' &&
                request.url.path == '/api/v1/budgets') {
              if (disposed) {
                postDisposeBudgetGets += 1;
              }
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': const <Object>[],
              });
            }
            writeReached.complete();
            return writeResponse.future;
          });

          final controller = BudgetsController(api: api);
          await controller.loadInitial();

          var postDisposeNotifications = 0;
          controller.addListener(() {
            if (disposed) {
              postDisposeNotifications += 1;
            }
          });

          final Future<bool> future = switch (mode) {
            'create' => controller.createBudget(
              periodId: _kPeriodB,
              categoryId: _kCatFood,
              amountInput: '300000',
            ),
            'update' => controller.updateBudget(
              budgetId: _kBudgetFood,
              periodId: _kPeriodB,
              categoryId: _kCatFood,
              amountInput: '350000',
            ),
            _ => controller.deleteBudget(_kBudgetFood),
          };

          await writeReached.future;
          final submittingBeforeDispose = controller.isSubmitting;
          final successBeforeDispose = controller.mutationSuccessMessage;
          disposed = true;
          controller.dispose();

          if (mode == 'delete') {
            writeResponse.complete(http.Response('', 204));
          } else {
            writeResponse.complete(
              _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': <String, dynamic>{
                  'id': _kBudgetFood,
                  'period_id': _kPeriodB,
                  'category_id': _kCatFood,
                  'budget_amount': mode == 'create' ? 300000 : 350000,
                },
              }, statusCode: mode == 'create' ? 201 : 200),
            );
          }

          final result = await future;
          expect(result, isTrue, reason: 'mode=$mode');
          expect(postDisposeBudgetGets, 0, reason: 'mode=$mode');
          expect(postDisposeNotifications, 0, reason: 'mode=$mode');
          // Zero post-disposal controller state mutations
          expect(controller.isSubmitting, submittingBeforeDispose);
          expect(controller.mutationSuccessMessage, successBeforeDispose);
        }
      });

      test('P1 Case 1 (disposed while pending): failed 500 and network error writes return false with 0 follow-up GETs and 0 post-disposal notifications', () async {
        for (final isNetworkError in const <bool>[false, true]) {
          final writeReached = Completer<void>();
          final writeResponse = Completer<http.Response>();
          var disposed = false;
          var postDisposeBudgetGets = 0;

          final api = _buildApi((request) async {
            if (request.url.path == '/api/v1/periods') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _defaultPeriodsJson(),
              });
            }
            if (request.url.path == '/api/v1/categories') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _defaultCategoriesJson(),
              });
            }
            if (request.method == 'GET' &&
                request.url.path == '/api/v1/budgets') {
              if (disposed) {
                postDisposeBudgetGets += 1;
              }
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': const <Object>[],
              });
            }
            writeReached.complete();
            return writeResponse.future;
          });

          final controller = BudgetsController(api: api);
          await controller.loadInitial();

          var postDisposeNotifications = 0;
          controller.addListener(() {
            if (disposed) {
              postDisposeNotifications += 1;
            }
          });

          final future = controller.createBudget(
            periodId: _kPeriodB,
            categoryId: _kCatFood,
            amountInput: '300000',
          );

          await writeReached.future;
          final errorBeforeDispose = controller.mutationErrorMessage;
          disposed = true;
          controller.dispose();

          if (isNetworkError) {
            writeResponse.completeError(http.ClientException('Socket closed'));
          } else {
            writeResponse.complete(
              _errorResponse(
                statusCode: 500,
                errorCode: 'INTERNAL_SERVER_ERROR',
                message: 'Server error',
              ),
            );
          }

          final result = await future;
          expect(result, isFalse, reason: 'isNetworkError=$isNetworkError');
          expect(postDisposeBudgetGets, 0);
          expect(postDisposeNotifications, 0);
          expect(controller.mutationErrorMessage, errorBeforeDispose);
        }
      });

      test('P1 Case 3b: dispose during follow-up GET /budgets reload after confirmed write returns true with 0 post-disposal notifications (both 200 and 500 reload)', () async {
        for (final reloadFails in const <bool>[false, true]) {
          final reloadReached = Completer<void>();
          final reloadResponse = Completer<http.Response>();
          var budgetGetCount = 0;
          var disposed = false;

          final api = _buildApi((request) async {
            if (request.url.path == '/api/v1/periods') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _defaultPeriodsJson(),
              });
            }
            if (request.url.path == '/api/v1/categories') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _defaultCategoriesJson(),
              });
            }
            if (request.method == 'GET' &&
                request.url.path == '/api/v1/budgets') {
              budgetGetCount += 1;
              if (budgetGetCount == 1) {
                return _jsonResponse(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': const <Object>[],
                });
              }
              reloadReached.complete();
              return reloadResponse.future;
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': <String, dynamic>{
                'id': _kBudgetFood,
                'period_id': _kPeriodB,
                'category_id': _kCatFood,
                'budget_amount': 300000,
              },
            }, statusCode: 201);
          });

          final controller = BudgetsController(api: api);
          await controller.loadInitial();

          var postDisposeNotifications = 0;
          controller.addListener(() {
            if (disposed) {
              postDisposeNotifications += 1;
            }
          });

          final future = controller.createBudget(
            periodId: _kPeriodB,
            categoryId: _kCatFood,
            amountInput: '300000',
          );

          await reloadReached.future;
          final budgetsBeforeDispose = controller.budgets;
          final needsRefreshBeforeDispose = controller.needsRefresh;
          disposed = true;
          controller.dispose();

          if (reloadFails) {
            reloadResponse.complete(
              _errorResponse(
                statusCode: 500,
                errorCode: 'INTERNAL_SERVER_ERROR',
                message: 'Reload failed after dispose',
              ),
            );
          } else {
            reloadResponse.complete(
              _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': <Map<String, dynamic>>[
                  _configuredBudgetStatusJson(
                    id: _kBudgetFood,
                    periodId: _kPeriodB,
                    categoryId: _kCatFood,
                    budgetAmount: 300000,
                    actualExpense: 0,
                    utilization: 0.0,
                  ),
                ],
              }),
            );
          }

          final result = await future;
          expect(result, isTrue, reason: 'reloadFails=$reloadFails');
          expect(postDisposeNotifications, 0);
          expect(controller.budgets, same(budgetsBeforeDispose));
          expect(controller.needsRefresh, needsRefreshBeforeDispose);
        }
      });

      test('period filter switch race discards stale data and stale 500 errors from superseded requests', () async {
        final periodADataCompleter = Completer<http.Response>();
        final periodAErrorCompleter = Completer<http.Response>();
        var periodACalls = 0;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.url.path == '/api/v1/budgets') {
            final periodId = request.url.queryParameters['period_id'];
            if (periodId == _kPeriodA) {
              periodACalls += 1;
              return periodACalls == 1
                  ? periodADataCompleter.future
                  : periodAErrorCompleter.future;
            }
            if (periodId == _kPeriodB) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': <Map<String, dynamic>>[
                  _configuredBudgetStatusJson(
                    id: _kBudgetFood,
                    periodId: _kPeriodB,
                    categoryId: _kCatFood,
                    budgetAmount: 400000,
                    actualExpense: 100000,
                    utilization: 0.25,
                  ),
                ],
              });
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        final controller = BudgetsController(api: api);
        addTearDown(controller.dispose);

        // Stale data race
        final slowPeriodAData = controller.selectPeriodFilter(_kPeriodA);
        final fastPeriodB1 = controller.selectPeriodFilter(_kPeriodB);
        await fastPeriodB1;
        expect(controller.budgets, hasLength(1));
        expect(controller.budgets.first.periodId, _kPeriodB);

        periodADataCompleter.complete(
          _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _configuredBudgetStatusJson(
                id: _kBudgetTotal,
                periodId: _kPeriodA,
                categoryId: null,
                budgetAmount: 999999,
                actualExpense: 500000,
                utilization: 0.5,
              ),
            ],
          }),
        );
        await slowPeriodAData;

        expect(controller.selectedPeriodId, _kPeriodB);
        expect(controller.budgets.first.id, _kBudgetFood);
        expect(controller.budgetsErrorMessage, isNull);

        // Stale 500 error race
        final slowPeriodAError = controller.selectPeriodFilter(_kPeriodA);
        final fastPeriodB2 = controller.selectPeriodFilter(_kPeriodB);
        await fastPeriodB2;

        periodAErrorCompleter.complete(
          _errorResponse(
            statusCode: 500,
            errorCode: 'INTERNAL_SERVER_ERROR',
            message: 'Stale Period A failure',
          ),
        );
        await slowPeriodAError;

        expect(controller.selectedPeriodId, _kPeriodB);
        expect(controller.budgets.first.id, _kBudgetFood);
        expect(controller.budgetsErrorMessage, isNull);
      });

      test('deterministic single-flight guard blocks overlapping mutations using Completer synchronization', () async {
        final firstRequestReachedTransport = Completer<void>();
        final firstRequestResponse = Completer<http.Response>();
        var postCalls = 0;
        var deleteCalls = 0;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/budgets') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/budgets') {
            postCalls += 1;
            if (!firstRequestReachedTransport.isCompleted) {
              firstRequestReachedTransport.complete();
            }
            return firstRequestResponse.future;
          }
          if (request.method == 'DELETE') {
            deleteCalls += 1;
            return http.Response('', 204);
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        final controller = BudgetsController(api: api);
        addTearDown(controller.dispose);
        await controller.loadInitial();

        final firstFuture = controller.createBudget(
          periodId: _kPeriodB,
          categoryId: _kCatFood,
          amountInput: '300000',
        );
        await firstRequestReachedTransport.future;

        expect(controller.isSubmitting, isTrue);
        final secondCreate = await controller.createBudget(
          periodId: _kPeriodB,
          categoryId: _kCatTransport,
          amountInput: '200000',
        );
        final concurrentDelete = await controller.deleteBudget(_kBudgetTotal);

        expect(secondCreate, isFalse);
        expect(concurrentDelete, isFalse);
        expect(postCalls, 1);
        expect(deleteCalls, 0);

        firstRequestResponse.complete(
          _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': <String, dynamic>{
              'id': _kBudgetFood,
              'period_id': _kPeriodB,
              'category_id': _kCatFood,
              'budget_amount': 300000,
            },
          }, statusCode: 201),
        );

        expect(await firstFuture, isTrue);
        expect(controller.isSubmitting, isFalse);
        expect(postCalls, 1);
        expect(deleteCalls, 0);
      });
    },
  );

  group('BudgetsPage widget and responsive tests', () {
    testWidgets(
      'renders configured and unconfigured budgets verbatim without division-by-zero and opens prefilled configure dialog',
      (WidgetTester tester) async {
        Map<String, dynamic>? createdPayload;
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/budgets') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _configuredBudgetStatusJson(
                  id: _kBudgetTotal,
                  periodId: _kPeriodB,
                  categoryId: null,
                  budgetAmount: 500000,
                  actualExpense: 375000,
                  utilization: 0.75,
                ),
                _configuredBudgetStatusJson(
                  id: _kBudgetFood,
                  periodId: _kPeriodB,
                  categoryId: _kCatFood,
                  budgetAmount: 200000,
                  actualExpense: 250000,
                  utilization: 1.25,
                ),
                _unconfiguredBudgetStatusJson(
                  periodId: _kPeriodB,
                  categoryId: _kCatTransport,
                  actualExpense: 75000,
                ),
              ],
            });
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/budgets') {
            createdPayload = jsonDecode(request.body) as Map<String, dynamic>;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': <String, dynamic>{
                'id': '44444444-4444-4444-8444-444444444449',
                'period_id': createdPayload!['period_id'],
                'category_id': createdPayload!['category_id'],
                'budget_amount': createdPayload!['budget_amount'],
              },
            }, statusCode: 201);
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: BudgetsPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Total Periode'), findsOneWidget);
        expect(find.text('75%'), findsOneWidget);
        expect(find.text('Rp375.000 dari Rp500.000'), findsOneWidget);

        expect(find.text('Makan & Minum'), findsOneWidget);
        expect(find.text('125%'), findsOneWidget);
        expect(find.text('Rp250.000 dari Rp200.000'), findsOneWidget);

        expect(find.text('Transportasi'), findsOneWidget);
        expect(find.text('Anggaran belum diatur'), findsOneWidget);
        expect(find.text('Pengeluaran aktual: Rp75.000'), findsOneWidget);

        // Tap "Atur Anggaran" on unconfigured Transportasi card
        final configureBtn = find.byKey(
          const Key('budget_configure_${_kPeriodB}_$_kCatTransport'),
        );
        await tester.ensureVisible(configureBtn);
        await tester.tap(configureBtn);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('budget_dialog_amount')),
          '150000',
        );
        await tester.tap(find.byKey(const Key('budget_dialog_save')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(createdPayload, <String, dynamic>{
          'period_id': _kPeriodB,
          'category_id': _kCatTransport,
          'budget_amount': 150000,
        });
      },
    );

    testWidgets(
      'new budget dialog prefills default active period and Total Periode, submits exact POST payload, and closes without disposed-controller exception',
      (WidgetTester tester) async {
        Map<String, dynamic>? createdPayload;
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/budgets') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/budgets') {
            createdPayload = jsonDecode(request.body) as Map<String, dynamic>;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': <String, dynamic>{
                'id': _kBudgetTotal,
                'period_id': createdPayload!['period_id'],
                'category_id': createdPayload!['category_id'],
                'budget_amount': createdPayload!['budget_amount'],
              },
            }, statusCode: 201);
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: BudgetsPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('budgets_add_button')));
        await tester.pumpAndSettle();

        final periodDropdown = tester.widget<DropdownButton<String>>(
          find.descendant(
            of: find.byKey(const Key('budget_dialog_period')),
            matching: find.byType(DropdownButton<String>),
          ),
        );
        final categoryDropdown = tester.widget<DropdownButton<String?>>(
          find.descendant(
            of: find.byKey(const Key('budget_dialog_category')),
            matching: find.byType(DropdownButton<String?>),
          ),
        );
        final amountField = tester.widget<TextField>(
          find.byKey(const Key('budget_dialog_amount')),
        );
        expect(periodDropdown.value, _kPeriodB);
        expect(categoryDropdown.value, isNull);
        expect(amountField.controller?.text, isEmpty);

        await tester.enterText(
          find.byKey(const Key('budget_dialog_amount')),
          '450000',
        );
        await tester.tap(find.byKey(const Key('budget_dialog_save')));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(createdPayload, <String, dynamic>{
          'period_id': _kPeriodB,
          'category_id': null,
          'budget_amount': 450000,
        });
      },
    );

    testWidgets(
      'edit budget dialog prefills existing period, category, and amount, submits exact PUT payload, and closes without disposed-controller exception',
      (WidgetTester tester) async {
        Map<String, dynamic>? updatedPayload;
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/budgets') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _configuredBudgetStatusJson(
                  id: _kBudgetFood,
                  periodId: _kPeriodB,
                  categoryId: _kCatFood,
                  budgetAmount: 200000,
                  actualExpense: 120000,
                  utilization: 0.6,
                ),
              ],
            });
          }
          if (request.method == 'PUT' &&
              request.url.path == '/api/v1/budgets/$_kBudgetFood') {
            updatedPayload = jsonDecode(request.body) as Map<String, dynamic>;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Updated',
              'data': <String, dynamic>{
                'id': _kBudgetFood,
                'period_id': updatedPayload!['period_id'],
                'category_id': updatedPayload!['category_id'],
                'budget_amount': updatedPayload!['budget_amount'],
              },
            });
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: BudgetsPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        final editBtn = find.byKey(const Key('budget_edit_$_kBudgetFood'));
        await tester.ensureVisible(editBtn);
        await tester.tap(editBtn);
        await tester.pumpAndSettle();

        expect(find.text('Edit Anggaran'), findsOneWidget);
        final periodDropdown = tester.widget<DropdownButton<String>>(
          find.descendant(
            of: find.byKey(const Key('budget_dialog_period')),
            matching: find.byType(DropdownButton<String>),
          ),
        );
        final categoryDropdown = tester.widget<DropdownButton<String?>>(
          find.descendant(
            of: find.byKey(const Key('budget_dialog_category')),
            matching: find.byType(DropdownButton<String?>),
          ),
        );
        final amountField = tester.widget<TextField>(
          find.byKey(const Key('budget_dialog_amount')),
        );
        expect(periodDropdown.value, _kPeriodB);
        expect(categoryDropdown.value, _kCatFood);
        expect(amountField.controller?.text, '200000');

        await tester.enterText(
          find.byKey(const Key('budget_dialog_amount')),
          '275000',
        );
        await tester.tap(find.byKey(const Key('budget_dialog_save')));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(updatedPayload, <String, dynamic>{
          'period_id': _kPeriodB,
          'category_id': _kCatFood,
          'budget_amount': 275000,
        });
      },
    );

    testWidgets(
      'cancelling budget dialog after entering amount closes cleanly without mutation or disposed-controller exception',
      (WidgetTester tester) async {
        var mutationCalls = 0;
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/budgets') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          mutationCalls += 1;
          return _errorResponse(
            statusCode: 500,
            errorCode: 'UNEXPECTED',
            message: 'Should not mutate on cancel',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: BudgetsPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('budgets_add_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('budget_dialog_amount')),
          '999000',
        );
        await tester.tap(find.byKey(const Key('budget_dialog_cancel')));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.byKey(const Key('budget_dialog_amount')), findsNothing);
        expect(mutationCalls, 0);
      },
    );

    testWidgets(
      'renders 0-period empty state and triggers settings navigation CTA',
      (WidgetTester tester) async {
        var navigatedToSettings = false;
        final api = _buildApi((request) async {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: BudgetsPage(
                api: api,
                onNavigateToSettings: () => navigatedToSettings = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('budgets_empty_period')), findsOneWidget);
        final goSettingsBtn = find.byKey(
          const Key('budgets_go_settings_button'),
        );
        expect(goSettingsBtn, findsOneWidget);
        expect(
          tester.getSize(goSettingsBtn).height,
          greaterThanOrEqualTo(44.0),
        );

        await tester.tap(goSettingsBtn);
        await tester.pumpAndSettle();
        expect(navigatedToSettings, isTrue);
      },
    );

    testWidgets(
      'injected controller initializes once across parent rebuilds and is not disposed on unmount',
      (WidgetTester tester) async {
        var periodCalls = 0;
        var budgetCalls = 0;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            periodCalls += 1;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.url.path == '/api/v1/budgets') {
            budgetCalls += 1;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        final controller = BudgetsController(api: api);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: BudgetsPage(api: api, controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(periodCalls, 1);
        expect(budgetCalls, 1);

        // Parent rebuild with same controller must not re-initialize
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              appBar: AppBar(title: const Text('Rebuild')),
              body: BudgetsPage(api: api, controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(periodCalls, 1);
        expect(budgetCalls, 1);

        // Unmount BudgetsPage: externally injected controller must stay alive
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: const Scaffold(body: SizedBox.shrink()),
          ),
        );
        await tester.pumpAndSettle();

        var notifiedAfterUnmount = false;
        controller.addListener(() => notifiedAfterUnmount = true);
        await controller.refresh();
        expect(notifiedAfterUnmount, isTrue);
        expect(periodCalls, 2);
      },
    );

    testWidgets(
      'renders cleanly at 320x640 narrow viewport with 60+ char period and category names, >=44dp targets, and untruncated Rupiah',
      (WidgetTester tester) async {
        const longPeriodName =
            'Periode Keuangan Semester Ganjil Tahun Akademik 2026/2027 — Utama';
        const longCategoryName =
            'Kategori Pengeluaran Konsumsi Harian, Kopi, dan Kebutuhan Kampus Rutin';
        expect(longPeriodName.length, greaterThanOrEqualTo(60));
        expect(longCategoryName.length, greaterThanOrEqualTo(60));

        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _periodJson(id: _kPeriodB, name: longPeriodName),
              ],
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _categoryJson(id: _kCatFood, name: longCategoryName),
                _categoryJson(id: _kCatTransport, name: 'Transportasi Harian'),
              ],
            });
          }
          if (request.url.path == '/api/v1/budgets') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _configuredBudgetStatusJson(
                  id: _kBudgetFood,
                  periodId: _kPeriodB,
                  categoryId: _kCatFood,
                  budgetAmount: 1250000,
                  actualExpense: 500000,
                  utilization: 0.4,
                ),
                _unconfiguredBudgetStatusJson(
                  periodId: _kPeriodB,
                  categoryId: _kCatTransport,
                  actualExpense: 175000,
                ),
              ],
            });
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: BudgetsPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Complete untruncated Rupiah amounts
        expect(find.text('Rp500.000 dari Rp1.250.000'), findsOneWidget);
        expect(find.text('Pengeluaran aktual: Rp175.000'), findsOneWidget);
        expect(find.text('Anggaran belum diatur'), findsOneWidget);

        // >= 44 dp interactive targets
        final refreshBtn = find.byKey(const Key('budgets_refresh_button'));
        final addBtn = find.byKey(const Key('budgets_add_button'));
        final filterDropdown = find.byKey(const Key('budgets_filter_period'));
        final editBtn = find.byKey(const Key('budget_edit_$_kBudgetFood'));
        final deleteBtn = find.byKey(const Key('budget_delete_$_kBudgetFood'));
        final configureBtn = find.byKey(
          const Key('budget_configure_${_kPeriodB}_$_kCatTransport'),
        );

        expect(tester.getSize(refreshBtn).height, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(refreshBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(addBtn).height, greaterThanOrEqualTo(48.0));
        expect(
          tester.getSize(filterDropdown).height,
          greaterThanOrEqualTo(44.0),
        );
        expect(tester.getSize(editBtn).height, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(editBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(deleteBtn).height, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(deleteBtn).width, greaterThanOrEqualTo(44.0));
        expect(tester.getSize(configureBtn).height, greaterThanOrEqualTo(44.0));

        // Open and close period filter dropdown with 60+ char period name
        await tester.ensureVisible(filterDropdown);
        await tester.tap(filterDropdown);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text(longPeriodName).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Open "Tambah Anggaran" dialog and exercise its long-label dropdowns at 320x640
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final dialogCatDropdown = find.byKey(
          const Key('budget_dialog_category'),
        );
        await tester.tap(dialogCatDropdown);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text(longCategoryName).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'marks exact 100% budget utilization as exceeded consistent with behavior_engine (>= 1.0)',
      (tester) async {
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultCategoriesJson(),
            });
          }
          if (request.url.path == '/api/v1/budgets') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _configuredBudgetStatusJson(
                  id: _kBudgetFood,
                  periodId: _kPeriodB,
                  categoryId: _kCatFood,
                  budgetAmount: 100000,
                  actualExpense: 100000,
                  utilization: 1.0,
                ),
              ],
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Object?>[],
          });
        });

        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: BudgetsPage(api: api))),
        );
        await tester.pumpAndSettle();

        expect(find.text('100%'), findsOneWidget);
        expect(
          find.text(
            'Pengeluaran telah melewati batas anggaran yang ditetapkan.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
