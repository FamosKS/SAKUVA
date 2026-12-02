import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/api_error.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/financial/models/financial_models.dart';
import 'package:sakuva/features/insights/insights_controller.dart';
import 'package:sakuva/features/insights/insights_page.dart';
import 'package:sakuva/features/insights/insights_presenter.dart';

const FinancialPeriod _periodA = FinancialPeriod(
  id: 'aaaa1111-1111-4111-8111-111111111111',
  name: 'November 2026',
  startDate: '2026-11-01',
  endDate: '2026-11-30',
  openingBalance: 1500000,
  status: 'ACTIVE',
);

const FinancialPeriod _periodB = FinancialPeriod(
  id: 'bbbb2222-2222-4222-8222-222222222222',
  name: 'Oktober 2026',
  startDate: '2026-10-01',
  endDate: '2026-10-31',
  openingBalance: 1200000,
  status: 'CLOSED',
);

BehaviorInsight _makeInsight(
  String id, {
  String periodId = 'aaaa1111-1111-4111-8111-111111111111',
  String ruleKey = 'BUDGET_EXCEEDED',
  String severity = 'CRITICAL',
  BehaviorInsightStatus status = BehaviorInsightStatus.active,
  Map<String, Object?>? snapshot,
  String? recommendation,
  String generatedAt = '2026-11-29T08:30:00Z',
}) {
  return BehaviorInsight(
    id: id,
    ruleId: '99999999-9999-4999-8999-999999999999',
    ruleKey: ruleKey,
    periodId: periodId,
    severity: severity,
    status: status,
    metricSnapshot:
        snapshot ??
        <String, Object?>{
          'rule_key': ruleKey,
          'scope': 'TOTAL',
          'actual_spending': 1250000,
          'budget_amount': 1000000,
          'utilization': 1.25,
          'threshold': 1.0,
          'period_start': '2026-11-01',
          'period_end': '2026-11-30',
        },
    ruleVersion: 1,
    recommendation: recommendation ?? 'Pertimbangkan meninjau ulang kategori pengeluaran terbesar minggu ini.',
    fingerprint: 'fp-$id',
    generatedAt: generatedAt,
  );
}

class _FakeInsightsFinancialApi extends SakuvaFinancialApi {
  _FakeInsightsFinancialApi({
    List<FinancialPeriod>? periods,
    this._onListInsights,
    this._onAnalyze,
    this._onUpdateStatus,
  }) : _periods = periods ?? <FinancialPeriod>[_periodA, _periodB],
       super(
         SakuvaApiClient(
           config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
           tokenProvider: () => 'synthetic-token',
           httpClient: MockClient((_) async => http.Response('{}', 200)),
         ),
       );

  final List<FinancialPeriod> _periods;
  final Future<List<BehaviorInsight>> Function(
    String? periodId,
    int page,
    int pageSize,
  )?
  _onListInsights;
  final Future<List<BehaviorInsight>> Function(String periodId)? _onAnalyze;
  final Future<BehaviorInsight> Function(
    String insightId,
    BehaviorInsightStatusUpdate status,
  )?
  _onUpdateStatus;

  final List<({String? periodId, int page, int pageSize})> listCalls =
      <({String? periodId, int page, int pageSize})>[];
  final List<String> analyzeCalls = <String>[];
  final List<({String insightId, BehaviorInsightStatusUpdate status})>
  patchCalls = <({String insightId, BehaviorInsightStatusUpdate status})>[];

  @override
  Future<List<FinancialPeriod>> listPeriods({
    int page = 1,
    int pageSize = 100,
  }) async {
    return _periods;
  }

  @override
  Future<List<BehaviorInsight>> listBehaviorInsights({
    String? periodId,
    int page = 1,
    int pageSize = 50,
  }) async {
    listCalls.add((periodId: periodId, page: page, pageSize: pageSize));
    if (_onListInsights != null) {
      return _onListInsights(periodId, page, pageSize);
    }
    return const <BehaviorInsight>[];
  }

  @override
  Future<List<BehaviorInsight>> analyzeBehavior({
    required String periodId,
  }) async {
    analyzeCalls.add(periodId);
    if (_onAnalyze != null) {
      return _onAnalyze(periodId);
    }
    return const <BehaviorInsight>[];
  }

  @override
  Future<BehaviorInsight> updateBehaviorInsightStatus({
    required String insightId,
    required BehaviorInsightStatusUpdate status,
  }) async {
    patchCalls.add((insightId: insightId, status: status));
    if (_onUpdateStatus != null) {
      return _onUpdateStatus(insightId, status);
    }
    return _makeInsight(
      insightId,
      status: status == BehaviorInsightStatusUpdate.resolved
          ? BehaviorInsightStatus.resolved
          : BehaviorInsightStatus.dismissed,
    );
  }
}

void main() {
  group('CLR-02 Decimal Formatter Precision (14 deterministic cases)', () {
    test('covers all 14 documented deterministic cases', () {
      // Case 1: null
      expect(formatDecimalRupiah(null), isNull);
      // Case 2: NaN
      expect(formatDecimalRupiah(double.nan), isNull);
      // Case 3: +Infinity
      expect(formatDecimalRupiah(double.infinity), isNull);
      // Case 4: -Infinity
      expect(formatDecimalRupiah(double.negativeInfinity), isNull);
      // Case 5: > 1e12 upper bound
      expect(formatDecimalRupiah(1000000000000.01), isNull);
      // Case 6: < -1e12 lower bound
      expect(formatDecimalRupiah(-1000000000000.01), isNull);
      // Case 7: exact zero
      expect(formatDecimalRupiah(0), 'Rp0');
      expect(formatDecimalRupiah(0.0), 'Rp0');
      // Case 8: negative zero normalized
      expect(formatDecimalRupiah(-0.0), 'Rp0');
      // Case 9: -0.001 rounds to zero without leading minus
      expect(formatDecimalRupiah(-0.001), 'Rp0');
      // Case 10: trailing .00 stripped
      expect(formatDecimalRupiah(14285.0), 'Rp14.285');
      // Case 11: single non-zero decimal preserved
      expect(formatDecimalRupiah(14285.5), 'Rp14.285,5');
      // Case 12: Host Dart ^3.13.2 runtime verification on 14285.125
      expect(formatDecimalRupiah(14285.125), 'Rp14.285,13');
      // Case 13: Host Dart ^3.13.2 runtime verification on 1.005 (binary64)
      expect(formatDecimalRupiah(1.005), 'Rp1');
      // Case 14: exact upper bound 1e12 supported
      expect(
        formatDecimalRupiah(kMaxSupportedDecimalRupiah),
        'Rp1.000.000.000.000',
      );
    });

    test('OBS-S3-04: formats valid negative decimals consistently and preserves bounds', () {
      expect(formatDecimalRupiah(-14285.5), '-Rp14.285,5');
      expect(formatDecimalRupiah(-14285.0), '-Rp14.285');
      expect(formatDecimalRupiah(-14285.125), '-Rp14.285,13');
      expect(
        formatDecimalRupiah(-kMaxSupportedDecimalRupiah),
        '-Rp1.000.000.000.000',
      );
      expect(formatDecimalRupiah(-0.0), 'Rp0');
      expect(formatDecimalRupiah(-0.001), 'Rp0');
      expect(formatDecimalRupiah(-1000000000000.01), isNull);
    });

    test(
      'omits only invalid decimal metric rows (fail-closed) in presenter',
      () {
        final BehaviorInsight spike = _makeInsight(
          'spike-1',
          ruleKey: 'CATEGORY_SPENDING_SPIKE',
          severity: 'WARNING',
          snapshot: <String, Object?>{
            'category_name': 'Makan & Minum',
            'current_daily_average': 1000000000000.01,
            'previous_daily_average': 14285.5,
            'relative_increase': 0.45,
            'increase_threshold': 0.3,
            'current_confirmed_days': 6,
            'previous_confirmed_days': 5,
            'current_spending_days': 4,
          },
        );

        final List<InsightMetricRow> rows = extractMetricRows(spike);
        expect(
          rows.any((r) => r.label == 'Rata-rata harian (7 hari terakhir)'),
          isFalse,
        );
        expect(
          rows.any(
            (r) =>
                r.label == 'Rata-rata harian (7 hari sebelumnya)' &&
                r.value == 'Rp14.285,5',
          ),
          isTrue,
        );
        expect(
          rows.any(
            (r) => r.label == 'Ambang lonjakan' && r.value == '>= 30,0%',
          ),
          isTrue,
        );
      },
    );

    test('formats inclusive BUDGET_EXCEEDED threshold and WIB timestamp', () {
      final BehaviorInsight insight = _makeInsight('b-1');
      final List<InsightMetricRow> rows = extractMetricRows(insight);
      expect(
        rows.any((r) => r.label == 'Ambang aturan' && r.value == '>= 100,0%'),
        isTrue,
      );
      expect(
        formatInsightTimestamp('2026-11-29T08:30:00Z'),
        '29 Nov 2026, 15:30 WIB',
      );
    });
  });

  group('SakuvaFinancialApi F3-02 contract wiring', () {
    test('sends exact GET/POST/PATCH paths, params, and payloads', () async {
      final List<http.Request> captured = <http.Request>[];
      final SakuvaFinancialApi api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => 'jwt-token',
          httpClient: MockClient((request) async {
            captured.add(request);
            if (request.method == 'PATCH') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'success': true,
                  'message': 'Behavior insight status updated',
                  'data': <String, Object?>{
                    'id': 'ins-1',
                    'rule_id': 'rule-1',
                    'rule_key': 'BUDGET_EXCEEDED',
                    'period_id': _periodA.id,
                    'severity': 'CRITICAL',
                    'status': 'RESOLVED',
                    'metric_snapshot': <String, Object?>{'utilization': 1.1},
                    'rule_version': 1,
                    'recommendation': 'Tinjau anggaran.',
                    'fingerprint': 'fp-1',
                    'generated_at': '2026-11-29T08:30:00Z',
                  },
                }),
                200,
                headers: const <String, String>{
                  'content-type': 'application/json',
                },
              );
            }
            return http.Response(
              jsonEncode(<String, Object?>{
                'success': true,
                'message': 'ok',
                'data': <Object?>[
                  <String, Object?>{
                    'id': 'ins-1',
                    'rule_id': 'rule-1',
                    'rule_key': 'BUDGET_EXCEEDED',
                    'period_id': _periodA.id,
                    'severity': 'CRITICAL',
                    'status': 'ACTIVE',
                    'metric_snapshot': <String, Object?>{'utilization': 1.1},
                    'rule_version': 1,
                    'recommendation': 'Tinjau anggaran.',
                    'fingerprint': 'fp-1',
                    'generated_at': '2026-11-29T08:30:00Z',
                  },
                ],
              }),
              200,
              headers: const <String, String>{
                'content-type': 'application/json',
              },
            );
          }),
        ),
      );

      final List<BehaviorInsight> listed = await api.listBehaviorInsights(
        periodId: _periodA.id,
        page: 2,
        pageSize: kInsightsPageSize,
      );
      final List<BehaviorInsight> analyzed = await api.analyzeBehavior(
        periodId: _periodA.id,
      );
      final BehaviorInsight updated = await api.updateBehaviorInsightStatus(
        insightId: 'ins-1',
        status: BehaviorInsightStatusUpdate.resolved,
      );

      expect(listed.single.id, 'ins-1');
      expect(analyzed.single.status, BehaviorInsightStatus.active);
      expect(updated.status, BehaviorInsightStatus.resolved);

      expect(captured[0].method, 'GET');
      expect(captured[0].url.path, '/api/v1/intelligence/behavior/insights');
      expect(captured[0].url.queryParameters, <String, String>{
        'page': '2',
        'page_size': '50',
        'period_id': _periodA.id,
      });

      expect(captured[1].method, 'POST');
      expect(captured[1].url.path, '/api/v1/intelligence/behavior/analyze');
      expect(jsonDecode(captured[1].body), <String, Object?>{
        'period_id': _periodA.id,
      });

      expect(captured[2].method, 'PATCH');
      expect(
        captured[2].url.path,
        '/api/v1/intelligence/behavior/insights/ins-1',
      );
      expect(jsonDecode(captured[2].body), <String, Object?>{
        'status': 'RESOLVED',
      });
    });
  });

  group('CLR-03 Core Pagination Scenarios (1-12)', () {
    test('Scenario 1: empty history completes in 1 request', () async {
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, _, _) async => const <BehaviorInsight>[],
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();

      expect(api.listCalls.length, 1);
      expect(controller.insights, isEmpty);
      expect(controller.paginationState, InsightsPaginationState.complete);
    });

    test(
      'Scenario 2: single partial page (< 50) completes in 1 request',
      () async {
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (_, _, _) async =>
              List<BehaviorInsight>.generate(12, (i) => _makeInsight('id-$i')),
        );
        final InsightsController controller = InsightsController(api: api);
        addTearDown(controller.dispose);

        await controller.loadInitial();

        expect(api.listCalls.length, 1);
        expect(controller.insights.length, 12);
        expect(controller.paginationState, InsightsPaginationState.complete);
      },
    );

    test(
      'Scenario 3: exact page boundary (50 then 0) completes in 2 requests',
      () async {
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (_, page, _) async {
            if (page == 1) {
              return List<BehaviorInsight>.generate(
                50,
                (i) => _makeInsight('p1-$i'),
              );
            }
            return const <BehaviorInsight>[];
          },
        );
        final InsightsController controller = InsightsController(api: api);
        addTearDown(controller.dispose);

        await controller.loadInitial();

        expect(api.listCalls.length, 2);
        expect(controller.insights.length, 50);
        expect(controller.paginationState, InsightsPaginationState.complete);
      },
    );

    test(
      'Scenario 4: multi-page traversal (50, 50, 12) returns 112 unique items',
      () async {
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (_, page, _) async {
            if (page == 1) {
              return List<BehaviorInsight>.generate(
                50,
                (i) => _makeInsight('p1-$i'),
              );
            }
            if (page == 2) {
              return List<BehaviorInsight>.generate(
                50,
                (i) => _makeInsight('p2-$i'),
              );
            }
            return List<BehaviorInsight>.generate(
              12,
              (i) => _makeInsight('p3-$i'),
            );
          },
        );
        final InsightsController controller = InsightsController(api: api);
        addTearDown(controller.dispose);

        await controller.loadInitial();

        expect(api.listCalls.length, 3);
        expect(controller.insights.length, 112);
        expect(controller.paginationState, InsightsPaginationState.complete);
      },
    );

    test(
      'Scenario 5: overlapping dedup governed by raw batch.length (CLR-03-A)',
      () async {
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (_, page, _) async {
            if (page == 1) {
              return List<BehaviorInsight>.generate(
                50,
                (i) => _makeInsight('item-$i'),
              );
            }
            if (page == 2) {
              // 3 overlapping IDs from page 1 + 47 new IDs = raw length 50
              return <BehaviorInsight>[
                _makeInsight('item-47'),
                _makeInsight('item-48'),
                _makeInsight('item-49'),
                ...List<BehaviorInsight>.generate(
                  47,
                  (i) => _makeInsight('item-${50 + i}'),
                ),
              ];
            }
            return List<BehaviorInsight>.generate(
              4,
              (i) => _makeInsight('item-${97 + i}'),
            );
          },
        );
        final InsightsController controller = InsightsController(api: api);
        addTearDown(controller.dispose);

        await controller.loadInitial();

        // Must NOT stop on page 2 despite only 47 unique additions (raw len == 50).
        expect(api.listCalls.length, 3);
        expect(controller.insights.length, 101);
        expect(
          controller.insights.map((e) => e.id).toSet().length,
          controller.insights.length,
        );
        expect(controller.paginationState, InsightsPaginationState.complete);
      },
    );

    test(
      'Scenario 6: hard cap at 10 pages x 50 items sets truncatedAtLimit',
      () async {
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (_, page, _) async => List<BehaviorInsight>.generate(
            50,
            (i) => _makeInsight('p$page-$i'),
          ),
        );
        final InsightsController controller = InsightsController(api: api);
        addTearDown(controller.dispose);

        await controller.loadInitial();

        expect(api.listCalls.length, kMaxInsightPages);
        expect(controller.loadedPages, kMaxInsightPages);
        expect(controller.insights.length, 500);
        expect(
          controller.paginationState,
          InsightsPaginationState.truncatedAtLimit,
        );
      },
    );

    test(
      'Scenario 7: page 1 failure exposes full error state with retry',
      () async {
        var attempt = 0;
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (_, _, _) async {
            attempt += 1;
            if (attempt == 1) {
              throw const NetworkApiException();
            }
            return <BehaviorInsight>[_makeInsight('recovered-1')];
          },
        );
        final InsightsController controller = InsightsController(api: api);
        addTearDown(controller.dispose);

        await controller.loadInitial();
        expect(controller.insightsErrorMessage, isNotNull);
        expect(controller.insights, isEmpty);

        await controller.refreshInsights();
        expect(controller.insightsErrorMessage, isNull);
        expect(controller.insights.single.id, 'recovered-1');
        expect(controller.paginationState, InsightsPaginationState.complete);
      },
    );

    test('Scenario 8: page 2+ failure preserves page 1 with partialError and retries', () async {
      var failPage2 = true;
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, page, _) async {
          if (page == 1) {
            return List<BehaviorInsight>.generate(
              50,
              (i) => _makeInsight('p1-$i'),
            );
          }
          if (failPage2) {
            throw const NetworkApiException();
          }
          return <BehaviorInsight>[_makeInsight('p2-0')];
        },
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      expect(controller.insights.length, 50);
      expect(controller.paginationState, InsightsPaginationState.partialError);
      expect(controller.partialErrorMessage, isNotNull);

      failPage2 = false;
      await controller.retryPagination();
      expect(controller.insights.length, 51);
      expect(controller.paginationState, InsightsPaginationState.complete);
      expect(controller.partialErrorMessage, isNull);
    });

    test('Scenario 9: period filter change resets offset to page 1 and clears old items', () async {
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, page, _) async {
          if (periodId == _periodA.id) {
            return <BehaviorInsight>[
              _makeInsight('a-1', periodId: _periodA.id),
            ];
          }
          return <BehaviorInsight>[_makeInsight('b-1', periodId: _periodB.id)];
        },
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      expect(controller.insights.single.id, 'a-1');

      await controller.selectPeriod(_periodB.id);
      expect(api.listCalls.last.periodId, _periodB.id);
      expect(api.listCalls.last.page, 1);
      expect(controller.insights.single.id, 'b-1');
    });

    test(
      'Scenario 10: rapid Period A -> B switch discards stale Period A load',
      () async {
        final Completer<List<BehaviorInsight>> periodALoad =
            Completer<List<BehaviorInsight>>();
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (periodId, _, _) {
            if (periodId == _periodA.id) {
              return periodALoad.future;
            }
            return Future<List<BehaviorInsight>>.value(<BehaviorInsight>[
              _makeInsight('b-fresh', periodId: _periodB.id),
            ]);
          },
        );
        final InsightsController controller = InsightsController(api: api);
        addTearDown(controller.dispose);

        final Future<void> loadA = controller.loadInitial();
        await Future<void>.delayed(Duration.zero);
        await controller.selectPeriod(_periodB.id);

        periodALoad.complete(<BehaviorInsight>[
          _makeInsight('a-stale', periodId: _periodA.id),
        ]);
        await loadA;

        expect(controller.selectedPeriodId, _periodB.id);
        expect(controller.insights.single.id, 'b-fresh');
      },
    );

    test('Scenario 11: disposal during in-flight fetch/mutation produces zero errors', () async {
      final Completer<List<BehaviorInsight>> pendingList =
          Completer<List<BehaviorInsight>>();
      final Completer<List<BehaviorInsight>> pendingAnalyze =
          Completer<List<BehaviorInsight>>();
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, _, _) => pendingList.future,
        onAnalyze: (_) => pendingAnalyze.future,
      );
      final InsightsController controller = InsightsController(api: api);
      var notificationsAfterDispose = 0;
      var disposed = false;
      controller.addListener(() {
        if (disposed) {
          notificationsAfterDispose += 1;
        }
      });

      final Future<void> f1 = controller.loadInitial();
      await Future<void>.delayed(Duration.zero);
      final Future<void> f2 = controller.analyzeSelectedPeriod();
      await Future<void>.delayed(Duration.zero);

      disposed = true;
      controller.dispose();

      pendingList.complete(<BehaviorInsight>[_makeInsight('late-1')]);
      pendingAnalyze.complete(<BehaviorInsight>[_makeInsight('late-2')]);
      await Future.wait<void>(<Future<void>>[f1, f2]);

      expect(notificationsAfterDispose, 0);
    });

    test('Scenario 12: same-period post-mutation refresh outcomes (§6.6 clean, page-1 fail, partialError)', () async {
      var mode = 'initial';
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, page, _) async {
          if (mode == 'initial') {
            return <BehaviorInsight>[_makeInsight('orig-1')];
          }
          if (mode == 'clean') {
            return <BehaviorInsight>[
              _makeInsight('orig-1', status: BehaviorInsightStatus.resolved),
            ];
          }
          if (mode == 'fail_p1') {
            throw const NetworkApiException();
          }
          // partial_p2
          if (page == 1) {
            return List<BehaviorInsight>.generate(
              50,
              (i) => _makeInsight('ref-$i'),
            );
          }
          throw const NetworkApiException();
        },
        onUpdateStatus: (id, status) async =>
            _makeInsight(id, status: BehaviorInsightStatus.resolved),
        onAnalyze: (_) async => <BehaviorInsight>[_makeInsight('new-1')],
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      expect(controller.insights.single.status, BehaviorInsightStatus.active);

      // Outcome 1: clean refresh
      mode = 'clean';
      await controller.updateInsightStatus(
        'orig-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      expect(controller.paginationState, InsightsPaginationState.complete);
      expect(controller.insights.single.status, BehaviorInsightStatus.resolved);
      expect(controller.feedbackMessage, isNotNull);
      expect(controller.mutationErrorMessage, isNull);

      // Outcome 2: page-1 refresh failure preserves reconciled list + single
      // coherent warning (OBS-S3-03) without stacking feedback banner.
      mode = 'fail_p1';
      await controller.analyzeSelectedPeriod();
      expect(controller.insights.single.id, 'orig-1');
      expect(controller.feedbackMessage, isNull);
      expect(controller.mutationErrorMessage, isNotNull);
      expect(controller.isPostMutationRefreshWarning, isTrue);

      // Outcome 3: page-2+ partialError preserves refreshed prefix
      mode = 'partial_p2';
      await controller.analyzeSelectedPeriod();
      expect(controller.insights.length, 50);
      expect(controller.paginationState, InsightsPaginationState.partialError);
      expect(controller.partialErrorMessage, isNotNull);
      expect(controller.feedbackMessage, isNotNull);
      expect(controller.isPostMutationRefreshWarning, isFalse);
    });
  });

  group('CLR-03-C Stale Mutation & Post-Mutation Refresh Isolation (T01-T08)', () {
    test('CLR-03-C-T01: Successful POST after switching from Period A to Period B is discarded', () async {
      final Completer<List<BehaviorInsight>> postA =
          Completer<List<BehaviorInsight>>();
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, _, _) async => <BehaviorInsight>[
          _makeInsight(
            periodId == _periodA.id ? 'a-1' : 'b-1',
            periodId: periodId!,
          ),
        ],
        onAnalyze: (_) => postA.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> analyzeA = controller.analyzeSelectedPeriod();
      await Future<void>.delayed(Duration.zero);

      await controller.selectPeriod(_periodB.id);
      final int listCallsBeforeResolve = api.listCalls.length;

      postA.complete(<BehaviorInsight>[_makeInsight('a-post-new')]);
      await analyzeA;

      expect(controller.selectedPeriodId, _periodB.id);
      expect(controller.insights.single.id, 'b-1');
      expect(api.listCalls.length, listCallsBeforeResolve);
      expect(controller.isAnalyzing, isFalse);
    });

    test('CLR-03-C-T02: Failed POST after switching from Period A to Period B is discarded', () async {
      final Completer<List<BehaviorInsight>> postA =
          Completer<List<BehaviorInsight>>();
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, _, _) async => <BehaviorInsight>[
          _makeInsight(
            periodId == _periodA.id ? 'a-1' : 'b-1',
            periodId: periodId!,
          ),
        ],
        onAnalyze: (_) => postA.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> analyzeA = controller.analyzeSelectedPeriod();
      await Future<void>.delayed(Duration.zero);

      await controller.selectPeriod(_periodB.id);

      postA.completeError(const NetworkApiException('Period A POST failed'));
      await analyzeA;

      expect(controller.selectedPeriodId, _periodB.id);
      expect(controller.insights.single.id, 'b-1');
      expect(controller.mutationErrorMessage, isNull);
      expect(controller.insightsErrorMessage, isNull);
    });

    test('CLR-03-C-T03: Successful PATCH after switching from Period A to Period B is discarded', () async {
      final Completer<BehaviorInsight> patchA = Completer<BehaviorInsight>();
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, _, _) async => <BehaviorInsight>[
          _makeInsight(
            periodId == _periodA.id ? 'a-1' : 'b-1',
            periodId: periodId!,
          ),
        ],
        onUpdateStatus: (_, _) => patchA.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> updateA = controller.updateInsightStatus(
        'a-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      await Future<void>.delayed(Duration.zero);

      await controller.selectPeriod(_periodB.id);
      final int listCallsBeforeResolve = api.listCalls.length;

      patchA.complete(
        _makeInsight('a-1', status: BehaviorInsightStatus.resolved),
      );
      await updateA;

      expect(controller.selectedPeriodId, _periodB.id);
      expect(controller.insights.single.id, 'b-1');
      expect(controller.updatingInsightIds, isEmpty);
      expect(api.listCalls.length, listCallsBeforeResolve);
    });

    test('CLR-03-C-T04: Failed PATCH after switching from Period A to Period B is discarded', () async {
      final Completer<BehaviorInsight> patchA = Completer<BehaviorInsight>();
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, _, _) async => <BehaviorInsight>[
          _makeInsight(
            periodId == _periodA.id ? 'a-1' : 'b-1',
            periodId: periodId!,
          ),
        ],
        onUpdateStatus: (_, _) => patchA.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> updateA = controller.updateInsightStatus(
        'a-1',
        BehaviorInsightStatusUpdate.dismissed,
      );
      await Future<void>.delayed(Duration.zero);

      await controller.selectPeriod(_periodB.id);

      patchA.completeError(const NetworkApiException('Period A PATCH failed'));
      await updateA;

      expect(controller.selectedPeriodId, _periodB.id);
      expect(controller.insights.single.id, 'b-1');
      expect(controller.mutationErrorMessage, isNull);
      expect(controller.updatingInsightIds, isEmpty);
    });

    test('CLR-03-C-T05: Stale successful mutation must not overwrite Period B insights, pagination, or messages', () async {
      final Completer<List<BehaviorInsight>> postA =
          Completer<List<BehaviorInsight>>();
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, page, _) async {
          if (periodId == _periodA.id) {
            return <BehaviorInsight>[
              _makeInsight('a-1', periodId: _periodA.id),
            ];
          }
          if (page == 1) {
            return List<BehaviorInsight>.generate(
              50,
              (i) => _makeInsight('b-$i', periodId: _periodB.id),
            );
          }
          throw const NetworkApiException();
        },
        onAnalyze: (periodId) {
          if (periodId == _periodA.id) {
            return postA.future;
          }
          return Future<List<BehaviorInsight>>.value(<BehaviorInsight>[
            _makeInsight('b-analyzed', periodId: _periodB.id),
          ]);
        },
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> analyzeA = controller.analyzeSelectedPeriod();
      await Future<void>.delayed(Duration.zero);

      await controller.selectPeriod(_periodB.id);
      final String? periodBPartialMsg = controller.partialErrorMessage;
      expect(controller.paginationState, InsightsPaginationState.partialError);
      expect(controller.insights.length, 50);

      postA.complete(<BehaviorInsight>[_makeInsight('a-stale-post')]);
      await analyzeA;

      expect(controller.insights.length, 50);
      expect(controller.insights.first.id, 'b-0');
      expect(controller.paginationState, InsightsPaginationState.partialError);
      expect(controller.partialErrorMessage, periodBPartialMsg);
      expect(controller.feedbackMessage, isNull);
    });

    test('CLR-03-C-T06: Stale failed mutation must not overwrite Period B errors or messages', () async {
      final Completer<BehaviorInsight> patchA = Completer<BehaviorInsight>();
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, _, _) async {
          if (periodId == _periodA.id) {
            return <BehaviorInsight>[
              _makeInsight('a-1', periodId: _periodA.id),
            ];
          }
          throw const SakuvaApiException(
            statusCode: 500,
            errorCode: 'PERIOD_B_ERR',
            message: 'Period B error',
          );
        },
        onUpdateStatus: (_, _) => patchA.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> updateA = controller.updateInsightStatus(
        'a-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      await Future<void>.delayed(Duration.zero);

      await controller.selectPeriod(_periodB.id);
      final String? periodBError = controller.insightsErrorMessage;
      expect(periodBError, isNotNull);

      patchA.completeError(const NetworkApiException('Period A error'));
      await updateA;

      expect(controller.insightsErrorMessage, periodBError);
      expect(controller.mutationErrorMessage, isNull);
      expect(controller.feedbackMessage, isNull);
    });

    test('CLR-03-C-T07: Stale post-mutation refresh for Period A must not overwrite Period B', () async {
      final Completer<List<BehaviorInsight>> postMutationRefreshA =
          Completer<List<BehaviorInsight>>();
      var periodAListCount = 0;

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, _, _) {
          if (periodId == _periodA.id) {
            periodAListCount += 1;
            if (periodAListCount == 1) {
              return Future<List<BehaviorInsight>>.value(<BehaviorInsight>[
                _makeInsight('a-initial', periodId: _periodA.id),
              ]);
            }
            return postMutationRefreshA.future;
          }
          return Future<List<BehaviorInsight>>.value(<BehaviorInsight>[
            _makeInsight('b-current', periodId: _periodB.id),
          ]);
        },
        onAnalyze: (_) async => <BehaviorInsight>[
          _makeInsight('a-analyzed', periodId: _periodA.id),
        ],
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      // Start POST on Period A; POST finishes immediately and enters
      // post-mutation refresh on Period A, pausing on postMutationRefreshA.
      final Future<void> analyzeA = controller.analyzeSelectedPeriod();
      await Future<void>.delayed(Duration.zero);
      expect(periodAListCount, 2);

      // Switch to Period B while Period A's post-mutation refresh is in flight.
      await controller.selectPeriod(_periodB.id);
      expect(controller.insights.single.id, 'b-current');

      // Resolve stale Period A post-mutation refresh.
      postMutationRefreshA.complete(<BehaviorInsight>[
        _makeInsight('a-stale-refreshed', periodId: _periodA.id),
      ]);
      await analyzeA;

      expect(controller.selectedPeriodId, _periodB.id);
      expect(controller.insights.single.id, 'b-current');
      expect(controller.paginationState, InsightsPaginationState.complete);
      expect(controller.feedbackMessage, isNull);
      expect(controller.mutationErrorMessage, isNull);
    });

    test('CLR-03-C-T08: Period B remains fully interactive after discarding stale Period A completions', () async {
      final Completer<List<BehaviorInsight>> stalePostA =
          Completer<List<BehaviorInsight>>();
      var periodBStatus = BehaviorInsightStatus.active;

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, _, _) async {
          if (periodId == _periodA.id) {
            return <BehaviorInsight>[
              _makeInsight('a-1', periodId: _periodA.id),
            ];
          }
          return <BehaviorInsight>[
            _makeInsight('b-1', periodId: _periodB.id, status: periodBStatus),
          ];
        },
        onAnalyze: (periodId) {
          if (periodId == _periodA.id) {
            return stalePostA.future;
          }
          return Future<List<BehaviorInsight>>.value(<BehaviorInsight>[
            _makeInsight('b-1', periodId: _periodB.id, status: periodBStatus),
          ]);
        },
        onUpdateStatus: (insightId, status) async {
          periodBStatus = status == BehaviorInsightStatusUpdate.resolved
              ? BehaviorInsightStatus.resolved
              : BehaviorInsightStatus.dismissed;
          return _makeInsight(
            insightId,
            periodId: _periodB.id,
            status: periodBStatus,
          );
        },
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> analyzeA = controller.analyzeSelectedPeriod();
      await Future<void>.delayed(Duration.zero);

      await controller.selectPeriod(_periodB.id);
      stalePostA.complete(<BehaviorInsight>[_makeInsight('a-stale')]);
      await analyzeA;

      // Period B can still refresh, analyze, and update status cleanly.
      await controller.refreshInsights();
      expect(controller.insights.single.id, 'b-1');

      await controller.analyzeSelectedPeriod();
      expect(controller.feedbackMessage, isNotNull);

      await controller.updateInsightStatus(
        'b-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      expect(controller.insights.single.status, BehaviorInsightStatus.resolved);
    });
  });

  group('InsightsPage widget presentation & actions', () {
    testWidgets(
      'renders explainable cards, badges, non-judgmental copy, and status actions',
      (tester) async {
        var resolved = false;
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (_, _, _) async => <BehaviorInsight>[
            _makeInsight(
              'ins-active',
              status: resolved
                  ? BehaviorInsightStatus.resolved
                  : BehaviorInsightStatus.active,
            ),
            _makeInsight(
              'ins-history',
              ruleKey: 'HIGH_SPENDING_PACE',
              severity: 'WARNING',
              status: BehaviorInsightStatus.dismissed,
              snapshot: <String, Object?>{
                'scope': 'TOTAL',
                'actual_spending': 600000,
                'budget_amount': 1000000,
                'spending_ratio': 0.6,
                'time_ratio': 0.3,
                'pace_gap': 0.3,
                'threshold_gap': 0.2,
                'elapsed_days': 9,
                'total_days': 30,
              },
            ),
          ],
          onUpdateStatus: (id, status) async {
            resolved = true;
            return _makeInsight(id, status: BehaviorInsightStatus.resolved);
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: InsightsPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ritme Saku'), findsOneWidget);
        expect(find.text('Wawasan Aktif (1)'), findsOneWidget);
        expect(find.text('Riwayat Wawasan (1)'), findsOneWidget);
        expect(find.text('Anggaran Terlampaui'), findsOneWidget);
        expect(find.text('Laju Pengeluaran Tinggi'), findsOneWidget);
        expect(find.text('>= 100,0%'), findsOneWidget);
        expect(find.text('Perlu Perhatian Segera'), findsOneWidget);

        final Finder resolveBtn = find.byKey(
          const Key('insight_resolve_ins-active'),
        );
        await tester.ensureVisible(resolveBtn);
        await tester.pumpAndSettle();
        await tester.tap(resolveBtn);
        await tester.pumpAndSettle();

        expect(api.patchCalls.single.insightId, 'ins-active');
        expect(
          api.patchCalls.single.status,
          BehaviorInsightStatusUpdate.resolved,
        );
        expect(find.text('Wawasan Aktif (0)'), findsOneWidget);
        expect(find.text('Riwayat Wawasan (2)'), findsOneWidget);
      },
    );

    testWidgets(
      'renders partialError banner with retry action without truncatedAtLimit banner',
      (tester) async {
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (_, page, _) async {
            if (page == 1) {
              return List<BehaviorInsight>.generate(
                50,
                (i) => _makeInsight('p1-$i'),
              );
            }
            throw const NetworkApiException();
          },
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: InsightsPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('insights_partial_error_banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('insights_truncated_banner')),
          findsNothing,
        );
        expect(find.text('Muat Ulang Riwayat'), findsOneWidget);
      },
    );

    testWidgets(
      'OBS-S3-02: renders truncatedAtLimit banner after 10 full pages without partialError banner',
      (tester) async {
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (_, page, _) async => List<BehaviorInsight>.generate(
            kInsightsPageSize,
            (i) => _makeInsight('p$page-$i'),
          ),
        );
        final InsightsController controller = InsightsController(api: api);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: InsightsPage(api: api, controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          controller.paginationState,
          InsightsPaginationState.truncatedAtLimit,
        );
        expect(controller.loadedPages, kMaxInsightPages);
        expect(
          controller.insights.length,
          kInsightsPageSize * kMaxInsightPages,
        );
        expect(
          find.byKey(const Key('insights_truncated_banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('insights_partial_error_banner')),
          findsNothing,
        );
        expect(find.textContaining('500 wawasan terbaru'), findsOneWidget);
        expect(find.textContaining('10 halaman'), findsOneWidget);
      },
    );

    testWidgets(
      'OBS-S3-03: renders single coherent warning banner with retry after successful PATCH and Page 1 refresh failure',
      (tester) async {
        var listCalls = 0;
        var failRefresh = true;
        final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
          onListInsights: (_, _, _) async {
            listCalls += 1;
            if (listCalls == 1) {
              return <BehaviorInsight>[_makeInsight('ins-1')];
            }
            if (failRefresh) {
              throw const NetworkApiException();
            }
            return <BehaviorInsight>[
              _makeInsight('ins-1', status: BehaviorInsightStatus.resolved),
            ];
          },
          onUpdateStatus: (id, status) async =>
              _makeInsight(id, status: BehaviorInsightStatus.resolved),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(body: InsightsPage(api: api)),
          ),
        );
        await tester.pumpAndSettle();

        final Finder resolveBtn = find.byKey(
          const Key('insight_resolve_ins-1'),
        );
        await tester.ensureVisible(resolveBtn);
        await tester.pumpAndSettle();
        await tester.tap(resolveBtn);
        await tester.pumpAndSettle();

        // Only ONE coherent banner shown (no conflicting success banner).
        expect(find.byKey(const Key('insights_feedback_banner')), findsNothing);
        expect(
          find.byKey(const Key('insights_mutation_error_banner')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Status wawasan berhasil diperbarui'),
          findsOneWidget,
        );
        expect(
          find.textContaining('belum sempat dimuat ulang'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
        // Reconciled insight preserved in history without wiping the screen.
        expect(find.text('Riwayat Wawasan (1)'), findsOneWidget);

        // Retry button recovers cleanly.
        failRefresh = false;
        final Finder retryBtn = find.text('Muat Ulang');
        await tester.ensureVisible(retryBtn);
        await tester.pumpAndSettle();
        await tester.tap(retryBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('insights_mutation_error_banner')),
          findsNothing,
        );
        expect(find.text('Riwayat Wawasan (1)'), findsOneWidget);
      },
    );
  });

  group('OBS-S3-01 Same-Period Overlapping PATCH Cleanup', () {
    test('OBS-S3-01-T01: overlapping PATCH requests on different insights track and clean up loading states', () async {
      final Completer<BehaviorInsight> patch1 = Completer<BehaviorInsight>();
      final Completer<BehaviorInsight> patch2 = Completer<BehaviorInsight>();
      var listMode = 'initial';

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, _, _) async {
          if (listMode == 'initial') {
            return <BehaviorInsight>[
              _makeInsight('ins-1'),
              _makeInsight('ins-2'),
            ];
          }
          return <BehaviorInsight>[
            _makeInsight('ins-1', status: BehaviorInsightStatus.resolved),
            _makeInsight('ins-2', status: BehaviorInsightStatus.dismissed),
          ];
        },
        onUpdateStatus: (id, _) =>
            id == 'ins-1' ? patch1.future : patch2.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> f1 = controller.updateInsightStatus(
        'ins-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      final Future<void> f2 = controller.updateInsightStatus(
        'ins-2',
        BehaviorInsightStatusUpdate.dismissed,
      );
      await Future<void>.delayed(Duration.zero);

      expect(controller.updatingInsightIds, <String>{'ins-1', 'ins-2'});

      listMode = 'refreshed';
      patch1.complete(
        _makeInsight('ins-1', status: BehaviorInsightStatus.resolved),
      );
      await f1;
      expect(controller.updatingInsightIds, <String>{'ins-2'});

      patch2.complete(
        _makeInsight('ins-2', status: BehaviorInsightStatus.dismissed),
      );
      await f2;
      expect(controller.updatingInsightIds, isEmpty);
      expect(controller.insights[0].status, BehaviorInsightStatus.resolved);
      expect(controller.insights[1].status, BehaviorInsightStatus.dismissed);
    });

    test('OBS-S3-01-T02: earlier PATCH succeeds while later PATCH is pending without overwriting or refreshing', () async {
      final Completer<BehaviorInsight> patch1 = Completer<BehaviorInsight>();
      final Completer<BehaviorInsight> patch2 = Completer<BehaviorInsight>();

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, _, _) async => <BehaviorInsight>[
          _makeInsight('ins-1'),
          _makeInsight('ins-2'),
        ],
        onUpdateStatus: (id, _) =>
            id == 'ins-1' ? patch1.future : patch2.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final int callsAfterInitial = api.listCalls.length;

      final Future<void> f1 = controller.updateInsightStatus(
        'ins-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      final Future<void> f2 = controller.updateInsightStatus(
        'ins-2',
        BehaviorInsightStatusUpdate.dismissed,
      );
      await Future<void>.delayed(Duration.zero);

      // Earlier request completes while later request is still pending.
      patch1.complete(
        _makeInsight('ins-1', status: BehaviorInsightStatus.resolved),
      );
      await f1;

      expect(controller.isUpdatingInsight('ins-1'), isFalse);
      expect(controller.isUpdatingInsight('ins-2'), isTrue);
      // Superseded request must not trigger a competing refresh.
      expect(api.listCalls.length, callsAfterInitial);
      expect(controller.feedbackMessage, isNull);

      patch2.complete(
        _makeInsight('ins-2', status: BehaviorInsightStatus.dismissed),
      );
      await f2;

      expect(controller.updatingInsightIds, isEmpty);
      expect(api.listCalls.length, callsAfterInitial + 1);
    });

    test('OBS-S3-01-T03: earlier PATCH fails while later PATCH succeeds cleanly without stuck loading', () async {
      final Completer<BehaviorInsight> patch1 = Completer<BehaviorInsight>();
      final Completer<BehaviorInsight> patch2 = Completer<BehaviorInsight>();

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, _, _) async => <BehaviorInsight>[
          _makeInsight('ins-1'),
          _makeInsight('ins-2', status: BehaviorInsightStatus.dismissed),
        ],
        onUpdateStatus: (id, _) =>
            id == 'ins-1' ? patch1.future : patch2.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> f1 = controller.updateInsightStatus(
        'ins-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      final Future<void> f2 = controller.updateInsightStatus(
        'ins-2',
        BehaviorInsightStatusUpdate.dismissed,
      );
      await Future<void>.delayed(Duration.zero);

      patch1.completeError(const NetworkApiException('ins-1 failed'));
      await f1;
      expect(controller.isUpdatingInsight('ins-1'), isFalse);
      expect(controller.isUpdatingInsight('ins-2'), isTrue);
      expect(controller.mutationErrorMessage, isNull);

      patch2.complete(
        _makeInsight('ins-2', status: BehaviorInsightStatus.dismissed),
      );
      await f2;

      expect(controller.updatingInsightIds, isEmpty);
      expect(controller.mutationErrorMessage, isNull);
      expect(controller.feedbackMessage, isNotNull);
    });

    test('OBS-S3-01-T04: later PATCH fails while earlier PATCH succeeds and cleans up all loading states', () async {
      final Completer<BehaviorInsight> patch1 = Completer<BehaviorInsight>();
      final Completer<BehaviorInsight> patch2 = Completer<BehaviorInsight>();

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, _, _) async => <BehaviorInsight>[
          _makeInsight('ins-1'),
          _makeInsight('ins-2'),
        ],
        onUpdateStatus: (id, _) =>
            id == 'ins-1' ? patch1.future : patch2.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> f1 = controller.updateInsightStatus(
        'ins-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      final Future<void> f2 = controller.updateInsightStatus(
        'ins-2',
        BehaviorInsightStatusUpdate.dismissed,
      );
      await Future<void>.delayed(Duration.zero);

      patch1.complete(
        _makeInsight('ins-1', status: BehaviorInsightStatus.resolved),
      );
      await f1;
      expect(controller.updatingInsightIds, <String>{'ins-2'});

      patch2.completeError(const NetworkApiException('ins-2 failed'));
      await f2;

      expect(controller.updatingInsightIds, isEmpty);
      expect(controller.mutationErrorMessage, isNotNull);
      expect(controller.isPostMutationRefreshWarning, isFalse);
    });

    test('OBS-S3-01-T05: period switch while overlapping PATCH requests are pending preserves Period B isolation', () async {
      final Completer<BehaviorInsight> patch1 = Completer<BehaviorInsight>();
      final Completer<BehaviorInsight> patch2 = Completer<BehaviorInsight>();

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, _, _) async => <BehaviorInsight>[
          _makeInsight(
            periodId == _periodA.id ? 'a-1' : 'b-1',
            periodId: periodId!,
          ),
          if (periodId == _periodA.id)
            _makeInsight('a-2', periodId: _periodA.id),
        ],
        onUpdateStatus: (id, _) => id == 'a-1' ? patch1.future : patch2.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> f1 = controller.updateInsightStatus(
        'a-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      final Future<void> f2 = controller.updateInsightStatus(
        'a-2',
        BehaviorInsightStatusUpdate.dismissed,
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.updatingInsightIds, <String>{'a-1', 'a-2'});

      await controller.selectPeriod(_periodB.id);
      expect(controller.updatingInsightIds, isEmpty);
      expect(controller.insights.single.id, 'b-1');

      patch1.complete(
        _makeInsight(
          'a-1',
          periodId: _periodA.id,
          status: BehaviorInsightStatus.resolved,
        ),
      );
      patch2.completeError(const NetworkApiException('a-2 failed'));
      await Future.wait<void>(<Future<void>>[f1, f2]);

      expect(controller.selectedPeriodId, _periodB.id);
      expect(controller.insights.single.id, 'b-1');
      expect(controller.updatingInsightIds, isEmpty);
      expect(controller.feedbackMessage, isNull);
      expect(controller.mutationErrorMessage, isNull);
    });

    test('OBS-S3-01-T06: earlier PATCH resolving after later PATCH completes cleans up loading without overwriting newer state', () async {
      final Completer<BehaviorInsight> patch1 = Completer<BehaviorInsight>();
      final Completer<BehaviorInsight> patch2 = Completer<BehaviorInsight>();
      var refreshed = false;

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, _, _) async => <BehaviorInsight>[
          _makeInsight('ins-1'),
          _makeInsight(
            'ins-2',
            status: refreshed
                ? BehaviorInsightStatus.dismissed
                : BehaviorInsightStatus.active,
          ),
        ],
        onUpdateStatus: (id, _) =>
            id == 'ins-1' ? patch1.future : patch2.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> f1 = controller.updateInsightStatus(
        'ins-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      final Future<void> f2 = controller.updateInsightStatus(
        'ins-2',
        BehaviorInsightStatusUpdate.dismissed,
      );
      await Future<void>.delayed(Duration.zero);

      // Later request finishes FIRST and refreshes.
      refreshed = true;
      patch2.complete(
        _makeInsight('ins-2', status: BehaviorInsightStatus.dismissed),
      );
      await f2;
      expect(controller.updatingInsightIds, <String>{'ins-1'});
      final String? newerFeedback = controller.feedbackMessage;
      expect(newerFeedback, isNotNull);

      // Earlier request finishes LATER (fails) -> cleans up ins-1 only.
      patch1.completeError(const NetworkApiException('ins-1 late failure'));
      await f1;

      expect(controller.updatingInsightIds, isEmpty);
      expect(controller.feedbackMessage, newerFeedback);
      expect(controller.mutationErrorMessage, isNull);
      expect(controller.insights[1].status, BehaviorInsightStatus.dismissed);
    });
  });

  group('POST /analyze + PATCH Same-Period _isAnalyzing Cleanup', () {
    test('ANALYZE-PATCH-T01: stale POST /analyze superseded by same-period PATCH clears isAnalyzing without competing refresh', () async {
      final Completer<List<BehaviorInsight>> analyzeCompleter =
          Completer<List<BehaviorInsight>>();
      final Completer<BehaviorInsight> patchCompleter =
          Completer<BehaviorInsight>();
      var listMode = 'initial';

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, _, _) async {
          if (listMode == 'initial') {
            return <BehaviorInsight>[_makeInsight('ins-1')];
          }
          return <BehaviorInsight>[
            _makeInsight('ins-1', status: BehaviorInsightStatus.resolved),
          ];
        },
        onAnalyze: (_) => analyzeCompleter.future,
        onUpdateStatus: (_, _) => patchCompleter.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final int listCallsAfterInitial = api.listCalls.length;

      final Future<void> analyzeFuture = controller.analyzeSelectedPeriod();
      await Future<void>.delayed(Duration.zero);
      expect(controller.isAnalyzing, isTrue);

      // User taps Resolve on an active card while analyze is still in flight.
      final Future<void> patchFuture = controller.updateInsightStatus(
        'ins-1',
        BehaviorInsightStatusUpdate.resolved,
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.isAnalyzing, isTrue);
      expect(controller.isUpdatingInsight('ins-1'), isTrue);

      // Superseded analyze finishes while PATCH is still pending.
      analyzeCompleter.complete(<BehaviorInsight>[_makeInsight('ins-new')]);
      await analyzeFuture;

      expect(controller.isAnalyzing, isFalse);
      expect(controller.isUpdatingInsight('ins-1'), isTrue);
      expect(api.listCalls.length, listCallsAfterInitial);
      expect(controller.feedbackMessage, isNull);
      expect(controller.mutationErrorMessage, isNull);

      listMode = 'refreshed';
      patchCompleter.complete(
        _makeInsight('ins-1', status: BehaviorInsightStatus.resolved),
      );
      await patchFuture;

      expect(controller.isAnalyzing, isFalse);
      expect(controller.updatingInsightIds, isEmpty);
      expect(api.listCalls.length, listCallsAfterInitial + 1);
      expect(controller.insights.single.status, BehaviorInsightStatus.resolved);
    });

    test('ANALYZE-PATCH-T02: stale POST /analyze failing after same-period PATCH succeeds clears isAnalyzing without overwriting feedback', () async {
      final Completer<List<BehaviorInsight>> analyzeCompleter =
          Completer<List<BehaviorInsight>>();
      final Completer<BehaviorInsight> patchCompleter =
          Completer<BehaviorInsight>();
      var refreshed = false;

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, _, _) async => <BehaviorInsight>[
          _makeInsight(
            'ins-1',
            status: refreshed
                ? BehaviorInsightStatus.dismissed
                : BehaviorInsightStatus.active,
          ),
        ],
        onAnalyze: (_) => analyzeCompleter.future,
        onUpdateStatus: (_, _) => patchCompleter.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> analyzeFuture = controller.analyzeSelectedPeriod();
      final Future<void> patchFuture = controller.updateInsightStatus(
        'ins-1',
        BehaviorInsightStatusUpdate.dismissed,
      );
      await Future<void>.delayed(Duration.zero);

      refreshed = true;
      patchCompleter.complete(
        _makeInsight('ins-1', status: BehaviorInsightStatus.dismissed),
      );
      await patchFuture;
      final String? patchFeedback = controller.feedbackMessage;
      expect(patchFeedback, isNotNull);
      expect(controller.isAnalyzing, isTrue);

      analyzeCompleter.completeError(
        const NetworkApiException('stale analyze failed'),
      );
      await analyzeFuture;

      expect(controller.isAnalyzing, isFalse);
      expect(controller.feedbackMessage, patchFeedback);
      expect(controller.mutationErrorMessage, isNull);
    });

    test('ANALYZE-PATCH-T03: overlapping same-period POST /analyze calls preserve isAnalyzing until newest analyze finishes', () async {
      final Completer<List<BehaviorInsight>> analyze1 =
          Completer<List<BehaviorInsight>>();
      final Completer<List<BehaviorInsight>> analyze2 =
          Completer<List<BehaviorInsight>>();
      var calls = 0;

      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (_, _, _) async => <BehaviorInsight>[
          _makeInsight('ins-1'),
        ],
        onAnalyze: (_) {
          calls += 1;
          return calls == 1 ? analyze1.future : analyze2.future;
        },
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> f1 = controller.analyzeSelectedPeriod();
      final Future<void> f2 = controller.analyzeSelectedPeriod();
      await Future<void>.delayed(Duration.zero);
      expect(controller.isAnalyzing, isTrue);

      analyze1.complete(<BehaviorInsight>[]);
      await f1;
      expect(controller.isAnalyzing, isTrue);

      analyze2.complete(<BehaviorInsight>[_makeInsight('ins-1')]);
      await f2;
      expect(controller.isAnalyzing, isFalse);
    });

    test('ANALYZE-PATCH-T04: period switch while POST /analyze is pending preserves silent CLR-03-C isolation', () async {
      final Completer<List<BehaviorInsight>> analyzeCompleter =
          Completer<List<BehaviorInsight>>();
      final _FakeInsightsFinancialApi api = _FakeInsightsFinancialApi(
        onListInsights: (periodId, _, _) async => <BehaviorInsight>[
          _makeInsight(
            periodId == _periodA.id ? 'a-1' : 'b-1',
            periodId: periodId!,
          ),
        ],
        onAnalyze: (_) => analyzeCompleter.future,
      );
      final InsightsController controller = InsightsController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      final Future<void> analyzeFuture = controller.analyzeSelectedPeriod();
      await Future<void>.delayed(Duration.zero);
      expect(controller.isAnalyzing, isTrue);

      await controller.selectPeriod(_periodB.id);
      expect(controller.isAnalyzing, isFalse);

      var notificationsAfterSwitch = 0;
      controller.addListener(() => notificationsAfterSwitch += 1);

      analyzeCompleter.completeError(
        const NetworkApiException('period A analyze failed'),
      );
      await analyzeFuture;

      expect(notificationsAfterSwitch, 0);
      expect(controller.selectedPeriodId, _periodB.id);
      expect(controller.isAnalyzing, isFalse);
      expect(controller.mutationErrorMessage, isNull);
    });
  });
}
