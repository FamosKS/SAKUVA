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
import 'package:sakuva/features/transactions/widgets/sakuva_transaction_date_filter.dart';

const String _kPeriodId = '22222222-2222-4222-8222-222222222222';
const String _kExpFoodId = '33333333-3333-4333-8333-333333333301';
const String _kIncAllowanceId = '33333333-3333-4333-8333-333333333311';

http.Response _json(Object body, {int statusCode = 200}) => http.Response(
  jsonEncode(body),
  statusCode,
  headers: const <String, String>{'content-type': 'application/json'},
);

class _DateFilterHarness {
  _DateFilterHarness() {
    api = SakuvaFinancialApi(
      SakuvaApiClient(
        config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
        tokenProvider: () => 'test-token',
        httpClient: MockClient(_handle),
      ),
    );
  }

  late final SakuvaFinancialApi api;
  final List<({String path, String? startDate, String? endDate})> listQueries =
      <({String path, String? startDate, String? endDate})>[];

  final List<Map<String, dynamic>> allExpenses = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'exp-dec-05',
      'period_id': _kPeriodId,
      'category_id': _kExpFoodId,
      'amount': 20000,
      'transaction_date': '2026-12-05',
      'note': 'Exp 05 Des',
      'entry_mode': 'QUICK_ADD',
      'created_at': '2026-12-05T05:00:00Z',
    },
    <String, dynamic>{
      'id': 'exp-dec-10',
      'period_id': _kPeriodId,
      'category_id': _kExpFoodId,
      'amount': 35000,
      'transaction_date': '2026-12-10',
      'note': 'Exp 10 Des',
      'entry_mode': 'QUICK_ADD',
      'created_at': '2026-12-10T05:00:00Z',
    },
    <String, dynamic>{
      'id': 'exp-dec-14',
      'period_id': _kPeriodId,
      'category_id': _kExpFoodId,
      'amount': 15000,
      'transaction_date': '2026-12-14',
      'note': 'Exp 14 Des',
      'entry_mode': 'QUICK_ADD',
      'created_at': '2026-12-14T05:00:00Z',
    },
  ];

  final List<Map<String, dynamic>> allIncomes = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'inc-dec-01',
      'period_id': _kPeriodId,
      'category_id': _kIncAllowanceId,
      'amount': 500000,
      'transaction_date': '2026-12-01',
      'note': 'Inc 01 Des',
      'created_at': '2026-12-01T05:00:00Z',
    },
    <String, dynamic>{
      'id': 'inc-dec-10',
      'period_id': _kPeriodId,
      'category_id': _kIncAllowanceId,
      'amount': 250000,
      'transaction_date': '2026-12-10',
      'note': 'Inc 10 Des',
      'created_at': '2026-12-10T05:00:00Z',
    },
    <String, dynamic>{
      'id': 'inc-dec-14',
      'period_id': _kPeriodId,
      'category_id': _kIncAllowanceId,
      'amount': 100000,
      'transaction_date': '2026-12-14',
      'note': 'Inc 14 Des',
      'created_at': '2026-12-14T05:00:00Z',
    },
  ];

  List<Map<String, dynamic>> _filterInclusive(
    List<Map<String, dynamic>> items,
    String? startDate,
    String? endDate,
  ) {
    return items.where((item) {
      final date = item['transaction_date'] as String;
      if (startDate != null && date.compareTo(startDate) < 0) {
        return false;
      }
      if (endDate != null && date.compareTo(endDate) > 0) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<http.Response> _handle(http.Request request) async {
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
    if (request.url.path == '/api/v1/categories') {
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
          <String, dynamic>{
            'id': _kIncAllowanceId,
            'name': 'Uang Saku',
            'transaction_type': 'INCOME',
            'is_active': true,
          },
        ],
      });
    }
    if (request.url.path == '/api/v1/expenses') {
      final start = request.url.queryParameters['start_date'];
      final end = request.url.queryParameters['end_date'];
      listQueries.add((path: request.url.path, startDate: start, endDate: end));
      return _json(<String, dynamic>{
        'success': true,
        'message': 'OK',
        'data': _filterInclusive(allExpenses, start, end),
      });
    }
    if (request.url.path == '/api/v1/incomes') {
      final start = request.url.queryParameters['start_date'];
      final end = request.url.queryParameters['end_date'];
      listQueries.add((path: request.url.path, startDate: start, endDate: end));
      return _json(<String, dynamic>{
        'success': true,
        'message': 'OK',
        'data': _filterInclusive(allIncomes, start, end),
      });
    }
    return _json(<String, dynamic>{
      'success': true,
      'message': 'OK',
      'data': const <Object>[],
    });
  }
}

void main() {
  group('Indonesian date formatting & quick-range resolution', () {
    test('formats dates using Indonesian short month names (dd MMM yyyy)', () {
      expect(formatIndonesianDate(DateTime.utc(2026, 5, 3)), '03 Mei 2026');
      expect(formatIndonesianDate(DateTime.utc(2026, 8, 17)), '17 Agu 2026');
      expect(formatIndonesianDate(DateTime.utc(2026, 10, 1)), '01 Okt 2026');
      expect(formatIndonesianDate(DateTime.utc(2026, 12, 14)), '14 Des 2026');
      expect(formatIsoToIndonesianDate('2026-12-08'), '08 Des 2026');
      expect(formatIsoToIndonesianDate('invalid'), isNull);
    });

    test('computes inclusive quick date ranges relative to Jakarta today', () {
      expect(
        resolveQuickDateRange(TransactionQuickDatePreset.today, '2026-12-14'),
        (startDate: '2026-12-14', endDate: '2026-12-14'),
      );
      expect(
        resolveQuickDateRange(
          TransactionQuickDatePreset.last7Days,
          '2026-12-14',
        ),
        (startDate: '2026-12-08', endDate: '2026-12-14'),
      );
      expect(
        resolveQuickDateRange(
          TransactionQuickDatePreset.thisMonth,
          '2026-12-14',
        ),
        (startDate: '2026-12-01', endDate: '2026-12-31'),
      );
      expect(
        resolveQuickDateRange(
          TransactionQuickDatePreset.thisMonth,
          '2028-02-10',
        ),
        (startDate: '2028-02-01', endDate: '2028-02-29'),
      );
    });
  });

  group('TransactionsPage shared date-filter UX', () {
    testWidgets(
      'quick filters (Today, Last 7 Days, This Month), inclusive income/expense filtering, invalid range rejection, and Reset work consistently',
      (WidgetTester tester) async {
        final harness = _DateFilterHarness();
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TransactionsPage(
                api: harness.api,
                now: () => DateTime.utc(2026, 12, 14, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initial load shows all 3 expenses.
        expect(find.text('Exp 05 Des'), findsOneWidget);
        expect(find.text('Exp 10 Des'), findsOneWidget);
        expect(find.text('Exp 14 Des'), findsOneWidget);

        // 1. Quick filter: Hari Ini (2026-12-14..2026-12-14)
        harness.listQueries.clear();
        await tester.tap(
          find.byKey(const Key('transactions_quick_filter_today')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Rentang aktif: 14 Des 2026'), findsOneWidget);
        expect(
          harness.listQueries,
          containsAll(<({String path, String? startDate, String? endDate})>[
            (
              path: '/api/v1/expenses',
              startDate: '2026-12-14',
              endDate: '2026-12-14',
            ),
            (
              path: '/api/v1/incomes',
              startDate: '2026-12-14',
              endDate: '2026-12-14',
            ),
          ]),
        );
        expect(find.text('Exp 14 Des'), findsOneWidget);
        expect(find.text('Exp 10 Des'), findsNothing);
        expect(find.text('Exp 05 Des'), findsNothing);

        // Switch to Pemasukan tab -> same inclusive Today filter applies consistently!
        await tester.tap(find.text('Pemasukan').last);
        await tester.pumpAndSettle();
        expect(find.text('Inc 14 Des'), findsOneWidget);
        expect(find.text('Inc 10 Des'), findsNothing);
        expect(find.text('Inc 01 Des'), findsNothing);

        // 2. Quick filter: 7 Hari Terakhir (2026-12-08..2026-12-14)
        harness.listQueries.clear();
        await tester.tap(
          find.byKey(const Key('transactions_quick_filter_last7')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Rentang aktif: 08 Des 2026 – 14 Des 2026'),
          findsOneWidget,
        );
        expect(find.text('Inc 14 Des'), findsOneWidget);
        expect(find.text('Inc 10 Des'), findsOneWidget);
        expect(find.text('Inc 01 Des'), findsNothing);

        // 3. Quick filter: Bulan Ini (2026-12-01..2026-12-31)
        await tester.tap(
          find.byKey(const Key('transactions_quick_filter_month')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Rentang aktif: 01 Des 2026 – 31 Des 2026'),
          findsOneWidget,
        );
        expect(find.text('Inc 01 Des'), findsOneWidget);
        expect(find.text('Inc 10 Des'), findsOneWidget);
        expect(find.text('Inc 14 Des'), findsOneWidget);

        // 4. Manual entry with invalid range (start > end) -> inline error, 0 HTTP calls, data preserved.
        harness.listQueries.clear();
        await tester.enterText(
          find.byKey(const Key('transactions_filter_start')),
          '2026-12-20',
        );
        await tester.enterText(
          find.byKey(const Key('transactions_filter_end')),
          '2026-12-10',
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('transactions_filter_validation_error')),
          findsOneWidget,
        );
        await tester.ensureVisible(
          find.byKey(const Key('transactions_filter_apply')),
        );
        await tester.tap(find.byKey(const Key('transactions_filter_apply')));
        await tester.pumpAndSettle();
        expect(harness.listQueries, isEmpty);
        expect(find.text('Inc 01 Des'), findsOneWidget);

        // 5. Reset clears filter and reloads full lists.
        await tester.ensureVisible(
          find.byKey(const Key('transactions_filter_reset')),
        );
        await tester.tap(find.byKey(const Key('transactions_filter_reset')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('transactions_filter_validation_error')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('transactions_filter_formatted_range')),
          findsNothing,
        );
        expect(
          harness.listQueries,
          containsAll(<({String path, String? startDate, String? endDate})>[
            (path: '/api/v1/expenses', startDate: null, endDate: null),
            (path: '/api/v1/incomes', startDate: null, endDate: null),
          ]),
        );
      },
    );

    testWidgets(
      'supports calendar date selection (showDatePicker) and custom date range picker (showDateRangePicker) cleanly',
      (WidgetTester tester) async {
        final harness = _DateFilterHarness();
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TransactionsPage(
                api: harness.api,
                now: () => DateTime.utc(2026, 12, 14, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Select start date (5 Des 2026) via native calendar picker.
        await tester.ensureVisible(
          find.byKey(const Key('transactions_filter_start_calendar')),
        );
        await tester.tap(
          find.byKey(const Key('transactions_filter_start_calendar')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('5').first);
        await tester.tap(find.text('Pilih'));
        await tester.pumpAndSettle();

        final startField = tester.widget<TextField>(
          find.byKey(const Key('transactions_filter_start')),
        );
        expect(startField.controller?.text, '2026-12-05');
        expect(find.text('Rentang aktif: Mulai 05 Des 2026'), findsOneWidget);

        // 2. Select end date (10 Des 2026) via native calendar picker and apply inclusive filter.
        await tester.ensureVisible(
          find.byKey(const Key('transactions_filter_end_calendar')),
        );
        await tester.tap(
          find.byKey(const Key('transactions_filter_end_calendar')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('10').first);
        await tester.tap(find.text('Pilih'));
        await tester.pumpAndSettle();

        expect(
          find.text('Rentang aktif: 05 Des 2026 – 10 Des 2026'),
          findsOneWidget,
        );
        harness.listQueries.clear();
        await tester.ensureVisible(
          find.byKey(const Key('transactions_filter_apply')),
        );
        await tester.tap(find.byKey(const Key('transactions_filter_apply')));
        await tester.pumpAndSettle();

        // Inclusive bounds: 05 Des and 10 Des included; 14 Des excluded.
        expect(find.text('Exp 05 Des'), findsOneWidget);
        expect(find.text('Exp 10 Des'), findsOneWidget);
        expect(find.text('Exp 14 Des'), findsNothing);

        // 3. Open Custom Date Range picker and confirm range.
        await tester.ensureVisible(
          find.byKey(const Key('transactions_quick_filter_custom')),
        );
        await tester.tap(
          find.byKey(const Key('transactions_quick_filter_custom')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pilih Rentang Tanggal'), findsOneWidget);
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text('Rentang aktif: 05 Des 2026 – 10 Des 2026'),
          findsOneWidget,
        );
      },
    );
  });
}
