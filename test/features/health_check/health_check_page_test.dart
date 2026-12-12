import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/health_check/health_check_page.dart';

const String _periodId = 'aaaa1111-1111-4111-8111-111111111111';

Map<String, Object?> _makeResultJson({
  required String readinessStatus,
  int? overallScore,
  String? scoreBand,
  required bool scoreSuppressed,
  required bool hasLimitationBanner,
  String consistencyStatus = 'EVALUATED',
  String otherStatus = 'EVALUATED',
}) {
  return <String, Object?>{
    'algorithm_version': 'HEALTH_CHECK_V1',
    'as_of_date': '2026-11-10',
    'period_id': _periodId,
    'period_name': 'November 2026',
    'evaluation_start_date': '2026-11-01',
    'evaluation_end_date': '2026-11-10',
    'readiness_status': readinessStatus,
    'confirmed_days': readinessStatus == 'UNKNOWN'
        ? 0
        : (readinessStatus == 'INSUFFICIENT' ? 4 : 8),
    'elapsed_days': 10,
    'detail_confirmed_days': readinessStatus == 'UNKNOWN' ? 0 : 7,
    'summary_confirmed_days': readinessStatus == 'UNKNOWN' ? 0 : 1,
    'unconfirmed_days': readinessStatus == 'UNKNOWN' ? 10 : 2,
    'overall_score': overallScore,
    'score_band': scoreBand,
    'score_suppressed': scoreSuppressed,
    'has_limitation_banner': hasLimitationBanner,
    'suppression_reason': scoreSuppressed
        ? 'Skor belum ditampilkan karena data terkonfirmasi belum cukup.'
        : null,
    'summary_explanation': 'Penjelasan $readinessStatus untuk pengguna.',
    'indicators': <Object?>[
      <String, Object?>{
        'key': 'FINANCIAL_CONSISTENCY',
        'title': 'Konsistensi Pencatatan',
        'status': consistencyStatus,
        'score': consistencyStatus == 'EVALUATED' ? 80 : null,
        'effective_weight': consistencyStatus == 'EVALUATED' && !scoreSuppressed
            ? 0.2
            : null,
        'metric_value': consistencyStatus == 'EVALUATED' ? 80.0 : null,
        'metric_unit': '%',
        'metric_label': '4 dari 10 hari terkonfirmasi',
        'explanation': 'Catatan harian membantu akurasi.',
        'formula_basis': 'confirmed_days / elapsed_days * 100',
        'limitations': const <String>[],
      },
      <String, Object?>{
        'key': 'SPENDING_AWARENESS',
        'title': 'Kesadaran Pengeluaran',
        'status': otherStatus,
        'score': otherStatus == 'EVALUATED' ? 95 : null,
        'effective_weight': otherStatus == 'EVALUATED' && !scoreSuppressed
            ? 0.2
            : null,
        'metric_value': otherStatus == 'EVALUATED' ? 95.0 : null,
        'metric_unit': '%',
        'metric_label': 'Rinci & ringkasan',
        'explanation': 'Pola kategori terlihat.',
        'formula_basis': '(detail + 0.60 * summary) / confirmed * 100',
        'limitations': const <String>[],
      },
      <String, Object?>{
        'key': 'BUDGET_DISCIPLINE',
        'title': 'Kedisiplinan Anggaran',
        'status': otherStatus,
        'score': otherStatus == 'EVALUATED' ? 100 : null,
        'effective_weight': otherStatus == 'EVALUATED' && !scoreSuppressed
            ? 0.2
            : null,
        'metric_value': otherStatus == 'EVALUATED' ? 100.0 : null,
        'metric_unit': '%',
        'metric_label': '1 dari 1 pos <=100%',
        'explanation': 'Sesuai batas anggaran.',
        'formula_basis': 'Rata-rata skor anggaran',
        'limitations': const <String>[
          'Aturan kesehatan memberi skor penuh pada <=100%; peringatan Ritme Saku (BUDGET_EXCEEDED) aktif mulai >=100%.',
        ],
      },
      <String, Object?>{
        'key': 'SAVING_HABIT',
        'title': 'Kebiasaan Menyisihkan Dana',
        'status': otherStatus,
        'score': otherStatus == 'EVALUATED' ? 88 : null,
        'effective_weight': otherStatus == 'EVALUATED' && !scoreSuppressed
            ? 0.2
            : null,
        'metric_value': otherStatus == 'EVALUATED' ? 15.0 : null,
        'metric_unit': '%',
        'metric_label': 'Rasio sisa 15%',
        'explanation': 'Proporsional terhadap uang saku.',
        'formula_basis': '(income - expense) / income',
        'limitations': const <String>['Proksi surplus periode SAKUVA.'],
      },
      <String, Object?>{
        'key': 'EMERGENCY_READINESS',
        'title': 'Kesiapan Dana Cadangan',
        'status': otherStatus,
        'score': otherStatus == 'EVALUATED' ? 60 : null,
        'effective_weight': otherStatus == 'EVALUATED' && !scoreSuppressed
            ? 0.2
            : null,
        'metric_value': otherStatus == 'EVALUATED' ? 7.0 : null,
        'metric_unit': 'hari',
        'metric_label': 'Daya tahan 7 hari',
        'explanation': 'Setara sekitar 7 hari.',
        'formula_basis': 'available_balance / avg_daily_expense',
        'limitations': const <String>['Hanya saldo periode SAKUVA.'],
      },
    ],
    'limitations': const <String>[
      'Evaluasi hanya menggunakan data terkonfirmasi pada periode aktif.',
    ],
    'recommendations': <Object?>[
      <String, Object?>{
        'key': 'KEEP_TRACKING',
        'title': 'Konfirmasi check-in harian',
        'description': 'Tandai hari tanpa pengeluaran di Tracking Harian.',
        'action_target': 'TRACKING',
        'priority': 'HIGH',
      },
    ],
  };
}

SakuvaFinancialApi _mockApi(
  Future<http.Response> Function(http.Request request) handler,
) {
  return SakuvaFinancialApi(
    SakuvaApiClient(
      config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
      tokenProvider: () => 'jwt',
      httpClient: MockClient(handler),
    ),
  );
}

http.Response _jsonResp(Object? data, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(
      statusCode >= 400
          ? <String, Object?>{
              'success': false,
              'message': 'Konflik ringkasan harian.',
              'error_code': 'CONFLICT',
            }
          : <String, Object?>{'success': true, 'message': 'ok', 'data': data},
    ),
    statusCode,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

void main() {
  testWidgets(
    'SUFFICIENT renders score, band, 5 indicators, disclosure, and narrow 360dp without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      String? navigatedRoute;
      final SakuvaFinancialApi api = _mockApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          return _jsonResp(<Object?>[
            <String, Object?>{
              'id': _periodId,
              'name': 'November 2026',
              'start_date': '2026-11-01',
              'end_date': '2026-11-30',
              'opening_balance': 500000,
              'status': 'ACTIVE',
            },
          ]);
        }
        return _jsonResp(
          _makeResultJson(
            readinessStatus: 'SUFFICIENT',
            overallScore: 85,
            scoreBand: 'Kebiasaan Terjaga Baik',
            scoreSuppressed: false,
            hasLimitationBanner: false,
          ),
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: SakuvaTheme.light(),
          home: HealthCheckPage(
            api: api,
            onNavigateToRoute: (route) => navigatedRoute = route,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('health_check_score_card')), findsOneWidget);
      expect(
        find.byKey(const Key('health_check_suppressed_card')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('health_check_limitation_banner')),
        findsNothing,
      );
      expect(find.text('85'), findsOneWidget);
      expect(find.text('Kebiasaan Terjaga Baik'), findsOneWidget);
      expect(find.text('Data Cukup Lengkap'), findsOneWidget);
      expect(find.textContaining('(SUFFICIENT)'), findsNothing);
      expect(
        find.textContaining('confirmed_days / elapsed_days'),
        findsNothing,
      );
      final Finder formulaTile = find.byKey(
        const Key('health_check_formula_financialConsistency'),
      );
      await tester.ensureVisible(formulaTile);
      await tester.pumpAndSettle();
      await tester.tap(formulaTile);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('confirmed_days / elapsed_days'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.textContaining('BUDGET_EXCEEDED'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('BUDGET_EXCEEDED'), findsOneWidget);

      final Finder cta = find.text('Buka Tracking Harian');
      await tester.scrollUntilVisible(
        cta,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(cta);
      await tester.pumpAndSettle();
      final Finder ctaButton = find.ancestor(
        of: cta,
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(tester.getSize(ctaButton).height, greaterThanOrEqualTo(44));
      await tester.tap(ctaButton);
      expect(navigatedRoute, '/app/tracking');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('LIMITED renders qualified score and limitation banner', (
    tester,
  ) async {
    final SakuvaFinancialApi api = _mockApi((request) async {
      if (request.url.path == '/api/v1/periods') {
        return _jsonResp(const <Object?>[]);
      }
      return _jsonResp(
        _makeResultJson(
          readinessStatus: 'LIMITED',
          overallScore: 72,
          scoreBand: 'Cukup Terarah',
          scoreSuppressed: false,
          hasLimitationBanner: true,
        ),
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: SakuvaTheme.light(),
        home: HealthCheckPage(api: api),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('health_check_limitation_banner')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('health_check_score_card')), findsOneWidget);
    expect(find.text('72'), findsOneWidget);
  });

  testWidgets(
    'INSUFFICIENT suppresses overall score while keeping factual FINANCIAL_CONSISTENCY diagnostic',
    (tester) async {
      final SakuvaFinancialApi api = _mockApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          return _jsonResp(const <Object?>[]);
        }
        return _jsonResp(
          _makeResultJson(
            readinessStatus: 'INSUFFICIENT',
            overallScore: null,
            scoreBand: null,
            scoreSuppressed: true,
            hasLimitationBanner: false,
            consistencyStatus: 'EVALUATED',
            otherStatus: 'INSUFFICIENT_DATA',
          ),
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: SakuvaTheme.light(),
          home: HealthCheckPage(api: api),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('health_check_suppressed_card')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('health_check_score_card')), findsNothing);
      expect(find.text('80/100'), findsOneWidget);
      for (final String keyName in <String>[
        'spendingAwareness',
        'budgetDiscipline',
        'savingHabit',
        'emergencyReadiness',
      ]) {
        final Finder tile = find.byKey(Key('health_check_indicator_$keyName'));
        await tester.scrollUntilVisible(
          tile,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.descendant(of: tile, matching: find.text('Data Belum Cukup')),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets('Error state shows retry CTA (>= 44dp) and recovers cleanly', (
    tester,
  ) async {
    int attempts = 0;
    final SakuvaFinancialApi api = _mockApi((request) async {
      if (request.url.path == '/api/v1/periods') {
        return _jsonResp(const <Object?>[]);
      }
      attempts += 1;
      if (attempts == 1) {
        return _jsonResp(null, statusCode: 409);
      }
      return _jsonResp(
        _makeResultJson(
          readinessStatus: 'UNKNOWN',
          overallScore: null,
          scoreBand: null,
          scoreSuppressed: true,
          hasLimitationBanner: false,
          consistencyStatus: 'UNAVAILABLE',
          otherStatus: 'UNAVAILABLE',
        ),
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: SakuvaTheme.light(),
        home: HealthCheckPage(api: api),
      ),
    );
    await tester.pumpAndSettle();

    final Finder retryButton = find.byKey(
      const Key('health_check_error_retry'),
    );
    expect(retryButton, findsOneWidget);
    expect(tester.getSize(retryButton).height, greaterThanOrEqualTo(44));

    await tester.tap(retryButton);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('health_check_suppressed_card')),
      findsOneWidget,
    );
  });

  testWidgets(
    'UNKNOWN suppresses overall score and renders unavailable state without Rp0 coercion',
    (tester) async {
      final SakuvaFinancialApi api = _mockApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          return _jsonResp(const <Object?>[]);
        }
        return _jsonResp(
          _makeResultJson(
            readinessStatus: 'UNKNOWN',
            overallScore: null,
            scoreBand: null,
            scoreSuppressed: true,
            hasLimitationBanner: false,
            consistencyStatus: 'UNAVAILABLE',
            otherStatus: 'UNAVAILABLE',
          ),
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: SakuvaTheme.light(),
          home: HealthCheckPage(api: api),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('health_check_suppressed_card')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('health_check_score_card')), findsNothing);
      expect(find.text('Data Belum Tersedia'), findsOneWidget);
      expect(find.textContaining('(UNKNOWN)'), findsNothing);
      for (final String keyName in <String>[
        'financialConsistency',
        'spendingAwareness',
        'budgetDiscipline',
        'savingHabit',
        'emergencyReadiness',
      ]) {
        final Finder tile = find.byKey(Key('health_check_indicator_$keyName'));
        await tester.scrollUntilVisible(
          tile,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.descendant(of: tile, matching: find.text('Belum Tersedia')),
          findsOneWidget,
        );
      }
    },
  );
}
