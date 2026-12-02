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
import 'package:sakuva/features/forecast/forecast_controller.dart';
import 'package:sakuva/features/forecast/forecast_page.dart';
import 'package:sakuva/features/forecast/forecast_presenter.dart';

const String _periodAId = '11111111-1111-4111-8111-111111111111';
const String _periodBId = '22222222-2222-4222-8222-222222222222';

http.Response _jsonOk(Object? data) {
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

http.Response _jsonError(int statusCode, String errorCode, String message) {
  return http.Response(
    jsonEncode(<String, Object?>{
      'success': false,
      'error_code': errorCode,
      'message': message,
    }),
    statusCode,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

Map<String, Object?> _periodJson({
  String id = _periodAId,
  String name = 'November 2026',
  String startDate = '2026-11-01',
  String endDate = '2026-11-30',
  int openingBalance = 500000,
  String status = 'ACTIVE',
}) {
  return <String, Object?>{
    'id': id,
    'name': name,
    'start_date': startDate,
    'end_date': endDate,
    'opening_balance': openingBalance,
    'status': status,
  };
}

Map<String, Object?> _forecastJson({
  String periodId = _periodAId,
  String asOfDate = '2026-11-16',
  String algorithmVersion = 'SMA7_TREND_V1',
  String dataQuality = 'HIGH',
  int confirmedCurrent = 7,
  int? confirmedPrevious = 7,
  String? trendStatus,
  int? currentMa7 = 25000,
  int? previousMa7 = 20000,
  double? trendChangePercent = 25.0,
  int actualExpensesToDate = 315000,
  int remainingDays = 15,
  int? projectedPeriodExpenses = 690000,
  int? budgetTotal = 650000,
  int? projectedBudgetVariance = 40000,
  int currentAvailableBalance = 685000,
  int? projectedEndingBalance = 310000,
  double? cashRunwayDays = 27.4,
  List<String> assumptions = const <String>[
    'Proyeksi menggunakan rata-rata 7 hari terkonfirmasi (SMA-7) sebelum tanggal acuan.',
    'Hasil ini adalah estimasi dan tidak menyertakan pemasukan masa depan yang belum dicatat.',
  ],
  String calculatedAt = '2026-11-16T03:00:00Z',
}) {
  return <String, Object?>{
    'period_id': periodId,
    'as_of_date': asOfDate,
    'algorithm_version': algorithmVersion,
    'data_quality': dataQuality,
    'confirmed_days_current_window': confirmedCurrent,
    'confirmed_days_previous_window': confirmedPrevious,
    'trend_status': trendStatus,
    'current_ma7': currentMa7,
    'previous_ma7': previousMa7,
    'trend_change_percent': trendChangePercent,
    'actual_expenses_to_date': actualExpensesToDate,
    'remaining_days': remainingDays,
    'projected_period_expenses': projectedPeriodExpenses,
    'budget_total': budgetTotal,
    'projected_budget_variance': projectedBudgetVariance,
    'current_available_balance': currentAvailableBalance,
    'projected_ending_balance': projectedEndingBalance,
    'cash_runway_days': cashRunwayDays,
    'assumptions': assumptions,
    'calculated_at': calculatedAt,
  };
}

SakuvaFinancialApi _buildApi(MockClientHandler handler) {
  return SakuvaFinancialApi(
    SakuvaApiClient(
      config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
      tokenProvider: () => 'caller-jwt-token',
      httpClient: MockClient(handler),
    ),
  );
}

Widget _wrapPage(Widget child) {
  return MaterialApp(
    theme: SakuvaTheme.light(),
    home: Scaffold(body: child),
  );
}

void main() {
  group('ForecastResult strict parsing and API contract', () {
    test('rejects floating-point Rupiah, out-of-range window days, negative runway, and invalid enums', () {
      final Map<String, Object?> valid = _forecastJson();
      final ForecastResult parsed = ForecastResult.fromJson(valid);
      expect(parsed.dataQuality, ForecastDataQuality.high);
      expect(parsed.projectedPeriodExpenses, 690000);

      final List<Map<String, Object?>> invalidCases = <Map<String, Object?>>[
        <String, Object?>{...valid, 'current_ma7': 25000.5},
        <String, Object?>{...valid, 'actual_expenses_to_date': 315000.25},
        <String, Object?>{...valid, 'projected_period_expenses': 690000.1},
        <String, Object?>{...valid, 'current_available_balance': 685000.5},
        <String, Object?>{...valid, 'projected_ending_balance': 310000.9},
        <String, Object?>{...valid, 'confirmed_days_current_window': 8},
        <String, Object?>{...valid, 'confirmed_days_current_window': -1},
        <String, Object?>{...valid, 'confirmed_days_previous_window': 9},
        <String, Object?>{...valid, 'cash_runway_days': -0.5},
        <String, Object?>{...valid, 'data_quality': 'PERFECT'},
        <String, Object?>{...valid, 'trend_status': 'RISING'},
        <String, Object?>{
          ...valid,
          'assumptions': <Object?>[123],
        },
      ];

      for (final Map<String, Object?> bad in invalidCases) {
        expect(
          () => ForecastResult.fromJson(bad),
          throwsA(isA<InvalidResponseApiException>()),
        );
      }
    });

    test('SakuvaFinancialApi calls all 4 forecast endpoints with caller JWT and exact paths/params', () async {
      final List<http.Request> captured = <http.Request>[];
      final SakuvaFinancialApi api = _buildApi((request) async {
        captured.add(request);
        switch (request.url.path) {
          case '/api/v1/forecast/run':
          case '/api/v1/forecast/latest':
            return _jsonOk(_forecastJson());
          case '/api/v1/forecast/history':
          case '/api/v1/forecast/trends':
            return _jsonOk(<Object?>[_forecastJson()]);
          default:
            return _jsonError(404, 'NOT_FOUND', 'unknown');
        }
      });

      await api.runForecast(periodId: _periodAId, asOfDate: '2026-11-16');
      await api.getLatestForecast(periodId: _periodAId);
      await api.listForecastHistory(
        periodId: _periodAId,
        page: 2,
        pageSize: 15,
        startDate: '2026-11-01',
        endDate: '2026-11-30',
      );
      await api.getForecastTrends(periodId: _periodAId, page: 1, pageSize: 10);

      expect(captured.length, 4);
      expect(captured[0].method, 'POST');
      expect(captured[0].url.path, '/api/v1/forecast/run');
      expect(jsonDecode(captured[0].body), <String, Object?>{
        'period_id': _periodAId,
        'as_of_date': '2026-11-16',
      });

      expect(captured[1].method, 'GET');
      expect(captured[1].url.path, '/api/v1/forecast/latest');
      expect(captured[1].url.queryParameters['period_id'], _periodAId);

      expect(captured[2].method, 'GET');
      expect(captured[2].url.path, '/api/v1/forecast/history');
      expect(captured[2].url.queryParameters, <String, String>{
        'page': '2',
        'page_size': '15',
        'period_id': _periodAId,
        'start_date': '2026-11-01',
        'end_date': '2026-11-30',
      });

      expect(captured[3].method, 'GET');
      expect(captured[3].url.path, '/api/v1/forecast/trends');
      expect(captured[3].url.queryParameters, <String, String>{
        'page': '1',
        'page_size': '10',
        'period_id': _periodAId,
      });

      for (final http.Request req in captured) {
        expect(req.headers['authorization'], 'Bearer caller-jwt-token');
      }
    });

    test('presenter formats Asia/Jakarta dates, WIB timestamps, and runway deterministically', () {
      expect(jakartaTodayIso(DateTime.utc(2026, 11, 16, 18, 30)), '2026-11-17');
      expect(
        formatForecastTimestampWib('2026-11-16T03:00:00Z'),
        '16 Nov 2026, 10:00 WIB',
      );
      expect(formatRunwayDays(27.4), '27,4 hari');
      expect(formatRunwayDays(10.0), '10 hari');
      expect(formatRunwayDays(-1), isNull);
      expect(formatSignedPercent(33.0), '+33,0%');
      expect(formatSignedPercent(-100.0), '-100,0%');
      expect(formatSignedPercent(0.0), '0,0%');
    });
  });

  group('ForecastPage UI quality, REM-01/02/03 regressions, and states', () {
    testWidgets(
      'renders eligible HIGH, MEDIUM, and LOW forecasts with distinct Data Aktual vs Estimasi Prediksi sections',
      (tester) async {
        Map<String, Object?> currentForecast = _forecastJson(
          dataQuality: 'HIGH',
          confirmedCurrent: 7,
          confirmedPrevious: 7,
        );

        final SakuvaFinancialApi api = _buildApi((request) async {
          switch (request.url.path) {
            case '/api/v1/periods':
              return _jsonOk(<Object?>[_periodJson()]);
            case '/api/v1/forecast/latest':
              return _jsonOk(currentForecast);
            case '/api/v1/forecast/history':
              return _jsonOk(<Object?>[currentForecast]);
            default:
              return _jsonError(404, 'NOT_FOUND', 'not found');
          }
        });

        final ForecastController controller = ForecastController(
          api: api,
          todayIsoProvider: () => '2026-11-16',
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapPage(ForecastPage(api: api, controller: controller)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Prediksi Saku'), findsOneWidget);
        expect(
          find.byKey(const Key('forecast_actual_section')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('forecast_estimate_section')),
          findsOneWidget,
        );
        expect(find.text('Data Aktual'), findsOneWidget);
        expect(find.text('Estimasi Prediksi'), findsOneWidget);
        expect(find.text('Estimasi — Bukan Kepastian'), findsOneWidget);
        expect(find.text('Kualitas Tinggi (HIGH)'), findsWidgets);
        expect(find.textContaining('SMA7_TREND_V1'), findsWidgets);
        expect(find.textContaining('2026-11-16'), findsWidgets);
        expect(find.textContaining('16 Nov 2026, 10:00 WIB'), findsWidgets);
        expect(find.text('Rp685.000'), findsWidgets);
        expect(find.text('Rp690.000'), findsOneWidget);
        expect(find.text('Rp310.000'), findsWidgets);
        expect(find.text('Estimasi Rp40.000 di atas anggaran'), findsOneWidget);
        expect(find.text('27,4 hari'), findsOneWidget);
        expect(find.text('Naik +25,0%'), findsOneWidget);

        // Verify touch targets >= 44dp on key controls
        final Size runSize = tester.getSize(
          find.byKey(const Key('forecast_run_button')),
        );
        expect(runSize.height, greaterThanOrEqualTo(44));
        final Size pickDateSize = tester.getSize(
          find.byKey(const Key('forecast_pick_date_button')),
        );
        expect(pickDateSize.height, greaterThanOrEqualTo(44));

        // MEDIUM quality
        currentForecast = _forecastJson(
          dataQuality: 'MEDIUM',
          confirmedCurrent: 6,
          confirmedPrevious: 6,
          trendChangePercent: -10.5,
          projectedBudgetVariance: -50000,
        );
        await controller.refresh();
        await tester.pumpAndSettle();
        expect(find.text('Kualitas Sedang (MEDIUM)'), findsWidgets);
        expect(find.text('Turun -10,5%'), findsOneWidget);
        expect(
          find.text('Estimasi Rp50.000 di bawah anggaran'),
          findsOneWidget,
        );

        // Eligible LOW quality + budget_total == null
        currentForecast = _forecastJson(
          dataQuality: 'LOW',
          confirmedCurrent: 5,
          confirmedPrevious: 5,
          trendChangePercent: 0.0,
          budgetTotal: null,
          projectedBudgetVariance: null,
        );
        await controller.refresh();
        await tester.pumpAndSettle();
        expect(find.text('Kualitas Rendah (LOW)'), findsWidgets);
        expect(find.text('Stabil 0,0%'), findsOneWidget);
        expect(find.text('Belum diatur'), findsOneWidget);
        expect(find.text('Anggaran total belum diatur'), findsOneWidget);
      },
    );

    testWidgets(
      'REM-01 INSUFFICIENT suppresses all projections without Rp0 substitution while preserving actuals',
      (tester) async {
        final Map<String, Object?> insufficient = _forecastJson(
          dataQuality: 'INSUFFICIENT',
          confirmedCurrent: 3,
          confirmedPrevious: 2,
          trendStatus: 'INSUFFICIENT',
          currentMa7: null,
          previousMa7: null,
          trendChangePercent: null,
          actualExpensesToDate: 120000,
          remainingDays: 20,
          projectedPeriodExpenses: null,
          budgetTotal: 500000,
          projectedBudgetVariance: null,
          currentAvailableBalance: 380000,
          projectedEndingBalance: null,
          cashRunwayDays: null,
        );

        final SakuvaFinancialApi api = _buildApi((request) async {
          switch (request.url.path) {
            case '/api/v1/periods':
              return _jsonOk(<Object?>[_periodJson()]);
            case '/api/v1/forecast/latest':
              return _jsonOk(insufficient);
            case '/api/v1/forecast/history':
              return _jsonOk(<Object?>[insufficient]);
            default:
              return _jsonError(404, 'NOT_FOUND', 'not found');
          }
        });

        await tester.pumpWidget(_wrapPage(ForecastPage(api: api)));
        await tester.pumpAndSettle();

        expect(find.text('Data Belum Cukup (INSUFFICIENT)'), findsWidgets);
        expect(
          find.byKey(const Key('forecast_suppression_notice')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('forecast_projection_metrics')),
          findsNothing,
        );
        expect(find.text('Rp380.000'), findsWidgets);
        expect(find.text('Rp120.000'), findsOneWidget);
        expect(find.text('20 hari'), findsOneWidget);
        expect(find.text('Tren Belum Tersedia (INSUFFICIENT)'), findsOneWidget);
        expect(find.text('Proyeksi belum tersedia'), findsOneWidget);
      },
    );

    testWidgets(
      'REM-03 Forecast 3 regression (5 cur / 1 prev) suppresses projections & trend while preserving actuals and LOW quality',
      (tester) async {
        final Map<String, Object?> forecast3 = _forecastJson(
          asOfDate: '2026-11-05',
          dataQuality: 'LOW',
          confirmedCurrent: 5,
          confirmedPrevious: 1,
          trendStatus: 'INSUFFICIENT_HISTORY',
          currentMa7: 10800,
          previousMa7: null,
          trendChangePercent: null,
          actualExpensesToDate: 64000,
          remainingDays: 25,
          projectedPeriodExpenses: null,
          budgetTotal: 500000,
          projectedBudgetVariance: null,
          currentAvailableBalance: 1436000,
          projectedEndingBalance: null,
          cashRunwayDays: null,
        );

        final SakuvaFinancialApi api = _buildApi((request) async {
          switch (request.url.path) {
            case '/api/v1/periods':
              return _jsonOk(<Object?>[_periodJson()]);
            case '/api/v1/forecast/latest':
              return _jsonOk(forecast3);
            case '/api/v1/forecast/history':
              return _jsonOk(<Object?>[forecast3]);
            default:
              return _jsonError(404, 'NOT_FOUND', 'not found');
          }
        });

        await tester.pumpWidget(_wrapPage(ForecastPage(api: api)));
        await tester.pumpAndSettle();

        // Actuals and LOW quality remain visible
        expect(find.text('Rp1.436.000'), findsWidgets);
        expect(find.text('Rp64.000'), findsOneWidget);
        expect(find.text('Rp500.000'), findsOneWidget);
        expect(find.text('25 hari'), findsOneWidget);
        expect(find.text('Rp10.800 / Belum tersedia'), findsOneWidget);
        expect(find.text('Kualitas Rendah (LOW)'), findsWidgets);
        expect(find.textContaining('5/7 kini & 1/7 lalu'), findsOneWidget);

        // Projections and trend direction strictly suppressed
        expect(
          find.byKey(const Key('forecast_projection_metrics')),
          findsNothing,
        );
        expect(
          find.text('Riwayat Pembanding Belum Cukup (INSUFFICIENT_HISTORY)'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Proyeksi Belum Tersedia — Riwayat Jendela Pembanding Belum Cukup',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'REM-02 Case A (NEW_BASELINE with projections) and Case B (current_ma7 == 0 S3 & S4 suppression) render accurately',
      (tester) async {
        Map<String, Object?> payload = _forecastJson(
          currentMa7: 20000,
          previousMa7: 0,
          trendStatus: 'NEW_BASELINE',
          trendChangePercent: null,
          projectedPeriodExpenses: 615000,
          projectedEndingBalance: 385000,
          projectedBudgetVariance: -35000,
          cashRunwayDays: 34.3,
        );

        final SakuvaFinancialApi api = _buildApi((request) async {
          switch (request.url.path) {
            case '/api/v1/periods':
              return _jsonOk(<Object?>[_periodJson()]);
            case '/api/v1/forecast/latest':
              return _jsonOk(payload);
            case '/api/v1/forecast/history':
              return _jsonOk(const <Object?>[]);
            default:
              return _jsonError(404, 'NOT_FOUND', 'not found');
          }
        });

        final ForecastController controller = ForecastController(
          api: api,
          todayIsoProvider: () => '2026-11-16',
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapPage(ForecastPage(api: api, controller: controller)),
        );
        await tester.pumpAndSettle();

        // Case A: NEW_BASELINE + eligible projections displayed
        expect(find.text('Baseline Baru (NEW_BASELINE)'), findsOneWidget);
        expect(
          find.byKey(const Key('forecast_projection_metrics')),
          findsOneWidget,
        );
        expect(find.text('Rp615.000'), findsOneWidget);
        expect(find.text('Rp385.000'), findsOneWidget);
        expect(find.text('34,3 hari'), findsOneWidget);

        // Case B (S3): both current_ma7 == 0 and previous_ma7 == 0 -> suppressed + NEW_BASELINE
        payload = _forecastJson(
          currentMa7: 0,
          previousMa7: 0,
          trendStatus: 'NEW_BASELINE',
          trendChangePercent: null,
          projectedPeriodExpenses: null,
          projectedEndingBalance: null,
          projectedBudgetVariance: null,
          cashRunwayDays: null,
        );
        await controller.refresh();
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('forecast_projection_metrics')),
          findsNothing,
        );
        expect(
          find.text('Proyeksi Ditahan — Rata-Rata Jendela Terkini Rp0'),
          findsOneWidget,
        );
        expect(find.text('Baseline Baru (NEW_BASELINE)'), findsOneWidget);
        expect(find.text('Rp685.000'), findsOneWidget);
        expect(find.text('Kualitas Tinggi (HIGH)'), findsOneWidget);

        // Case B (S4): current_ma7 == 0, previous_ma7 > 0 -> suppressed + -100,0%
        payload = _forecastJson(
          currentMa7: 0,
          previousMa7: 20000,
          trendStatus: null,
          trendChangePercent: -100.0,
          projectedPeriodExpenses: null,
          projectedEndingBalance: null,
          projectedBudgetVariance: null,
          cashRunwayDays: null,
        );
        await controller.refresh();
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('forecast_projection_metrics')),
          findsNothing,
        );
        expect(
          find.text('Proyeksi Ditahan — Rata-Rata Jendela Terkini Rp0'),
          findsOneWidget,
        );
        expect(find.text('Turun -100,0%'), findsOneWidget);
        expect(find.text('Rp685.000'), findsOneWidget);
      },
    );

    testWidgets(
      'handles empty periods, HTTP 404 empty latest forecast, and HTTP 409 conflict error cleanly',
      (tester) async {
        // 1) Empty periods
        final SakuvaFinancialApi emptyPeriodsApi = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonOk(const <Object?>[]);
          }
          return _jsonError(404, 'NOT_FOUND', 'not found');
        });
        bool settingsTapped = false;
        await tester.pumpWidget(
          _wrapPage(
            ForecastPage(
              api: emptyPeriodsApi,
              onNavigateToSettings: () => settingsTapped = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('forecast_empty_periods')), findsOneWidget);
        await tester.tap(find.byKey(const Key('forecast_go_settings_cta')));
        expect(settingsTapped, isTrue);

        // 2) HTTP 404 on /forecast/latest -> clean empty state; HTTP 409 on runForecast -> error banner
        final SakuvaFinancialApi emptyLatestAndConflictApi = _buildApi((
          request,
        ) async {
          switch (request.url.path) {
            case '/api/v1/periods':
              return _jsonOk(<Object?>[_periodJson()]);
            case '/api/v1/forecast/latest':
              return _jsonError(404, 'NOT_FOUND', 'Belum ada prediksi.');
            case '/api/v1/forecast/history':
              return _jsonOk(const <Object?>[]);
            case '/api/v1/forecast/run':
              return _jsonError(
                409,
                'CONFLICTING_DAILY_DATA',
                'Ringkasan harian dan transaksi detail bertabrakan.',
              );
            default:
              return _jsonError(404, 'NOT_FOUND', 'not found');
          }
        });

        await tester.pumpWidget(
          _wrapPage(ForecastPage(api: emptyLatestAndConflictApi)),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('forecast_empty_state')), findsOneWidget);
        expect(find.byKey(const Key('forecast_load_error')), findsNothing);

        await tester.tap(find.byKey(const Key('forecast_run_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('forecast_run_error_banner')),
          findsOneWidget,
        );
        expect(find.text('Prediksi Belum Berhasil'), findsOneWidget);
        expect(find.textContaining('konflik data'), findsOneWidget);
      },
    );
  });

  group('ForecastController concurrency & race safety', () {
    test('switching period during active runForecast drops stale result and clears loading state cleanly', () async {
      final Completer<http.Response> runPeriodACompleter =
          Completer<http.Response>();

      final SakuvaFinancialApi api = _buildApi((request) async {
        switch (request.url.path) {
          case '/api/v1/periods':
            return _jsonOk(<Object?>[
              _periodJson(id: _periodAId, name: 'November 2026'),
              _periodJson(
                id: _periodBId,
                name: 'Oktober 2026',
                startDate: '2026-10-01',
                endDate: '2026-10-31',
                status: 'CLOSED',
              ),
            ]);
          case '/api/v1/forecast/latest':
            final String? pid = request.url.queryParameters['period_id'];
            if (pid == _periodBId) {
              return _jsonOk(
                _forecastJson(
                  periodId: _periodBId,
                  asOfDate: '2026-10-20',
                  currentAvailableBalance: 222000,
                  projectedEndingBalance: 111000,
                ),
              );
            }
            return _jsonError(404, 'NOT_FOUND', 'no forecast yet');
          case '/api/v1/forecast/history':
            return _jsonOk(const <Object?>[]);
          case '/api/v1/forecast/run':
            return runPeriodACompleter.future;
          default:
            return _jsonError(404, 'NOT_FOUND', 'unknown');
        }
      });

      final ForecastController controller = ForecastController(
        api: api,
        todayIsoProvider: () => '2026-11-16',
      );
      addTearDown(controller.dispose);

      await controller.loadInitial();
      expect(controller.selectedPeriodId, _periodAId);
      expect(controller.latestForecast, isNull);

      // Start runForecast on Period A (remains pending)
      final Future<void> staleRunFuture = controller.runForecast();
      expect(controller.isRunningForecast, isTrue);

      // Switch to Period B while Period A's runForecast is still in flight
      await controller.selectPeriod(_periodBId);
      expect(controller.selectedPeriodId, _periodBId);
      expect(controller.isRunningForecast, isFalse);
      expect(controller.latestForecast?.periodId, _periodBId);
      expect(controller.latestForecast?.currentAvailableBalance, 222000);

      // Now resolve Period A's stale runForecast response
      runPeriodACompleter.complete(
        _jsonOk(
          _forecastJson(
            periodId: _periodAId,
            currentAvailableBalance: 999000,
            projectedEndingBalance: 888000,
          ),
        ),
      );
      await staleRunFuture;

      // Period B state must remain untouched and loading must remain false
      expect(controller.selectedPeriodId, _periodBId);
      expect(controller.isRunningForecast, isFalse);
      expect(controller.isLoadingForecast, isFalse);
      expect(controller.latestForecast?.periodId, _periodBId);
      expect(controller.latestForecast?.currentAvailableBalance, 222000);
      expect(controller.feedbackMessage, isNull);
      expect(controller.runErrorMessage, isNull);
    });
  });
}
