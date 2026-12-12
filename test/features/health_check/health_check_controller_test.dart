import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/health_check/health_check_controller.dart';
import 'package:sakuva/features/health_check/health_check_models.dart';

Map<String, Object?> _healthCheckPayload({
  String? periodId = 'aaaa1111-1111-4111-8111-111111111111',
  String readinessStatus = 'SUFFICIENT',
  int? overallScore = 78,
  String? scoreBand = 'Cukup Terarah',
  bool scoreSuppressed = false,
  bool hasLimitationBanner = false,
}) {
  return <String, Object?>{
    'algorithm_version': 'HEALTH_CHECK_V1',
    'as_of_date': '2026-11-10',
    'period_id': periodId,
    'period_name': periodId != null ? 'Periode Uji' : null,
    'evaluation_start_date': periodId != null ? '2026-11-01' : null,
    'evaluation_end_date': periodId != null ? '2026-11-10' : null,
    'readiness_status': readinessStatus,
    'confirmed_days': readinessStatus == 'UNKNOWN' ? 0 : 8,
    'elapsed_days': 10,
    'detail_confirmed_days': readinessStatus == 'UNKNOWN' ? 0 : 7,
    'summary_confirmed_days': readinessStatus == 'UNKNOWN' ? 0 : 1,
    'unconfirmed_days': readinessStatus == 'UNKNOWN' ? 10 : 2,
    'overall_score': overallScore,
    'score_band': scoreBand,
    'score_suppressed': scoreSuppressed,
    'has_limitation_banner': hasLimitationBanner,
    'suppression_reason': scoreSuppressed
        ? 'Data terkonfirmasi belum mencukupi.'
        : null,
    'summary_explanation': 'Ringkasan evaluasi untuk $readinessStatus.',
    'indicators': <Object?>[
      <String, Object?>{
        'key': 'FINANCIAL_CONSISTENCY',
        'title': 'Konsistensi Pencatatan',
        'status': readinessStatus == 'UNKNOWN' ? 'UNAVAILABLE' : 'EVALUATED',
        'score': readinessStatus == 'UNKNOWN' ? null : 80,
        'effective_weight': scoreSuppressed ? null : 0.2,
        'metric_value': readinessStatus == 'UNKNOWN' ? null : 80.0,
        'metric_unit': '%',
        'metric_label': '8 dari 10 hari terkonfirmasi',
        'explanation': 'Catatan harian terjaga.',
        'formula_basis': 'confirmed_days / elapsed_days * 100',
        'limitations': const <String>[],
      },
    ],
    'limitations': const <String>['Berbasis data SAKUVA saja.'],
    'recommendations': <Object?>[
      <String, Object?>{
        'key': 'OPEN_TRACKING',
        'title': 'Konfirmasi hari kosong',
        'description': 'Tandai hari tanpa pengeluaran.',
        'action_target': 'TRACKING',
        'priority': 'MEDIUM',
      },
    ],
  };
}

http.Response _envelopeResponse(Object? data, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(<String, Object?>{
      'success': statusCode < 400,
      'message': 'ok',
      'data': data,
    }),
    statusCode,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

void main() {
  test(
    'SakuvaFinancialApi.getHealthCheck parses contract payload cleanly',
    () async {
      String? requestedPath;
      Map<String, String>? queryParams;
      final SakuvaFinancialApi api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => 'jwt',
          httpClient: MockClient((http.Request req) async {
            requestedPath = req.url.path;
            queryParams = req.url.queryParameters;
            return _envelopeResponse(_healthCheckPayload());
          }),
        ),
      );

      final HealthCheckResult result = await api.getHealthCheck(
        periodId: 'aaaa1111-1111-4111-8111-111111111111',
        asOfDate: '2026-11-10',
      );
      expect(requestedPath, '/api/v1/intelligence/health-check');
      expect(queryParams?['period_id'], 'aaaa1111-1111-4111-8111-111111111111');
      expect(queryParams?['as_of_date'], '2026-11-10');
      expect(result.algorithmVersion, 'HEALTH_CHECK_V1');
      expect(result.readinessStatus, HealthCheckReadinessStatus.sufficient);
      expect(result.overallScore, 78);
      expect(result.scoreBand, 'Cukup Terarah');
    },
  );

  test(
    'HealthCheckController discards stale response on rapid period switch',
    () async {
      const String periodA = 'aaaa1111-1111-4111-8111-111111111111';
      const String periodB = 'bbbb2222-2222-4222-8222-222222222222';
      final Completer<http.Response> delayedA = Completer<http.Response>();

      final SakuvaFinancialApi api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => 'jwt',
          httpClient: MockClient((http.Request req) async {
            if (req.url.path == '/api/v1/periods') {
              return _envelopeResponse(<Object?>[
                <String, Object?>{
                  'id': periodA,
                  'name': 'November 2026',
                  'start_date': '2026-11-01',
                  'end_date': '2026-11-30',
                  'opening_balance': 500000,
                  'status': 'ACTIVE',
                },
                <String, Object?>{
                  'id': periodB,
                  'name': 'Oktober 2026',
                  'start_date': '2026-10-01',
                  'end_date': '2026-10-31',
                  'opening_balance': 400000,
                  'status': 'CLOSED',
                },
              ]);
            }
            if (req.url.queryParameters['period_id'] == periodA) {
              return delayedA.future;
            }
            return _envelopeResponse(
              _healthCheckPayload(
                periodId: periodB,
                readinessStatus: 'LIMITED',
                overallScore: 65,
                scoreBand: 'Cukup Terarah',
                hasLimitationBanner: true,
              ),
            );
          }),
        ),
      );

      final HealthCheckController controller = HealthCheckController(api: api);
      addTearDown(controller.dispose);

      final Future<void> initialFuture = controller.loadInitial();
      await Future<void>.delayed(Duration.zero);

      await controller.selectPeriod(periodB);
      expect(controller.selectedPeriodId, periodB);
      expect(controller.result?.periodId, periodB);
      expect(
        controller.result?.readinessStatus,
        HealthCheckReadinessStatus.limited,
      );

      delayedA.complete(
        _envelopeResponse(
          _healthCheckPayload(periodId: periodA, overallScore: 99),
        ),
      );
      await initialFuture;

      // Stale A response must NOT overwrite B state.
      expect(controller.selectedPeriodId, periodB);
      expect(controller.result?.periodId, periodB);
      expect(controller.result?.overallScore, 65);
    },
  );

  test(
    'HealthCheckController handles empty periods -> UNKNOWN cleanly',
    () async {
      final SakuvaFinancialApi api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => 'jwt',
          httpClient: MockClient((http.Request req) async {
            if (req.url.path == '/api/v1/periods') {
              return _envelopeResponse(const <Object?>[]);
            }
            return _envelopeResponse(
              _healthCheckPayload(
                periodId: null,
                readinessStatus: 'UNKNOWN',
                overallScore: null,
                scoreBand: null,
                scoreSuppressed: true,
              ),
            );
          }),
        ),
      );

      final HealthCheckController controller = HealthCheckController(api: api);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      expect(controller.hasNoPeriod, isTrue);
      expect(
        controller.result?.readinessStatus,
        HealthCheckReadinessStatus.unknown,
      );
      expect(controller.result?.scoreSuppressed, isTrue);
      expect(controller.result?.overallScore, isNull);
    },
  );
}
