import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/api_error.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/financial/models/financial_models.dart';
import 'package:sakuva/features/guidance/guidance_controller.dart';
import 'package:sakuva/features/guidance/guidance_page.dart';
import 'package:sakuva/features/guidance/guidance_presenter.dart';

const String _periodId = '22222222-2222-4222-8222-222222222222';
const String _moduleId = '90000000-0000-4000-8000-000000000001';
const String _lessonBudget = 'a0000000-0000-4000-8000-000000000001';
const String _lessonTracking = 'a0000000-0000-4000-8000-000000000002';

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

SakuvaFinancialApi _buildApi(
  Future<http.Response> Function(http.Request request) handler,
) {
  return SakuvaFinancialApi(
    SakuvaApiClient(
      config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
      tokenProvider: () => 'synthetic-jwt',
      httpClient: MockClient(handler),
    ),
  );
}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: SakuvaTheme.light(),
    home: Scaffold(body: child),
  );
}

void main() {
  test('F5-01 models fail closed on quiz_questions, applied status, and unlisted action targets', () {
    expect(
      () => parseGuidanceActionTarget('https://evil.invalid'),
      throwsA(isA<InvalidResponseApiException>()),
    );
    expect(
      () => parseLearningCompletionStatus('applied'),
      throwsA(isA<InvalidResponseApiException>()),
    );
    expect(
      () => LessonDetailItem.fromJson(<String, dynamic>{
        'id': _lessonBudget,
        'module_id': _moduleId,
        'title': 'Panduan',
        'content': 'Isi',
        'sequence_number': 1,
        'action_target': 'BUDGETS',
        'context_mappings': const <Object?>[],
        'quiz_questions': const <Object?>[],
      }),
      throwsA(isA<InvalidResponseApiException>()),
    );
  });

  test('resolveGuidanceActionRoute maps only allowlisted internal routes and returns null for NONE', () {
    expect(
      resolveGuidanceActionRoute(GuidanceActionTarget.budgets)?.route,
      '/app/budgets',
    );
    expect(
      resolveGuidanceActionRoute(GuidanceActionTarget.tracking)?.route,
      '/app/tracking',
    );
    expect(
      resolveGuidanceActionRoute(GuidanceActionTarget.transactions)?.route,
      '/app/transactions',
    );
    expect(
      resolveGuidanceActionRoute(GuidanceActionTarget.forecast)?.route,
      '/app/forecast',
    );
    expect(
      resolveGuidanceActionRoute(GuidanceActionTarget.insights)?.route,
      '/app/insights',
    );
    expect(resolveGuidanceActionRoute(GuidanceActionTarget.none), isNull);
  });

  test(
    'GuidanceController monotonic load tokens ignore stale period responses',
    () async {
      final Completer<http.Response> slowPeriodA = Completer<http.Response>();
      const String periodB = '33333333-3333-4333-8333-333333333333';

      final SakuvaFinancialApi api = _buildApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          return _jsonOk(<Object?>[
            <String, Object?>{
              'id': _periodId,
              'name': 'Periode A',
              'start_date': '2026-11-01',
              'end_date': '2026-11-30',
              'opening_balance': 500000,
              'status': 'ACTIVE',
            },
            <String, Object?>{
              'id': periodB,
              'name': 'Periode B',
              'start_date': '2026-10-01',
              'end_date': '2026-10-31',
              'opening_balance': 400000,
              'status': 'CLOSED',
            },
          ]);
        }
        if (request.url.path == '/api/v1/learning/contextual') {
          if (request.url.queryParameters['period_id'] == _periodId) {
            return slowPeriodA.future;
          }
          return _jsonOk(<Object?>[
            <String, Object?>{
              'lesson_id': _lessonTracking,
              'module_id': _moduleId,
              'title': 'Panduan Periode B',
              'summary': 'Ringkasan B',
              'matched_context': <String, Object?>{
                'context_type': 'FORECAST_QUALITY',
                'context_key': 'INSUFFICIENT',
                'reason': 'Data belum cukup pada Periode B.',
              },
              'action_target': 'TRACKING',
              'completion_status': null,
            },
          ]);
        }
        return _jsonOk(const <Object?>[]);
      });

      final GuidanceController controller = GuidanceController(api: api);
      addTearDown(controller.dispose);

      final Future<void> firstLoad = controller.loadInitial();
      await Future<void>.delayed(Duration.zero);
      await controller.selectPeriod(periodB);

      slowPeriodA.complete(
        _jsonOk(<Object?>[
          <String, Object?>{
            'lesson_id': _lessonBudget,
            'module_id': _moduleId,
            'title': 'Panduan Stale Periode A',
            'summary': 'Stale',
            'matched_context': <String, Object?>{
              'context_type': 'BEHAVIOR_RULE',
              'context_key': 'BUDGET_EXCEEDED',
              'reason': 'Stale',
            },
            'action_target': 'BUDGETS',
            'completion_status': null,
          },
        ]),
      );
      await firstLoad;

      expect(controller.selectedPeriodId, periodB);
      expect(controller.contextualGuidance.length, 1);
      expect(controller.contextualGuidance.first.title, 'Panduan Periode B');
    },
  );

  testWidgets(
    'GuidancePage renders contextual guides, opens detail, triggers allowlisted action_target, marks read/completed, and has zero quiz UI',
    (tester) async {
      final List<String> navigatedRoutes = <String>[];
      final List<Map<String, dynamic>> postedProgress =
          <Map<String, dynamic>>[];

      final SakuvaFinancialApi api = _buildApi((request) async {
        switch (request.url.path) {
          case '/api/v1/periods':
            return _jsonOk(<Object?>[
              <String, Object?>{
                'id': _periodId,
                'name': 'November 2026',
                'start_date': '2026-11-01',
                'end_date': '2026-11-30',
                'opening_balance': 500000,
                'status': 'ACTIVE',
              },
            ]);
          case '/api/v1/learning/contextual':
            return _jsonOk(<Object?>[
              <String, Object?>{
                'lesson_id': _lessonBudget,
                'module_id': _moduleId,
                'title': 'Menata Ulang Anggaran',
                'summary': 'Langkah praktis menata ulang anggaran periode ini.',
                'matched_context': <String, Object?>{
                  'context_type': 'BEHAVIOR_RULE',
                  'context_key': 'BUDGET_EXCEEDED',
                  'reason': 'Pengeluaran telah melampaui batas anggaran.',
                },
                'action_target': 'BUDGETS',
                'completion_status': null,
              },
            ]);
          case '/api/v1/learning/modules':
            return _jsonOk(<Object?>[
              <String, Object?>{
                'id': _moduleId,
                'title': 'Dasar Mengatur Uang Saku',
                'description': 'Panduan ringkas pengelolaan uang saku.',
                'is_published': true,
                'created_at': '2026-11-20T08:00:00+00:00',
              },
            ]);
          case '/api/v1/learning/progress':
            return _jsonOk(const <Object?>[]);
          case '/api/v1/learning/lessons/$_lessonBudget':
            return _jsonOk(<String, Object?>{
              'id': _lessonBudget,
              'module_id': _moduleId,
              'title': 'Menata Ulang Anggaran',
              'content': 'Isi lengkap panduan menata ulang anggaran harian.',
              'sequence_number': 1,
              'action_target': 'BUDGETS',
              'context_mappings': <Object?>[
                <String, Object?>{
                  'context_type': 'BEHAVIOR_RULE',
                  'context_key': 'BUDGET_EXCEEDED',
                },
              ],
            });
          case '/api/v1/learning/lessons/$_lessonBudget/complete':
            final Map<String, dynamic> body =
                jsonDecode(request.body) as Map<String, dynamic>;
            postedProgress.add(body);
            final String status = body['completion_status'] as String;
            return _jsonOk(<String, Object?>{
              'lesson_id': _lessonBudget,
              'completion_status': status,
              'completed_at': status == 'completed'
                  ? '2026-11-24T12:00:00+00:00'
                  : null,
            });
          default:
            return _jsonOk(const <Object?>[]);
        }
      });

      await tester.pumpWidget(
        _wrap(GuidancePage(api: api, onNavigateToRoute: navigatedRoutes.add)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Panduan Saku'), findsOneWidget);
      expect(find.text('Menata Ulang Anggaran'), findsOneWidget);
      expect(find.text('Dasar Mengatur Uang Saku'), findsOneWidget);
      expect(find.textContaining('Kuis'), findsNothing);

      // Action target routes to allowlisted /app/budgets
      final Finder actionBtn = find.byKey(
        const Key('guidance_action_$_lessonBudget'),
      );
      expect(tester.getSize(actionBtn).height, greaterThanOrEqualTo(44));
      await tester.ensureVisible(actionBtn);
      await tester.tap(actionBtn);
      await tester.pumpAndSettle();
      expect(navigatedRoutes, <String>['/app/budgets']);

      // Open lesson detail
      final Finder openBtn = find.byKey(
        const Key('guidance_open_$_lessonBudget'),
      );
      await tester.ensureVisible(openBtn);
      await tester.tap(openBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('guidance_detail_card')), findsOneWidget);
      expect(
        find.text('Isi lengkap panduan menata ulang anggaran harian.'),
        findsOneWidget,
      );

      // Mark read then completed
      final Finder readBtn = find.byKey(const Key('guidance_detail_mark_read'));
      await tester.ensureVisible(readBtn);
      await tester.tap(readBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('Panduan berhasil ditandai sudah dibaca.'),
        findsOneWidget,
      );

      final Finder completeBtn = find.byKey(
        const Key('guidance_detail_mark_complete'),
      );
      await tester.ensureVisible(completeBtn);
      await tester.tap(completeBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('Panduan berhasil ditandai selesai dipelajari.'),
        findsOneWidget,
      );
      expect(
        postedProgress.map((item) => item['completion_status']).toList(),
        <String>['read', 'completed'],
      );
      // Monotonic Detail Panduan UI: completed hides redundant buttons and renders badge
      expect(find.byKey(const Key('guidance_detail_mark_read')), findsNothing);
      expect(
        find.byKey(const Key('guidance_detail_mark_complete')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('guidance_detail_completed_badge')),
        findsOneWidget,
      );
    },
  );

  testWidgets('GuidancePage renders empty and error states gracefully', (
    tester,
  ) async {
    final SakuvaFinancialApi emptyApi = _buildApi((request) async {
      return _jsonOk(const <Object?>[]);
    });

    await tester.pumpWidget(_wrap(GuidancePage(api: emptyApi)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('guidance_empty_contextual')), findsOneWidget);

    final SakuvaFinancialApi errorApi = _buildApi((request) async {
      return http.Response(
        jsonEncode(<String, Object?>{
          'success': false,
          'error_code': 'UPSTREAM_UNAVAILABLE',
          'message': 'Layanan sedang sibuk.',
        }),
        502,
        headers: const <String, String>{'content-type': 'application/json'},
      );
    });

    await tester.pumpWidget(_wrap(GuidancePage(api: errorApi)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('guidance_load_error_banner')), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });

  testWidgets(
    'GuidancePage expands published module lessons and opens lesson detail without contextual triggers',
    (tester) async {
      const String modId = '90000000-0000-4000-8000-000000000001';
      const String lessonId = 'a0000000-0000-4000-8000-000000000001';
      final SakuvaFinancialApi api = _buildApi((request) async {
        final String path = request.url.path;
        if (path == '/api/v1/periods') {
          return _jsonOk(const <Object?>[]);
        }
        if (path == '/api/v1/learning/contextual' ||
            path == '/api/v1/learning/progress') {
          return _jsonOk(const <Object?>[]);
        }
        if (path == '/api/v1/learning/modules') {
          return _jsonOk(<Object?>[
            <String, Object?>{
              'id': modId,
              'title': 'Strategi Anggaran',
              'description': 'Materi dasar anggaran.',
              'is_published': true,
              'created_at': '2026-12-01T00:00:00Z',
            },
          ]);
        }
        if (path == '/api/v1/learning/modules/$modId/lessons') {
          return _jsonOk(<Object?>[
            <String, Object?>{
              'id': lessonId,
              'module_id': modId,
              'title': 'Evaluasi Batas 100%',
              'sequence_number': 1,
              'action_target': 'BUDGETS',
              'completion_status': 'read',
            },
          ]);
        }
        if (path == '/api/v1/learning/lessons/$lessonId') {
          return _jsonOk(<String, Object?>{
            'id': lessonId,
            'module_id': modId,
            'title': 'Evaluasi Batas 100%',
            'content': 'Konten detail evaluasi anggaran.',
            'sequence_number': 1,
            'action_target': 'BUDGETS',
            'context_mappings': const <Object?>[],
          });
        }
        return _jsonOk(const <Object?>[]);
      });

      await tester.pumpWidget(_wrap(GuidancePage(api: api)));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('guidance_empty_contextual')),
        findsOneWidget,
      );
      final Finder toggleBtn = find.byKey(
        const Key(
          'guidance_module_toggle_90000000-0000-4000-8000-000000000001',
        ),
      );
      await tester.ensureVisible(toggleBtn);
      await tester.tap(toggleBtn);
      await tester.pumpAndSettle();

      expect(find.text('1. Evaluasi Batas 100%'), findsOneWidget);

      final Finder openBtn = find.byKey(
        const Key(
          'guidance_module_lesson_open_a0000000-0000-4000-8000-000000000001',
        ),
      );
      await tester.ensureVisible(openBtn);
      await tester.tap(openBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('guidance_detail_card')), findsOneWidget);
      expect(find.text('Konten detail evaluasi anggaran.'), findsOneWidget);
    },
  );
}
