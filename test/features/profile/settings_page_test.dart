import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/financial/models/financial_models.dart';
import 'package:sakuva/features/profile/consent_gate.dart';
import 'package:sakuva/features/profile/onboarding_controller.dart';
import 'package:sakuva/features/profile/settings_controller.dart';
import 'package:sakuva/features/profile/settings_page.dart';

const String _kPeriodA = '22222222-2222-4222-8222-222222222221';
const String _kPeriodB = '22222222-2222-4222-8222-222222222222';
const String _kCatFood = '33333333-3333-4333-8333-333333333331';
const String _kCatCustom = '33333333-3333-4333-8333-333333333332';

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

Map<String, dynamic> _profileJson({
  String displayName = 'Alya',
  String educationLevel = 'Mahasiswa',
  String ageGroup = '19-20',
}) {
  return <String, dynamic>{
    'id': '11111111-1111-4111-8111-111111111111',
    'display_name': displayName,
    'education_level': educationLevel,
    'age_group': ageGroup,
    'created_at': '2026-11-01T00:00:00Z',
  };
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

Map<String, dynamic> _consentJson({
  String id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
  String consentType = 'privacy_notice',
}) {
  return <String, dynamic>{
    'id': id,
    'consent_type': consentType,
    'status': 'accepted',
    'policy_version': '1.0',
    'recorded_at': '2026-11-01T01:00:00Z',
  };
}

void main() {
  group('SettingsController validation and CRUD', () {
    test('rejects invalid profile (including non-canonical education_level), negative/decimal opening_balance, bad dates, and >100-char category names with zero HTTP calls', () async {
      var httpCalls = 0;
      final api = _buildApi((request) async {
        httpCalls += 1;
        return _errorResponse(
          statusCode: 500,
          errorCode: 'UNEXPECTED',
          message: 'Should not have been called',
        );
      });

      final consentController = ConsentGateController(api);
      final controller = SettingsController(
        api: api,
        consentController: consentController,
      );
      addTearDown(() {
        controller.dispose();
        consentController.dispose();
      });

      // Profile validation
      expect(
        await controller.updateProfile(
          displayName: '   ',
          educationLevel: 'Mahasiswa',
          ageGroup: '19-20',
        ),
        isFalse,
      );
      expect(
        await controller.updateProfile(
          displayName: 'a' * 121,
          educationLevel: 'Mahasiswa',
          ageGroup: '19-20',
        ),
        isFalse,
      );
      expect(
        await controller.updateProfile(
          displayName: 'Alya',
          educationLevel: 'S2 Doktor',
          ageGroup: '19-20',
        ),
        isFalse,
      );
      expect(
        await controller.updateProfile(
          displayName: 'Alya',
          educationLevel: 'Mahasiswa',
          ageGroup: '99+',
        ),
        isFalse,
      );

      // Period validation (negative & decimal opening balance, bad dates, range)
      for (final badBalance in const <String>[
        '',
        '-1000',
        '-5000',
        '100.5',
        '100,5',
        'abc',
      ]) {
        expect(
          await controller.createPeriod(
            name: 'Desember 2026',
            startDate: '2026-12-01',
            endDate: '2026-12-31',
            openingBalanceInput: badBalance,
          ),
          isFalse,
          reason: 'badBalance=$badBalance',
        );
      }
      expect(
        await controller.createPeriod(
          name: 'Desember 2026',
          startDate: '2026-12-31',
          endDate: '2026-12-01',
          openingBalanceInput: '0',
        ),
        isFalse,
      );
      expect(
        await controller.createPeriod(
          name: 'Februari',
          startDate: '2026-02-30',
          endDate: '2026-03-01',
          openingBalanceInput: '0',
        ),
        isFalse,
      );
      expect(
        await controller.updatePeriod(
          periodId: _kPeriodA,
          name: 'Valid',
          startDate: '2026-11-01',
          endDate: '2026-11-30',
          openingBalanceInput: '0',
          status: 'INVALID_STATUS',
        ),
        isFalse,
      );

      // Category validation (blank & > 100 chars)
      expect(
        await controller.createCategory(
          name: '   ',
          transactionType: CategoryTransactionType.expense,
        ),
        isFalse,
      );
      expect(
        await controller.createCategory(
          name: 'k' * 101,
          transactionType: CategoryTransactionType.income,
        ),
        isFalse,
      );
      expect(
        await controller.updateCategory(
          categoryId: _kCatCustom,
          name: 'k' * 101,
          transactionType: CategoryTransactionType.expense,
        ),
        isFalse,
      );

      expect(httpCalls, 0);
    });

    test('supports Period CRUD (accepting 0 opening_balance, CLOSED/ARCHIVED update, 409 overlap, 204 delete) and Category CRUD (201, 200 omitting null is_active, 204 deactivate)', () async {
      Map<String, dynamic>? lastPeriodPost;
      Map<String, dynamic>? lastPeriodPut;
      Map<String, dynamic>? lastCatPut;
      var overlapConflict = false;
      var periodsData = <Map<String, dynamic>>[];
      var categoriesData = <Map<String, dynamic>>[
        _categoryJson(id: _kCatCustom, name: 'Buku'),
      ];

      final api = _buildApi((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v1/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _profileJson(),
          });
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/periods') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': periodsData,
          });
        }
        if (request.method == 'POST' && request.url.path == '/api/v1/periods') {
          if (overlapConflict) {
            return _errorResponse(
              statusCode: 409,
              errorCode: 'CONFLICT',
              message: 'Financial period dates overlap an existing period',
            );
          }
          lastPeriodPost = jsonDecode(request.body) as Map<String, dynamic>;
          periodsData = <Map<String, dynamic>>[
            _periodJson(
              id: _kPeriodA,
              name: lastPeriodPost!['name'] as String,
              startDate: lastPeriodPost!['start_date'] as String,
              endDate: lastPeriodPost!['end_date'] as String,
              openingBalance: lastPeriodPost!['opening_balance'] as int,
            ),
          ];
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': periodsData.first,
          }, statusCode: 201);
        }
        if (request.method == 'PUT' &&
            request.url.path == '/api/v1/periods/$_kPeriodA') {
          lastPeriodPut = jsonDecode(request.body) as Map<String, dynamic>;
          periodsData = <Map<String, dynamic>>[
            _periodJson(
              id: _kPeriodA,
              name: lastPeriodPut!['name'] as String,
              startDate: lastPeriodPut!['start_date'] as String,
              endDate: lastPeriodPut!['end_date'] as String,
              openingBalance: lastPeriodPut!['opening_balance'] as int,
              status: lastPeriodPut!['status'] as String,
            ),
          ];
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Updated',
            'data': periodsData.first,
          });
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/api/v1/periods/$_kPeriodA') {
          periodsData = <Map<String, dynamic>>[];
          return http.Response('', 204);
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/categories') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': categoriesData,
          });
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/categories') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final created = _categoryJson(
            id: _kCatFood,
            name: body['name'] as String,
            transactionType: body['transaction_type'] as String,
          );
          categoriesData = <Map<String, dynamic>>[...categoriesData, created];
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': created,
          }, statusCode: 201);
        }
        if (request.method == 'PUT' &&
            request.url.path == '/api/v1/categories/$_kCatCustom') {
          lastCatPut = jsonDecode(request.body) as Map<String, dynamic>;
          categoriesData = <Map<String, dynamic>>[
            _categoryJson(
              id: _kCatCustom,
              name: lastCatPut!['name'] as String,
              transactionType: lastCatPut!['transaction_type'] as String,
            ),
          ];
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Updated',
            'data': categoriesData.first,
          });
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/api/v1/categories/$_kCatCustom') {
          categoriesData = <Map<String, dynamic>>[
            _categoryJson(id: _kCatCustom, name: 'Buku', isActive: false),
          ];
          return http.Response('', 204);
        }
        return _errorResponse(
          statusCode: 404,
          errorCode: 'NOT_FOUND',
          message: 'Unexpected',
        );
      });

      final consentController = ConsentGateController(api);
      final controller = SettingsController(
        api: api,
        consentController: consentController,
      );
      addTearDown(() {
        controller.dispose();
        consentController.dispose();
      });

      // 0 opening balance accepted
      expect(
        await controller.createPeriod(
          name: 'Desember 2026',
          startDate: '2026-12-01',
          endDate: '2026-12-31',
          openingBalanceInput: '0',
        ),
        isTrue,
      );
      expect(lastPeriodPost!['opening_balance'], 0);
      expect(controller.periods.single.openingBalance, 0);

      // Update period status to ARCHIVED
      expect(
        await controller.updatePeriod(
          periodId: _kPeriodA,
          name: 'Desember 2026 Arsip',
          startDate: '2026-12-01',
          endDate: '2026-12-31',
          openingBalanceInput: 'Rp 250.000',
          status: 'ARCHIVED',
        ),
        isTrue,
      );
      expect(lastPeriodPut!['status'], 'ARCHIVED');
      expect(lastPeriodPut!['opening_balance'], 250000);

      // 409 overlap
      overlapConflict = true;
      expect(
        await controller.createPeriod(
          name: 'Overlap',
          startDate: '2026-12-10',
          endDate: '2027-01-10',
          openingBalanceInput: '0',
        ),
        isFalse,
      );
      expect(controller.mutationErrorMessage, contains('konflik data'));

      // Unlinked delete (204)
      expect(await controller.deletePeriod(_kPeriodA), isTrue);
      expect(controller.periods, isEmpty);

      // Category create, update (omitting null is_active), soft deactivate (204)
      expect(
        await controller.createCategory(
          name: 'Alat Tulis',
          transactionType: CategoryTransactionType.expense,
        ),
        isTrue,
      );
      expect(
        await controller.updateCategory(
          categoryId: _kCatCustom,
          name: 'Buku Kuliah',
          transactionType: CategoryTransactionType.expense,
        ),
        isTrue,
      );
      expect(lastCatPut!.containsKey('is_active'), isFalse);

      expect(await controller.deactivateCategory(_kCatCustom), isTrue);
      expect(controller.categories.single.isActive, isFalse);
    });
  });

  group('SettingsController P2 pagination, stale snapshots, and independent retries', () {
    test('periods loader: <100 early stop with deduplication, page-10 truncation, and initial page-2 500 fail-closed error (no silent partial data)', () async {
      // 1) Early stop + dedup
      final pages1 = <int>[];
      final api1 = _buildApi((request) async {
        final page = int.parse(request.url.queryParameters['page'] ?? '1');
        pages1.add(page);
        if (page == 1) {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': List<Map<String, dynamic>>.generate(
              100,
              (i) => _periodJson(id: 'p-$i', name: 'P$i'),
            ),
          });
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <Map<String, dynamic>>[
            _periodJson(id: 'p-99', name: 'P99 dup'),
            _periodJson(id: 'p-100', name: 'P100'),
          ],
        });
      });
      final c1Consent = ConsentGateController(api1);
      final c1 = SettingsController(api: api1, consentController: c1Consent);
      addTearDown(() {
        c1.dispose();
        c1Consent.dispose();
      });
      expect(await c1.loadPeriods(), isTrue);
      expect(pages1, <int>[1, 2]);
      expect(c1.periods, hasLength(101));
      expect(c1.isPeriodsTruncated, isFalse);

      // 2) Page-10 truncation
      final pages2 = <int>[];
      final api2 = _buildApi((request) async {
        final page = int.parse(request.url.queryParameters['page'] ?? '1');
        pages2.add(page);
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': List<Map<String, dynamic>>.generate(
            100,
            (i) => _periodJson(id: 'p-$page-$i', name: 'P$page-$i'),
          ),
        });
      });
      final c2Consent = ConsentGateController(api2);
      final c2 = SettingsController(api: api2, consentController: c2Consent);
      addTearDown(() {
        c2.dispose();
        c2Consent.dispose();
      });
      expect(await c2.loadPeriods(), isTrue);
      expect(pages2, List<int>.generate(10, (i) => i + 1));
      expect(c2.periods, hasLength(1000));
      expect(c2.isPeriodsTruncated, isTrue);
      expect(c2.hasTruncatedData, isTrue);

      // 3) Initial page-2 500 fails closed with zero partial data committed
      final api3 = _buildApi((request) async {
        final page = int.parse(request.url.queryParameters['page'] ?? '1');
        if (page == 1) {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': List<Map<String, dynamic>>.generate(
              100,
              (i) => _periodJson(id: 'p-$i', name: 'P$i'),
            ),
          });
        }
        return _errorResponse(
          statusCode: 500,
          errorCode: 'INTERNAL_SERVER_ERROR',
          message: 'Period page 2 failed',
        );
      });
      final c3Consent = ConsentGateController(api3);
      final c3 = SettingsController(api: api3, consentController: c3Consent);
      addTearDown(() {
        c3.dispose();
        c3Consent.dispose();
      });
      expect(await c3.loadPeriods(), isFalse);
      expect(c3.periods, isEmpty);
      expect(c3.isPeriodsStale, isFalse);
      expect(c3.periodsErrorMessage, isNotNull);
    });

    test('categories loader: <100 early stop with deduplication, page-10 truncation, and initial page-2 500 fail-closed error (no silent partial data)', () async {
      // 1) Early stop + dedup
      final pages1 = <int>[];
      final api1 = _buildApi((request) async {
        final page = int.parse(request.url.queryParameters['page'] ?? '1');
        pages1.add(page);
        if (page == 1) {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': List<Map<String, dynamic>>.generate(
              100,
              (i) => _categoryJson(id: 'c-$i', name: 'C$i'),
            ),
          });
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <Map<String, dynamic>>[
            _categoryJson(id: 'c-99', name: 'C99 dup'),
            _categoryJson(id: 'c-100', name: 'C100'),
          ],
        });
      });
      final c1Consent = ConsentGateController(api1);
      final c1 = SettingsController(api: api1, consentController: c1Consent);
      addTearDown(() {
        c1.dispose();
        c1Consent.dispose();
      });
      expect(await c1.loadCategories(), isTrue);
      expect(pages1, <int>[1, 2]);
      expect(c1.categories, hasLength(101));
      expect(c1.isCategoriesTruncated, isFalse);

      // 2) Page-10 truncation
      final pages2 = <int>[];
      final api2 = _buildApi((request) async {
        final page = int.parse(request.url.queryParameters['page'] ?? '1');
        pages2.add(page);
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': List<Map<String, dynamic>>.generate(
            100,
            (i) => _categoryJson(id: 'c-$page-$i', name: 'C$page-$i'),
          ),
        });
      });
      final c2Consent = ConsentGateController(api2);
      final c2 = SettingsController(api: api2, consentController: c2Consent);
      addTearDown(() {
        c2.dispose();
        c2Consent.dispose();
      });
      expect(await c2.loadCategories(), isTrue);
      expect(pages2, List<int>.generate(10, (i) => i + 1));
      expect(c2.categories, hasLength(1000));
      expect(c2.isCategoriesTruncated, isTrue);

      // 3) Initial page-2 500 fails closed with zero partial data committed
      final api3 = _buildApi((request) async {
        final page = int.parse(request.url.queryParameters['page'] ?? '1');
        if (page == 1) {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': List<Map<String, dynamic>>.generate(
              100,
              (i) => _categoryJson(id: 'c-$i', name: 'C$i'),
            ),
          });
        }
        return _errorResponse(
          statusCode: 500,
          errorCode: 'INTERNAL_SERVER_ERROR',
          message: 'Category page 2 failed',
        );
      });
      final c3Consent = ConsentGateController(api3);
      final c3 = SettingsController(api: api3, consentController: c3Consent);
      addTearDown(() {
        c3.dispose();
        c3Consent.dispose();
      });
      expect(await c3.loadCategories(), isFalse);
      expect(c3.categories, isEmpty);
      expect(c3.isCategoriesStale, isFalse);
      expect(c3.categoriesErrorMessage, isNotNull);
    });

    test('periods independent retry: invokes only periods loader, retains stale snapshot without partial merge on failure, guards stale in-flight retries, and atomically replaces on success', () async {
      var profileCalls = 0;
      var categoryCalls = 0;
      var periodLoadMode =
          'initial'; // 'initial' | 'failPage2' | 'slowOld' | 'fresh'
      final slowRetryReached = Completer<void>();
      final slowRetryCompleter = Completer<http.Response>();

      final api = _buildApi((request) async {
        if (request.url.path == '/api/v1/profile') {
          profileCalls += 1;
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _profileJson(),
          });
        }
        if (request.url.path == '/api/v1/categories') {
          categoryCalls += 1;
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _categoryJson(id: _kCatFood, name: 'Makan'),
            ],
          });
        }
        final page = int.parse(request.url.queryParameters['page'] ?? '1');
        if (periodLoadMode == 'initial') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _periodJson(id: _kPeriodA, name: 'Snapshot Lama'),
            ],
          });
        }
        if (periodLoadMode == 'failPage2') {
          if (page == 1) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': List<Map<String, dynamic>>.generate(
                100,
                (i) => _periodJson(id: 'partial-$i', name: 'Partial $i'),
              ),
            });
          }
          return _errorResponse(
            statusCode: 500,
            errorCode: 'INTERNAL_SERVER_ERROR',
            message: 'Page 2 failure',
          );
        }
        if (periodLoadMode == 'slowOld') {
          slowRetryReached.complete();
          return slowRetryCompleter.future;
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <Map<String, dynamic>>[
            _periodJson(id: _kPeriodB, name: 'Snapshot Terbaru'),
          ],
        });
      });

      final consent = ConsentGateController(api);
      final ctrl = SettingsController(api: api, consentController: consent);
      addTearDown(() {
        ctrl.dispose();
        consent.dispose();
      });

      await ctrl.loadInitial();
      expect(profileCalls, 1);
      expect(categoryCalls, 1);
      expect(ctrl.periods.single.id, _kPeriodA);
      expect(ctrl.isPeriodsStale, isFalse);

      // Failed independent retry -> retains prior snapshot without merging partial page 1, marks stale
      periodLoadMode = 'failPage2';
      expect(await ctrl.loadPeriods(), isFalse);
      expect(profileCalls, 1);
      expect(categoryCalls, 1);
      expect(ctrl.periods, hasLength(1));
      expect(ctrl.periods.single.id, _kPeriodA);
      expect(ctrl.isPeriodsStale, isTrue);
      expect(ctrl.periodsErrorMessage, isNotNull);

      // Overlapping superseded retry vs newer successful retry
      periodLoadMode = 'slowOld';
      final supersededRetry = ctrl.loadPeriods();
      await slowRetryReached.future;
      // Stale snapshot & stale flag remain preserved while retry is in flight
      expect(ctrl.periods.single.id, _kPeriodA);
      expect(ctrl.isPeriodsStale, isTrue);

      periodLoadMode = 'fresh';
      expect(await ctrl.loadPeriods(), isTrue);
      expect(ctrl.periods.single.id, _kPeriodB);
      expect(ctrl.isPeriodsStale, isFalse);
      expect(ctrl.periodsErrorMessage, isNull);

      // Complete older superseded retry with stale data -> discarded cleanly
      slowRetryCompleter.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <Map<String, dynamic>>[
            _periodJson(id: 'stale-old', name: 'Stale Old'),
          ],
        }),
      );
      expect(await supersededRetry, isFalse);
      expect(ctrl.periods.single.id, _kPeriodB);
      expect(ctrl.isPeriodsStale, isFalse);
      expect(profileCalls, 1);
      expect(categoryCalls, 1);
    });

    test('categories independent retry: invokes only categories loader, retains stale snapshot without partial merge on failure, guards stale in-flight retries, and atomically replaces on success', () async {
      var profileCalls = 0;
      var periodCalls = 0;
      var catLoadMode = 'initial';
      final slowRetryReached = Completer<void>();
      final slowRetryCompleter = Completer<http.Response>();

      final api = _buildApi((request) async {
        if (request.url.path == '/api/v1/profile') {
          profileCalls += 1;
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _profileJson(),
          });
        }
        if (request.url.path == '/api/v1/periods') {
          periodCalls += 1;
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _periodJson(id: _kPeriodA, name: 'Nov'),
            ],
          });
        }
        final page = int.parse(request.url.queryParameters['page'] ?? '1');
        if (catLoadMode == 'initial') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _categoryJson(id: _kCatFood, name: 'Kategori Lama'),
            ],
          });
        }
        if (catLoadMode == 'failPage2') {
          if (page == 1) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': List<Map<String, dynamic>>.generate(
                100,
                (i) => _categoryJson(id: 'partial-c-$i', name: 'Partial $i'),
              ),
            });
          }
          return _errorResponse(
            statusCode: 500,
            errorCode: 'INTERNAL_SERVER_ERROR',
            message: 'Categories page 2 failure',
          );
        }
        if (catLoadMode == 'slowOld') {
          slowRetryReached.complete();
          return slowRetryCompleter.future;
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <Map<String, dynamic>>[
            _categoryJson(id: _kCatCustom, name: 'Kategori Terbaru'),
          ],
        });
      });

      final consent = ConsentGateController(api);
      final ctrl = SettingsController(api: api, consentController: consent);
      addTearDown(() {
        ctrl.dispose();
        consent.dispose();
      });

      await ctrl.loadInitial();
      expect(profileCalls, 1);
      expect(periodCalls, 1);
      expect(ctrl.categories.single.id, _kCatFood);

      // Failed retry retains prior snapshot without merging partial page 1
      catLoadMode = 'failPage2';
      expect(await ctrl.loadCategories(), isFalse);
      expect(profileCalls, 1);
      expect(periodCalls, 1);
      expect(ctrl.categories, hasLength(1));
      expect(ctrl.categories.single.id, _kCatFood);
      expect(ctrl.isCategoriesStale, isTrue);
      expect(ctrl.categoriesErrorMessage, isNotNull);

      // Superseded slow retry vs fresh retry
      catLoadMode = 'slowOld';
      final supersededRetry = ctrl.loadCategories();
      await slowRetryReached.future;
      expect(ctrl.isCategoriesStale, isTrue);

      catLoadMode = 'fresh';
      expect(await ctrl.loadCategories(), isTrue);
      expect(ctrl.categories.single.id, _kCatCustom);
      expect(ctrl.isCategoriesStale, isFalse);
      expect(ctrl.categoriesErrorMessage, isNull);

      slowRetryCompleter.complete(
        _errorResponse(
          statusCode: 500,
          errorCode: 'INTERNAL_SERVER_ERROR',
          message: 'Stale error',
        ),
      );
      expect(await supersededRetry, isFalse);
      expect(ctrl.categories.single.id, _kCatCustom);
      expect(ctrl.isCategoriesStale, isFalse);
      expect(ctrl.categoriesErrorMessage, isNull);
      expect(profileCalls, 1);
      expect(periodCalls, 1);
    });
  });

  group('SettingsController 3-outcome, P1 disposal for periods/categories, and single-flight', () {
    test('3-outcome refresh failure on period & category writes confirms persistence without consent refresh', () async {
      var consentCalls = 0;
      var periodGets = 0;
      var catGets = 0;

      final api = _buildApi((request) async {
        if (request.url.path == '/api/v1/consents') {
          consentCalls += 1;
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/periods') {
          periodGets += 1;
          return _errorResponse(
            statusCode: 500,
            errorCode: 'INTERNAL_SERVER_ERROR',
            message: 'Reload failed',
          );
        }
        if (request.method == 'POST' && request.url.path == '/api/v1/periods') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': _periodJson(id: _kPeriodA, name: 'Desember'),
          }, statusCode: 201);
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/categories') {
          catGets += 1;
          return _errorResponse(
            statusCode: 500,
            errorCode: 'INTERNAL_SERVER_ERROR',
            message: 'Reload failed',
          );
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/categories') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': _categoryJson(id: _kCatCustom, name: 'Kustom'),
          }, statusCode: 201);
        }
        return _errorResponse(
          statusCode: 404,
          errorCode: 'NOT_FOUND',
          message: 'Unexpected',
        );
      });

      final consent = ConsentGateController(api);
      final ctrl = SettingsController(api: api, consentController: consent);
      addTearDown(() {
        ctrl.dispose();
        consent.dispose();
      });

      expect(
        await ctrl.createPeriod(
          name: 'Desember',
          startDate: '2026-12-01',
          endDate: '2026-12-31',
          openingBalanceInput: '0',
        ),
        isTrue,
      );
      expect(periodGets, 1);
      expect(ctrl.mutationSuccessMessage, isNotNull);
      expect(ctrl.needsPeriodsRefresh, isTrue);
      expect(ctrl.mutationErrorMessage, isNull);

      expect(
        await ctrl.createCategory(
          name: 'Kustom',
          transactionType: CategoryTransactionType.expense,
        ),
        isTrue,
      );
      expect(catGets, 1);
      expect(ctrl.mutationSuccessMessage, isNotNull);
      expect(ctrl.needsCategoriesRefresh, isTrue);
      expect(ctrl.mutationErrorMessage, isNull);
      expect(consentCalls, 0);
    });

    test('P1 disposal for period & category writes: 0 follow-up GETs and 0 consent refreshes on disposal during pending write, and 0 post-disposal notifications during follow-up GET', () async {
      // 1) Dispose during pending POST /periods and POST /categories (201 and 500)
      for (final target in const <String>['period', 'category']) {
        for (final succeeds in const <bool>[true, false]) {
          final writeReached = Completer<void>();
          final writeResponse = Completer<http.Response>();
          var postDisposeGets = 0;
          var consentCalls = 0;
          var disposed = false;

          final api = _buildApi((request) async {
            if (request.url.path == '/api/v1/consents') {
              consentCalls += 1;
            }
            if (request.method == 'GET') {
              if (disposed) {
                postDisposeGets += 1;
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

          final consent = ConsentGateController(api);
          final ctrl = SettingsController(api: api, consentController: consent);
          addTearDown(consent.dispose);

          var postDisposeNotifications = 0;
          ctrl.addListener(() {
            if (disposed) {
              postDisposeNotifications += 1;
            }
          });

          final future = target == 'period'
              ? ctrl.createPeriod(
                  name: 'Desember',
                  startDate: '2026-12-01',
                  endDate: '2026-12-31',
                  openingBalanceInput: '0',
                )
              : ctrl.createCategory(
                  name: 'Hobi',
                  transactionType: CategoryTransactionType.expense,
                );

          await writeReached.future;
          disposed = true;
          ctrl.dispose();

          if (succeeds) {
            writeResponse.complete(
              _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'Created',
                'data': target == 'period'
                    ? _periodJson(id: _kPeriodA, name: 'Desember')
                    : _categoryJson(id: _kCatCustom, name: 'Hobi'),
              }, statusCode: 201),
            );
          } else {
            writeResponse.complete(
              _errorResponse(
                statusCode: 500,
                errorCode: 'INTERNAL_SERVER_ERROR',
                message: 'Write failed',
              ),
            );
          }

          expect(await future, succeeds);
          expect(postDisposeGets, 0);
          expect(consentCalls, 0);
          expect(postDisposeNotifications, 0);
        }
      }

      // 2) Dispose during follow-up GET /periods after confirmed 201
      final reloadReached = Completer<void>();
      final reloadResponse = Completer<http.Response>();
      var disposed = false;

      final apiReload = _buildApi((request) async {
        if (request.method == 'POST') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': _periodJson(id: _kPeriodA, name: 'Desember'),
          }, statusCode: 201);
        }
        reloadReached.complete();
        return reloadResponse.future;
      });

      final consentReload = ConsentGateController(apiReload);
      final ctrlReload = SettingsController(
        api: apiReload,
        consentController: consentReload,
      );
      addTearDown(consentReload.dispose);

      var postDisposeNotifications = 0;
      ctrlReload.addListener(() {
        if (disposed) {
          postDisposeNotifications += 1;
        }
      });

      final futureReload = ctrlReload.createPeriod(
        name: 'Desember',
        startDate: '2026-12-01',
        endDate: '2026-12-31',
        openingBalanceInput: '0',
      );
      await reloadReached.future;
      disposed = true;
      ctrlReload.dispose();

      reloadResponse.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': <Map<String, dynamic>>[
            _periodJson(id: _kPeriodA, name: 'Desember'),
          ],
        }),
      );
      expect(await futureReload, isTrue);
      expect(postDisposeNotifications, 0);
    });

    test('deterministic single-flight guard blocks overlapping writes using Completer synchronization', () async {
      final firstReached = Completer<void>();
      final firstResponse = Completer<http.Response>();
      var periodPosts = 0;
      var categoryPosts = 0;

      final api = _buildApi((request) async {
        if (request.method == 'GET') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        }
        if (request.url.path == '/api/v1/periods') {
          periodPosts += 1;
          firstReached.complete();
          return firstResponse.future;
        }
        categoryPosts += 1;
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Created',
          'data': _categoryJson(id: _kCatCustom, name: 'Hobi'),
        }, statusCode: 201);
      });

      final consent = ConsentGateController(api);
      final ctrl = SettingsController(api: api, consentController: consent);
      addTearDown(() {
        ctrl.dispose();
        consent.dispose();
      });

      final first = ctrl.createPeriod(
        name: 'Desember',
        startDate: '2026-12-01',
        endDate: '2026-12-31',
        openingBalanceInput: '0',
      );
      await firstReached.future;
      expect(ctrl.isSubmitting, isTrue);

      expect(
        await ctrl.createCategory(
          name: 'Hobi',
          transactionType: CategoryTransactionType.expense,
        ),
        isFalse,
      );
      expect(periodPosts, 1);
      expect(categoryPosts, 0);

      firstResponse.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Created',
          'data': _periodJson(id: _kPeriodA, name: 'Desember'),
        }, statusCode: 201),
      );
      expect(await first, isTrue);
      expect(ctrl.isSubmitting, isFalse);
    });
  });

  group('SettingsPage widget, dialog lifecycle, and responsive tests', () {
    testWidgets(
      'Period and Category dialogs submit exact payloads, cancel cleanly after typing without disposed-controller exception, and period delete dialog states ON DELETE NO ACTION',
      (WidgetTester tester) async {
        Map<String, dynamic>? createdPeriod;
        Map<String, dynamic>? createdCategory;
        var unexpectedCancelMutations = 0;
        var cancelCheckActive = false;

        final api = _buildApi((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/profile') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _profileJson(),
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/consents') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[_consentJson()],
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _periodJson(id: _kPeriodA, name: 'November 2026'),
              ],
            });
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _categoryJson(id: _kCatFood, name: 'Makan & Minum'),
              ],
            });
          }
          if (cancelCheckActive) {
            unexpectedCancelMutations += 1;
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/periods') {
            createdPeriod = jsonDecode(request.body) as Map<String, dynamic>;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': _periodJson(
                id: _kPeriodB,
                name: createdPeriod!['name'] as String,
                startDate: createdPeriod!['start_date'] as String,
                endDate: createdPeriod!['end_date'] as String,
                openingBalance: createdPeriod!['opening_balance'] as int,
              ),
            }, statusCode: 201);
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/v1/categories') {
            createdCategory = jsonDecode(request.body) as Map<String, dynamic>;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': _categoryJson(
                id: _kCatCustom,
                name: createdCategory!['name'] as String,
                transactionType: createdCategory!['transaction_type'] as String,
              ),
            }, statusCode: 201);
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        final consent = ConsentGateController(api);
        addTearDown(consent.dispose);
        await consent.refresh();

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: SettingsPage(api: api, consentController: consent),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Submit _PeriodDialog
        final addPeriodBtn = find.byKey(
          const Key('settings_add_period_button'),
        );
        await tester.ensureVisible(addPeriodBtn);
        await tester.tap(addPeriodBtn);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('period_dialog_name')),
          'Desember 2026',
        );
        await tester.enterText(
          find.byKey(const Key('period_dialog_start_date')),
          '2026-12-01',
        );
        await tester.enterText(
          find.byKey(const Key('period_dialog_end_date')),
          '2026-12-31',
        );
        await tester.enterText(
          find.byKey(const Key('period_dialog_opening_balance')),
          '0',
        );
        await tester.tap(find.byKey(const Key('period_dialog_save')));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(createdPeriod, <String, dynamic>{
          'name': 'Desember 2026',
          'start_date': '2026-12-01',
          'end_date': '2026-12-31',
          'opening_balance': 0,
        });

        // Cancel _PeriodDialog after typing -> zero mutation, zero disposed-controller exception
        cancelCheckActive = true;
        await tester.ensureVisible(addPeriodBtn);
        await tester.tap(addPeriodBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('period_dialog_name')),
          'Batal Periode',
        );
        await tester.tap(find.byKey(const Key('period_dialog_cancel')));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(unexpectedCancelMutations, 0);

        // Verify delete period confirmation explains ON DELETE NO ACTION
        final deletePeriodBtn = find.byKey(
          const Key('settings_delete_period_$_kPeriodA'),
        );
        await tester.ensureVisible(deletePeriodBtn);
        await tester.tap(deletePeriodBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('ON DELETE NO ACTION'), findsOneWidget);
        expect(find.textContaining('CLOSED atau ARCHIVED'), findsOneWidget);
        await tester.tap(find.byKey(const Key('period_delete_cancel_button')));
        await tester.pumpAndSettle();

        // Submit _CategoryDialog
        cancelCheckActive = false;
        final addCatBtn = find.byKey(const Key('settings_add_category_button'));
        await tester.ensureVisible(addCatBtn);
        await tester.tap(addCatBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('category_dialog_name')),
          'Alat Tulis',
        );
        await tester.tap(find.byKey(const Key('category_dialog_save')));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(createdCategory, <String, dynamic>{
          'name': 'Alat Tulis',
          'transaction_type': 'EXPENSE',
        });

        // Cancel _CategoryDialog after typing
        cancelCheckActive = true;
        await tester.ensureVisible(addCatBtn);
        await tester.tap(addCatBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('category_dialog_name')),
          'Batal Kategori',
        );
        await tester.tap(find.byKey(const Key('category_dialog_cancel')));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(unexpectedCancelMutations, 0);
      },
    );

    testWidgets(
      'injected controller initializes once, is not disposed on unmount, and section retry buttons reload only their own section',
      (WidgetTester tester) async {
        var profileCalls = 0;
        var periodCalls = 0;
        var categoryCalls = 0;
        var failPeriods = false;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/profile') {
            profileCalls += 1;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _profileJson(),
            });
          }
          if (request.url.path == '/api/v1/consents') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[_consentJson()],
            });
          }
          if (request.url.path == '/api/v1/periods') {
            periodCalls += 1;
            if (failPeriods) {
              return _errorResponse(
                statusCode: 500,
                errorCode: 'INTERNAL_SERVER_ERROR',
                message: 'Periods down',
              );
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _periodJson(id: _kPeriodA, name: 'November 2026'),
              ],
            });
          }
          categoryCalls += 1;
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _categoryJson(id: _kCatFood, name: 'Makan'),
            ],
          });
        });

        final consent = ConsentGateController(api);
        final controller = SettingsController(
          api: api,
          consentController: consent,
        );
        addTearDown(() {
          controller.dispose();
          consent.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: SettingsPage(
                api: api,
                consentController: consent,
                controller: controller,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(profileCalls, 1);
        expect(periodCalls, 1);
        expect(categoryCalls, 1);

        // Parent rebuild does not re-initialize
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              appBar: AppBar(title: const Text('Rebuild')),
              body: SettingsPage(
                api: api,
                consentController: consent,
                controller: controller,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(profileCalls, 1);
        expect(periodCalls, 1);
        expect(categoryCalls, 1);

        // Trigger stale periods state and tap Periods "Coba Lagi" -> reloads ONLY periods
        failPeriods = true;
        await controller.loadPeriods();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('settings_periods_stale_banner')),
          findsOneWidget,
        );

        failPeriods = false;
        final retryPeriodsBtn = find.byKey(
          const Key('settings_retry_periods_button'),
        );
        await tester.ensureVisible(retryPeriodsBtn);
        await tester.tap(retryPeriodsBtn);
        await tester.pumpAndSettle();
        expect(periodCalls, 3);
        expect(profileCalls, 1);
        expect(categoryCalls, 1);
        expect(
          find.byKey(const Key('settings_periods_stale_banner')),
          findsNothing,
        );

        // Unmount SettingsPage -> injected controller stays alive
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: const Scaffold(body: SizedBox.shrink()),
          ),
        );
        await tester.pumpAndSettle();

        var notified = false;
        controller.addListener(() => notified = true);
        await controller.loadCategories();
        expect(notified, isTrue);
        expect(categoryCalls, 2);
      },
    );

    testWidgets(
      'renders cleanly at 320x640 narrow viewport with 60+ char period/category names, dropdowns, dialogs, >=44dp targets, and untruncated Rupiah',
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
          if (request.url.path == '/api/v1/profile') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _profileJson(),
            });
          }
          if (request.url.path == '/api/v1/consents') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[_consentJson()],
            });
          }
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _periodJson(
                  id: _kPeriodA,
                  name: longPeriodName,
                  openingBalance: 1500000,
                ),
              ],
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _categoryJson(id: _kCatFood, name: longCategoryName),
            ],
          });
        });

        final consent = ConsentGateController(api);
        addTearDown(consent.dispose);
        await consent.refresh();

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: SettingsPage(api: api, consentController: consent),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.text('Saldo awal: Rp1.500.000'), findsOneWidget);
        expect(find.text(longPeriodName), findsOneWidget);
        expect(find.text(longCategoryName), findsOneWidget);

        for (final key in const <Key>[
          Key('settings_refresh_button'),
          Key('settings_education_dropdown'),
          Key('settings_age_group_dropdown'),
          Key('settings_edit_period_$_kPeriodA'),
          Key('settings_delete_period_$_kPeriodA'),
          Key('settings_edit_category_$_kCatFood'),
          Key('settings_deactivate_category_$_kCatFood'),
        ]) {
          expect(
            tester.getSize(find.byKey(key)).height,
            greaterThanOrEqualTo(44.0),
          );
        }

        for (final key in const <Key>[
          Key('settings_save_profile_button'),
          Key('settings_add_period_button'),
          Key('settings_add_category_button'),
        ]) {
          expect(
            tester.getSize(find.byKey(key)).height,
            greaterThanOrEqualTo(48.0),
          );
        }

        // Exercise age_group dropdown -> 17-18 reveals under-18 notice cleanly at 320x640
        final ageDropdown = find.byKey(
          const Key('settings_age_group_dropdown'),
        );
        await tester.ensureVisible(ageDropdown);
        await tester.tap(ageDropdown);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.text(kOnboardingAgeGroupOptions.first.label).last,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('settings_under18_notice')),
          findsOneWidget,
        );
        expect(
          find.textContaining(kUnder18PolicyValidationNote),
          findsOneWidget,
        );

        // Open Edit Period dialog at 320x640 and exercise status dropdown
        final editPeriodBtn = find.byKey(
          const Key('settings_edit_period_$_kPeriodA'),
        );
        await tester.ensureVisible(editPeriodBtn);
        await tester.tap(editPeriodBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('period_dialog_status')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('CLOSED').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('period_dialog_cancel')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'system categories render read-only Bawaan badge without edit/deactivate actions while custom categories remain editable',
      (tester) async {
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/profile') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _profileJson(),
            });
          }
          if (request.url.path == '/api/v1/consents') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <dynamic>[_consentJson()],
            });
          }
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <dynamic>[_periodJson(id: _kPeriodA, name: 'Nov 2026')],
            });
          }
          if (request.url.path == '/api/v1/categories') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <dynamic>[
                <String, dynamic>{
                  ..._categoryJson(id: _kCatFood, name: 'Makanan & Minuman'),
                  'is_system': true,
                },
                <String, dynamic>{
                  ..._categoryJson(id: _kCatCustom, name: 'Jajan Kampus'),
                  'is_system': false,
                },
              ],
            });
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected path',
          );
        });

        final consentController = ConsentGateController(api);
        addTearDown(consentController.dispose);
        await consentController.refresh();

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: SettingsPage(
                api: api,
                consentController: consentController,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final systemBadge = find.byKey(
          const Key('settings_system_category_badge_$_kCatFood'),
        );
        await tester.scrollUntilVisible(
          systemBadge,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(systemBadge, findsOneWidget);
        expect(
          find.byKey(const Key('settings_edit_category_$_kCatFood')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('settings_deactivate_category_$_kCatFood')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('settings_edit_category_$_kCatCustom')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('settings_deactivate_category_$_kCatCustom')),
          findsOneWidget,
        );
      },
    );
  });
}
