import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/features/dashboard/dashboard_controller.dart';
import 'package:sakuva/features/dashboard/dashboard_page.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';

const String _kPeriodA = '22222222-2222-4222-8222-222222222221';
const String _kPeriodB = '22222222-2222-4222-8222-222222222222';
const String _kCatFood = '33333333-3333-4333-8333-333333333331';
const String _kCatTransport = '33333333-3333-4333-8333-333333333332';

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

List<Map<String, dynamic>> _periodsJson() {
  return <Map<String, dynamic>>[
    <String, dynamic>{
      'id': _kPeriodA,
      'name': 'Oktober 2026',
      'start_date': '2026-10-01',
      'end_date': '2026-10-31',
      'opening_balance': 400000,
      'status': 'CLOSED',
    },
    <String, dynamic>{
      'id': _kPeriodB,
      'name': 'November 2026',
      'start_date': '2026-11-01',
      'end_date': '2026-11-30',
      'opening_balance': 500000,
      'status': 'ACTIVE',
    },
  ];
}

List<Map<String, dynamic>> _categoriesJson() {
  return <Map<String, dynamic>>[
    <String, dynamic>{
      'id': _kCatFood,
      'name': 'Makan & Minum',
      'transaction_type': 'EXPENSE',
      'is_active': true,
    },
    <String, dynamic>{
      'id': _kCatTransport,
      'name': 'Transportasi',
      'transaction_type': 'EXPENSE',
      'is_active': true,
    },
  ];
}

Map<String, dynamic> _summaryJson({
  String? periodId = _kPeriodB,
  int? openingBalance = 500000,
  int totalIncome = 150000,
  int totalExpense = 200000,
  int availableBalance = 450000,
  String trackingStatus = 'COMPLETE',
  List<Map<String, dynamic>>? budgetStatus,
}) {
  return <String, dynamic>{
    'period_id': periodId,
    'opening_balance': openingBalance,
    'total_income': totalIncome,
    'total_expense': totalExpense,
    'available_balance': availableBalance,
    'budget_status': budgetStatus ?? const <Map<String, dynamic>>[],
    'tracking_status': trackingStatus,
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
  group('DashboardController unit tests', () {
    test('period switch race discards stale data and stale 500 errors from superseded requests', () async {
      final periodASummaryCompleter = Completer<http.Response>();
      final periodAErrorCompleter = Completer<http.Response>();
      var periodACalls = 0;

      final api = _buildApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _periodsJson(),
          });
        }
        if (request.url.path == '/api/v1/categories') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _categoriesJson(),
          });
        }
        if (request.url.path == '/api/v1/dashboard/summary') {
          final periodId = request.url.queryParameters['period_id'];
          if (periodId == _kPeriodA) {
            periodACalls += 1;
            return periodACalls == 1
                ? periodASummaryCompleter.future
                : periodAErrorCompleter.future;
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _summaryJson(periodId: _kPeriodB, availableBalance: 250000),
          });
        }
        if (request.url.path == '/api/v1/dashboard/categories' ||
            request.url.path == '/api/v1/dashboard/trends') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final controller = DashboardController(api: api);
      addTearDown(controller.dispose);

      // 1. Superseded stale data must be discarded.
      final slowA = controller.load(periodId: _kPeriodA);
      await controller.selectPeriod(_kPeriodB);
      expect(controller.summary?.periodId, _kPeriodB);
      expect(controller.summary?.availableBalance, 250000);

      periodASummaryCompleter.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': _summaryJson(periodId: _kPeriodA, availableBalance: 999999),
        }),
      );
      await slowA;

      expect(controller.summary?.periodId, _kPeriodB);
      expect(controller.summary?.availableBalance, 250000);
      expect(controller.selectedPeriodId, _kPeriodB);
      expect(controller.isLoading, isFalse);

      // 2. Superseded stale 500 error must never overwrite valid Period B state.
      final slowErrorA = controller.load(periodId: _kPeriodA);
      await controller.selectPeriod(_kPeriodB);
      expect(controller.errorMessage, isNull);

      periodAErrorCompleter.complete(
        _errorResponse(
          statusCode: 500,
          errorCode: 'INTERNAL_ERROR',
          message: 'Stale period error',
        ),
      );
      await slowErrorA;

      expect(controller.errorMessage, isNull);
      expect(controller.summary?.periodId, _kPeriodB);
      expect(controller.isLoading, isFalse);
    });

    test('disposal during in-flight load does not mutate state or notify listeners', () async {
      final summaryCompleter = Completer<http.Response>();

      final api = _buildApi((request) async {
        if (request.url.path == '/api/v1/dashboard/summary') {
          return summaryCompleter.future;
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': const <Object>[],
        });
      });

      final controller = DashboardController(api: api);
      var notificationsAfterDispose = 0;
      var disposed = false;
      controller.addListener(() {
        if (disposed) {
          notificationsAfterDispose += 1;
        }
      });

      final loadFuture = controller.load();
      disposed = true;
      controller.dispose();

      summaryCompleter.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': _summaryJson(),
        }),
      );
      await loadFuture;

      expect(notificationsAfterDispose, 0);
      expect(controller.summary, isNull);
    });
  });

  group('DashboardPage widget tests', () {
    testWidgets(
      'renders Dashboard SAKUVA, Data aktual, backend KPIs verbatim, Safe-to-Spend placeholder, and configured/unconfigured budgets safely',
      (WidgetTester tester) async {
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _periodsJson(),
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _categoriesJson(),
            });
          }
          if (request.url.path == '/api/v1/dashboard/summary') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _summaryJson(
                budgetStatus: <Map<String, dynamic>>[
                  <String, dynamic>{
                    'id': '66666666-6666-4666-8666-666666666661',
                    'period_id': _kPeriodB,
                    'category_id': _kCatFood,
                    'configured': true,
                    'budget_amount': 300000,
                    'actual_expense': 150000,
                    'utilization': 0.5,
                  },
                  <String, dynamic>{
                    'id': null,
                    'period_id': _kPeriodB,
                    'category_id': _kCatTransport,
                    'configured': false,
                    'budget_amount': null,
                    'actual_expense': 75000,
                    'utilization': null,
                  },
                ],
              ),
            });
          }
          if (request.url.path == '/api/v1/dashboard/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                <String, dynamic>{
                  'category_id': _kCatFood,
                  'category_name': 'Makan & Minum',
                  'total_amount': 150000,
                },
              ],
            });
          }
          if (request.url.path == '/api/v1/dashboard/trends') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                <String, dynamic>{'date': '2026-11-24', 'total_expense': 50000},
              ],
            });
          }
          fail('Unexpected request: ${request.method} ${request.url}');
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: DashboardPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Dashboard SAKUVA'), findsOneWidget);
        expect(find.text('Data aktual'), findsOneWidget);
        expect(find.text('Rp450.000'), findsOneWidget);
        expect(find.text('Rp500.000'), findsOneWidget);
        expect(find.text('+Rp150.000'), findsOneWidget);
        expect(find.text('Rp200.000'), findsOneWidget);
        expect(find.text(kSafeToSpendUnavailableMessage), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
        expect(find.text('Rp150.000 dari Rp300.000'), findsOneWidget);
        expect(find.text('Anggaran belum diatur'), findsOneWidget);
        expect(find.text('Rp75.000'), findsOneWidget);
      },
    );

    testWidgets(
      'renders 0-period empty state when summary.periodId is null and periods is empty',
      (WidgetTester tester) async {
        var navigatedToOnboarding = false;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/dashboard/summary') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _summaryJson(
                periodId: null,
                openingBalance: null,
                totalIncome: 0,
                totalExpense: 0,
                availableBalance: 0,
                trackingStatus: 'UNKNOWN',
              ),
            });
          }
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
              body: DashboardPage(
                api: api,
                onNavigateToOnboarding: () {
                  navigatedToOnboarding = true;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('dashboard_empty_period')), findsOneWidget);
        expect(find.text('Belum Ada Periode Keuangan'), findsOneWidget);

        await tester.tap(find.byKey(const Key('dashboard_create_period_cta')));
        await tester.pumpAndSettle();
        expect(navigatedToOnboarding, isTrue);
      },
    );

    testWidgets(
      'Quick Add CTA meets 44dp touch target and navigates to /app/quick-add',
      (WidgetTester tester) async {
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/dashboard/summary') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _summaryJson(),
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });

        final router = GoRouter(
          initialLocation: '/app',
          routes: <RouteBase>[
            GoRoute(
              path: '/app',
              builder: (context, state) =>
                  Scaffold(body: DashboardPage(api: api)),
            ),
            GoRoute(
              path: '/app/quick-add',
              builder: (context, state) =>
                  const Scaffold(body: Text('Quick Add Target')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(theme: SakuvaTheme.light(), routerConfig: router),
        );
        await tester.pumpAndSettle();

        final ctaFinder = find.byKey(const Key('dashboard_quick_add_cta'));
        expect(ctaFinder, findsOneWidget);
        expect(tester.getSize(ctaFinder).height, greaterThanOrEqualTo(44.0));

        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();

        expect(find.text('Quick Add Target'), findsOneWidget);
      },
    );

    testWidgets(
      'injected DashboardController initializes at most once across parent rebuilds and is not disposed on unmount',
      (WidgetTester tester) async {
        var summaryFetchCount = 0;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/dashboard/summary') {
            summaryFetchCount += 1;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _summaryJson(),
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });

        final injected = DashboardController(api: api);
        final rebuildCounter = ValueNotifier<int>(0);
        addTearDown(() {
          rebuildCounter.dispose();
          injected.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: ValueListenableBuilder<int>(
              valueListenable: rebuildCounter,
              builder: (context, value, _) {
                return Scaffold(
                  body: DashboardPage(api: api, controller: injected),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(summaryFetchCount, 1);

        // Trigger parent rebuild: initial load must NOT re-fire.
        rebuildCounter.value = 1;
        await tester.pumpAndSettle();
        expect(summaryFetchCount, 1);

        // Unmount DashboardPage: injected controller must remain alive and usable.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        await injected.refresh();
        expect(summaryFetchCount, 2);
      },
    );

    testWidgets(
      'renders long period selector cleanly at 320x640 narrow viewport without overflow and meets 44dp target',
      (WidgetTester tester) async {
        const longPeriodName =
            'Periode Keuangan Semester Ganjil Tahun Akademik 2026/2027 — Utama';
        expect(longPeriodName.length, greaterThanOrEqualTo(60));

        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': _kPeriodB,
                  'name': longPeriodName,
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-30',
                  'opening_balance': 500000,
                  'status': 'ACTIVE',
                },
              ],
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _categoriesJson(),
            });
          }
          if (request.url.path == '/api/v1/dashboard/summary') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _summaryJson(periodId: _kPeriodB),
            });
          }
          if (request.url.path == '/api/v1/dashboard/trends') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                <String, dynamic>{'date': '2026-11-24', 'total_expense': 50000},
              ],
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        });

        final controller = DashboardController(api: api);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: DashboardPage(api: api, controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.text('Batas Aman Harian (Safe-to-Spend)'), findsOneWidget);
        expect(find.text('2026-11-24'), findsOneWidget);
        expect(find.text('Rp50.000'), findsOneWidget);

        final selectorFinder = find.byKey(
          const Key('dashboard_period_selector'),
        );
        expect(selectorFinder, findsOneWidget);
        expect(
          find.descendant(
            of: selectorFinder,
            matching: find.textContaining(longPeriodName),
          ),
          findsOneWidget,
        );
        expect(
          tester.getSize(selectorFinder).height,
          greaterThanOrEqualTo(44.0),
        );

        await tester.ensureVisible(selectorFinder);
        await tester.tap(selectorFinder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.textContaining(longPeriodName).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
