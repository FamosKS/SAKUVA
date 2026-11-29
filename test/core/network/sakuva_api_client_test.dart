import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/api_error.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/financial/models/financial_models.dart';

const _config = ApiConfig(baseUrl: 'https://api.sakuva.test');
const _periodId = '11111111-1111-4111-8111-111111111111';
const _categoryId = '22222222-2222-4222-8222-222222222222';

http.Response _jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

void main() {
  test('refuses missing or empty token without calling http.Client', () async {
    var networkCalls = 0;
    final mockClient = MockClient((_) async {
      networkCalls += 1;
      return _jsonResponse(<String, Object?>{'success': true});
    });

    final client = SakuvaApiClient(
      config: _config,
      tokenProvider: () => null,
      httpClient: mockClient,
    );

    await expectLater(
      () => client.getJson('/api/v1/profile'),
      throwsA(isA<UnauthenticatedApiException>()),
    );
    expect(networkCalls, 0);
  });

  test(
    'reads a fresh caller token per request and rejects invalid paths',
    () async {
      var currentToken = 'token-first';
      final seenAuthHeaders = <String?>[];

      final mockClient = MockClient((request) async {
        seenAuthHeaders.add(request.headers['Authorization']);
        return _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <Object?>[],
        });
      });

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => currentToken,
        httpClient: mockClient,
      );

      await client.getJson('/api/v1/periods');
      currentToken = 'token-refreshed';
      await client.getJson('/api/v1/categories');

      expect(seenAuthHeaders, <String>[
        'Bearer token-first',
        'Bearer token-refreshed',
      ]);

      await expectLater(
        () => client.getJson('/v1/periods'),
        throwsArgumentError,
      );
      await expectLater(
        () => client.getJson('/api/v1/../admin'),
        throwsArgumentError,
      );
    },
  );

  test('maps 404 PROFILE_NOT_FOUND and structured 409 conflicts', () async {
    final mockClient = MockClient((request) async {
      if (request.url.path == '/api/v1/profile') {
        return _jsonResponse(<String, Object?>{
          'success': false,
          'message': 'Profile not found',
          'error_code': 'PROFILE_NOT_FOUND',
        }, statusCode: 404);
      }
      return _jsonResponse(<String, Object?>{
        'success': false,
        'message': 'Daily summary conflicts with detail expense',
        'error_code': 'CONFLICT',
      }, statusCode: 409);
    });

    final api = SakuvaFinancialApi(
      SakuvaApiClient(
        config: _config,
        tokenProvider: () => 'valid-jwt',
        httpClient: mockClient,
      ),
    );

    await expectLater(api.getProfile, throwsA(isA<ProfileNotFoundException>()));
    await expectLater(
      () => api.updateDailyTracking(
        trackingDate: '2026-11-24',
        status: TrackingStatus.noSpending,
      ),
      throwsA(
        isA<SakuvaApiException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having((e) => e.errorCode, 'errorCode', 'CONFLICT'),
      ),
    );
  });

  test('SakuvaFinancialApi enforces pagination allowlist, description vs note, 204 DELETE, and integer Rupiah', () async {
    final recordedRequests = <http.Request>[];
    final mockClient = MockClient((request) async {
      recordedRequests.add(request);
      if (request.method == 'DELETE') {
        return http.Response('', 204);
      }
      if (request.url.path == '/api/v1/profile') {
        return _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <String, Object?>{
            'id': '33333333-3333-4333-8333-333333333333',
            'display_name': 'Dira',
            'education_level': 'Mahasiswa',
            'age_group': '19-20',
            'created_at': '2026-11-24T00:00:00Z',
          },
        });
      }
      if (request.url.path == '/api/v1/dashboard/summary') {
        return _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <String, Object?>{
            'period_id': null,
            'opening_balance': null,
            'total_income': 0,
            'total_expense': 0,
            'available_balance': 0,
            'budget_status': <Object?>[],
            'tracking_status': 'UNKNOWN',
          },
        });
      }
      if (request.url.path == '/api/v1/tracking/days/2026-11-24') {
        return _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <String, Object?>{
            'tracking_date': '2026-11-24',
            'status': 'UNKNOWN',
            'confirmed_at': null,
          },
        });
      }
      if (request.method == 'POST' && request.url.path == '/api/v1/expenses') {
        return _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'created',
          'data': <String, Object?>{
            'transaction_id': '44444444-4444-4444-8444-444444444444',
            'amount': 25000,
            'category': <String, Object?>{
              'id': _categoryId,
              'name': 'Makan',
              'transaction_type': 'EXPENSE',
              'is_active': true,
            },
            'transaction_date': '2026-11-24',
            'entry_mode': 'QUICK_ADD',
            'created_at': '2026-11-24T01:00:00Z',
          },
        }, statusCode: 201);
      }
      return _jsonResponse(<String, Object?>{
        'success': true,
        'message': 'ok',
        'data': <Object?>[],
      });
    });

    final api = SakuvaFinancialApi(
      SakuvaApiClient(
        config: _config,
        tokenProvider: () => 'valid-jwt',
        httpClient: mockClient,
      ),
    );

    await api.getProfile();
    await api.getDashboardSummary(periodId: _periodId);
    await api.getDailyTracking('2026-11-24');
    await api.listPeriods();
    await api.listDashboardTrends(periodId: _periodId);
    await api.createExpense(
      periodId: _periodId,
      categoryId: _categoryId,
      amount: 25000,
      transactionDate: '2026-11-24',
      description: 'Makan siang',
    );
    await api.deletePeriod(_periodId);

    // Non-paginated endpoints must not include page/page_size
    expect(
      recordedRequests[0].url.toString(),
      'https://api.sakuva.test/api/v1/profile',
    );
    expect(
      recordedRequests[1].url.toString(),
      'https://api.sakuva.test/api/v1/dashboard/summary?period_id=$_periodId',
    );
    expect(
      recordedRequests[2].url.toString(),
      'https://api.sakuva.test/api/v1/tracking/days/2026-11-24',
    );

    // Paginated endpoints include verified page/page_size
    expect(
      recordedRequests[3].url.toString(),
      'https://api.sakuva.test/api/v1/periods?page=1&page_size=100',
    );
    expect(
      recordedRequests[4].url.toString(),
      'https://api.sakuva.test/api/v1/dashboard/trends?page=1&page_size=100&period_id=$_periodId',
    );

    // POST /expenses sends description (not note) and rejects DAILY_SUMMARY
    final expenseBody =
        jsonDecode(recordedRequests[5].body) as Map<String, dynamic>;
    expect(expenseBody['description'], 'Makan siang');
    expect(expenseBody.containsKey('note'), isFalse);
    expect(expenseBody['entry_mode'], 'QUICK_ADD');

    expect(recordedRequests[6].method, 'DELETE');

    await expectLater(
      () => api.createExpense(
        periodId: _periodId,
        categoryId: _categoryId,
        amount: 10000,
        transactionDate: '2026-11-24',
        entryMode: 'DAILY_SUMMARY',
      ),
      throwsArgumentError,
    );
    await expectLater(
      () => api.updateDailyTracking(
        trackingDate: '2026-11-24',
        status: TrackingStatus.dailySummary,
      ),
      throwsArgumentError,
    );
  });

  test('rejects floating-point Rupiah values in response models', () {
    expect(
      () => IncomeTransaction.fromJson(<String, dynamic>{
        'id': '11111111-1111-4111-8111-111111111111',
        'period_id': _periodId,
        'category_id': _categoryId,
        'amount': 25000.5,
        'transaction_date': '2026-11-24',
        'note': null,
        'created_at': '2026-11-24T00:00:00Z',
      }),
      throwsA(isA<InvalidResponseApiException>()),
    );
  });
}
