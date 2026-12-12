import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/financial/models/financial_models.dart';
import 'package:sakuva/features/what_if/what_if_controller.dart';
import 'package:sakuva/features/what_if/what_if_simulation_engine.dart';

SakuvaFinancialApi _buildApi(MockClientHandler handler) {
  final client = SakuvaApiClient(
    config: const ApiConfig(baseUrl: 'http://127.0.0.1:8000'),
    tokenProvider: () => 'test-token',
    httpClient: MockClient(handler),
  );
  return SakuvaFinancialApi(client);
}

http.Response _okJson(Object? data) {
  return http.Response(
    jsonEncode(<String, Object?>{
      'success': true,
      'message': 'ok',
      'data': data,
    }),
    200,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

Map<String, Object?> _periodJson() => <String, Object?>{
  'id': 'p-1',
  'name': 'Desember 2026',
  'start_date': '2026-11-18',
  'end_date': '2026-12-17',
  'opening_balance': 200000,
  'status': 'ACTIVE',
};

Map<String, Object?> _summaryJson({
  int availableBalance = 800000,
  String trackingStatus = 'COMPLETE',
}) => <String, Object?>{
  'period_id': 'p-1',
  'opening_balance': 200000,
  'total_income': 1500000,
  'total_expense': 900000,
  'available_balance': availableBalance,
  'budget_status': const <Object?>[],
  'tracking_status': trackingStatus,
};

void main() {
  test(
    'hydrates read-only actual snapshot and executes zero write requests',
    () async {
      final methods = <String>[];
      final api = _buildApi((request) async {
        methods.add(request.method);
        if (request.url.path == '/api/v1/periods') {
          return _okJson(<Object?>[_periodJson()]);
        }
        if (request.url.path == '/api/v1/dashboard/summary') {
          return _okJson(_summaryJson(availableBalance: 800000));
        }
        return http.Response('not found', 404);
      });

      final ctrl = WhatIfController(api: api);
      await ctrl.loadInitial();

      expect(methods, everyElement('GET'));
      expect(ctrl.actual.availability, ActualDataAvailability.loaded);
      expect(ctrl.canUseActualStartingBalance, isTrue);
      expect(ctrl.useActualBalanceAsStarting, isTrue);
      expect(ctrl.output.isValid, isTrue);
      expect(ctrl.output.result!.remainingBalance, 550000);
      expect(ctrl.output.result!.purchaseSharePct, 31);
      ctrl.dispose();
    },
  );

  test('E-01: HTTP 200 with UNKNOWN/INCOMPLETE disables useActualBalanceAsStarting', () async {
    for (final status in <String>['INCOMPLETE', 'UNKNOWN']) {
      final api = _buildApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          return _okJson(<Object?>[_periodJson()]);
        }
        return _okJson(
          _summaryJson(availableBalance: 900000, trackingStatus: status),
        );
      });

      final ctrl = WhatIfController(api: api);
      await ctrl.loadInitial();

      expect(ctrl.actual.availability, ActualDataAvailability.loaded);
      expect(ctrl.canUseActualStartingBalance, isFalse);
      expect(ctrl.useActualBalanceAsStarting, isFalse);

      // Attempting to turn on actual starting balance must stay disabled.
      ctrl.setUseActualBalance(true);
      expect(ctrl.useActualBalanceAsStarting, isFalse);
      expect(
        ctrl.output.provenance.startingBalanceProvenance,
        StartingBalanceProvenance.userAssumption,
      );
      expect(ctrl.output.result!.resolvedStartingBalance, 800000);
      ctrl.dispose();
    }
  });

  test('C-04: API failure sets apiUnavailable with null actual balance and manual fallback works', () async {
    final api = _buildApi(
      (request) async => http.Response('server error', 500),
    );

    final ctrl = WhatIfController(api: api);
    await ctrl.loadInitial();

    expect(ctrl.actual.availability, ActualDataAvailability.apiUnavailable);
    expect(ctrl.actual.availableBalance, isNull);
    expect(ctrl.canUseActualStartingBalance, isFalse);
    expect(ctrl.loadErrorMessage, isNotNull);
    expect(ctrl.output.isValid, isTrue);
    expect(
      ctrl.output.provenance.startingBalanceProvenance,
      StartingBalanceProvenance.userAssumption,
    );
    ctrl.dispose();
  });

  test('C-02 & E-02: reduction allocation toggle controls savings vs cashflow headroom without double counting', () async {
    final api = _buildApi((request) async => _okJson(const <Object?>[]));
    final ctrl = WhatIfController(api: api);
    await ctrl.loadInitial();

    ctrl.setMode(WhatIfMode.reduction);
    expect(ctrl.allocateReductionToSavings, isFalse);
    expect(ctrl.output.result!.totalExpenseReduction, 75000);
    expect(ctrl.output.result!.allocatedReductionToSavings, 0);
    expect(ctrl.output.result!.unallocatedExpenseReduction, 75000);
    expect(ctrl.output.result!.effectiveSavingsContribution, 150000);
    expect(ctrl.output.result!.periodsToTarget, 6);

    ctrl.setAllocateReductionToSavings(true);
    expect(ctrl.output.result!.allocatedReductionToSavings, 75000);
    expect(ctrl.output.result!.unallocatedExpenseReduction, 0);
    expect(ctrl.output.result!.effectiveSavingsContribution, 225000);
    expect(ctrl.output.result!.periodsToTarget, 4);
    expect(ctrl.output.result!.periodsSavedByReduction, 2);
    ctrl.dispose();
  });

  test(
    'validates invalid decimal/negative/empty Rupiah input cleanly',
    () async {
      final api = _buildApi((request) async => _okJson(const <Object?>[]));
      final ctrl = WhatIfController(api: api);
      await ctrl.loadInitial();

      ctrl.updateField('plannedPurchase', '12.5');
      expect(ctrl.output.isValid, isFalse);
      expect(ctrl.errorForField('plannedPurchase'), isNotNull);

      ctrl.updateField('plannedPurchase', '-5000');
      expect(ctrl.output.isValid, isFalse);

      ctrl.updateField('plannedPurchase', '250000');
      expect(ctrl.output.isValid, isTrue);
      expect(ctrl.errorForField('plannedPurchase'), isNull);
      ctrl.dispose();
    },
  );

  test('DAILY_SUMMARY retains summary-only read-only notice', () async {
    final api = _buildApi((request) async {
      if (request.url.path == '/api/v1/periods') {
        return _okJson(<Object?>[_periodJson()]);
      }
      return _okJson(
        _summaryJson(availableBalance: 750000, trackingStatus: 'DAILY_SUMMARY'),
      );
    });

    final ctrl = WhatIfController(api: api);
    await ctrl.loadInitial();

    expect(ctrl.actual.trackingStatus, TrackingStatus.dailySummary);
    expect(ctrl.output.provenance.summaryOnlyReadOnly, isTrue);
    expect(
      ctrl.output.notices.any(
        (n) => n.code == WhatIfNoticeCode.dailySummaryReadOnly,
      ),
      isTrue,
    );
    ctrl.dispose();
  });

  test('hydrates read-only category breakdown, computes before/after deltas, and avoids false deficit in reduction mode', () async {
    final api = _buildApi((request) async {
      if (request.url.path == '/api/v1/periods') {
        return _okJson(<Object?>[_periodJson()]);
      }
      if (request.url.path == '/api/v1/dashboard/summary') {
        return _okJson(
          _summaryJson(availableBalance: 800000, trackingStatus: 'UNKNOWN'),
        );
      }
      if (request.url.path == '/api/v1/dashboard/categories') {
        return _okJson(<Object?>[
          <String, Object?>{
            'category_id': 'cat-food',
            'category_name': 'Makan',
            'total_amount': 400000,
            'share_percentage': 80.0,
          },
          <String, Object?>{
            'category_id': 'cat-snack',
            'category_name': 'Jajan',
            'total_amount': 100000,
            'share_percentage': 20.0,
          },
        ]);
      }
      return http.Response('not found', 404);
    });

    final ctrl = WhatIfController(api: api);
    await ctrl.loadInitial();

    expect(ctrl.actual.categories.length, 2);
    ctrl.setMode(WhatIfMode.reduction);
    // Manual starting balance (800k) stays active -> no false deficit!
    expect(ctrl.output.isValid, isTrue);
    expect(ctrl.output.result!.isDeficit, isFalse);
    expect(ctrl.output.result!.remainingBalance, 575000);
    expect(ctrl.output.result!.beforeAfter.baselineExpense, 300000);
    expect(ctrl.output.result!.beforeAfter.simulatedExpense, 225000);

    // Category reduction simulation & apply to reduction mode
    ctrl.updateCategoryReduction('cat-food', '100000');
    expect(ctrl.output.result!.categoryBreakdown.totalActualExpense, 500000);
    expect(
      ctrl.output.result!.categoryBreakdown.totalCategoryReduction,
      100000,
    );
    expect(ctrl.output.result!.categoryBreakdown.totalSimulatedExpense, 400000);

    ctrl.applyCategoryTotalToReduction();
    expect(ctrl.rawField('recurringExpense'), '500000');
    expect(ctrl.rawField('expenseReduction'), '100000');
    ctrl.dispose();
  });
}
