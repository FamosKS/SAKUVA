import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/api_error.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/auth/auth_state.dart';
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

  group('HTTP 401 guarded refresh-and-retry', () {
    test('GET 401 refreshes token once and retries with query params and refreshed Bearer token', () async {
      var currentToken = 'stale-token';
      var refreshCalls = 0;
      var localCleanups = 0;
      final requests = <http.Request>[];

      final mockClient = MockClient((request) async {
        requests.add(request);
        if (request.headers['Authorization'] == 'Bearer stale-token') {
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }
        return _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <String, Object?>{'recovered': true},
        });
      });

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => currentToken,
        tokenRefresher: () async {
          refreshCalls += 1;
          currentToken = 'fresh-token';
          return const SessionRefreshResult(
            outcome: SessionRefreshOutcome.refreshed,
            accessToken: 'fresh-token',
          );
        },
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: mockClient,
      );

      final response = await client.getJson(
        '/api/v1/dashboard/summary',
        queryParameters: const <String, String>{'period_id': _periodId},
      );

      expect(response['data'], <String, Object?>{'recovered': true});
      expect(refreshCalls, 1);
      expect(localCleanups, 0);
      expect(requests.length, 2);
      expect(requests[0].headers['Authorization'], 'Bearer stale-token');
      expect(requests[1].headers['Authorization'], 'Bearer fresh-token');
      expect(
        requests[1].url.toString(),
        'https://api.sakuva.test/api/v1/dashboard/summary?period_id=$_periodId',
      );
    });

    test('GET 401 with retryable network error during refresh throws NetworkApiException without local logout', () async {
      var httpCalls = 0;
      var localCleanups = 0;

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => 'stale-token',
        tokenRefresher: () async => const SessionRefreshResult(
          outcome: SessionRefreshOutcome.retryableNetworkError,
        ),
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: MockClient((_) async {
          httpCalls += 1;
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }),
      );

      await expectLater(
        () => client.getJson('/api/v1/profile'),
        throwsA(isA<NetworkApiException>()),
      );
      expect(httpCalls, 1);
      expect(localCleanups, 0);
    });

    test('GET 401 with revoked refresh token triggers local cleanup once and throws 401 without retry', () async {
      var httpCalls = 0;
      var localCleanups = 0;

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => 'revoked-token',
        tokenRefresher: () async => const SessionRefreshResult(
          outcome: SessionRefreshOutcome.invalidSession,
        ),
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: MockClient((_) async {
          httpCalls += 1;
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }),
      );

      await expectLater(
        () => client.getJson('/api/v1/profile'),
        throwsA(
          isA<SakuvaApiException>().having((e) => e.statusCode, 'status', 401),
        ),
      );
      expect(httpCalls, 1);
      expect(localCleanups, 1);
    });

    test('persistent 401 after single retry stops without infinite loop or wiping valid local session', () async {
      var httpCalls = 0;
      var refreshCalls = 0;
      var localCleanups = 0;

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => 'token-v1',
        tokenRefresher: () async {
          refreshCalls += 1;
          return const SessionRefreshResult(
            outcome: SessionRefreshOutcome.refreshed,
            accessToken: 'token-v2',
          );
        },
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: MockClient((_) async {
          httpCalls += 1;
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }),
      );

      await expectLater(
        () => client.getJson('/api/v1/profile'),
        throwsA(
          isA<SakuvaApiException>().having((e) => e.statusCode, 'status', 401),
        ),
      );
      expect(refreshCalls, 1);
      expect(httpCalls, 2);
      expect(localCleanups, 0);
    });

    test('concurrent 401 GET requests share one single-flight refresh and all succeed on retry', () async {
      var currentToken = 'stale-token';
      var refreshCalls = 0;
      final refreshCompleter = Completer<SessionRefreshResult>();

      final mockClient = MockClient((request) async {
        if (request.headers['Authorization'] == 'Bearer stale-token') {
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }
        return _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <String, Object?>{'path': request.url.path},
        });
      });

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => currentToken,
        tokenRefresher: () {
          refreshCalls += 1;
          return refreshCompleter.future;
        },
        httpClient: mockClient,
      );

      final futures = <Future<Map<String, dynamic>>>[
        client.getJson('/api/v1/profile'),
        client.getJson('/api/v1/periods'),
        client.getJson('/api/v1/categories'),
      ];

      await Future<void>.delayed(Duration.zero);
      expect(refreshCalls, 1);

      currentToken = 'fresh-token';
      refreshCompleter.complete(
        const SessionRefreshResult(
          outcome: SessionRefreshOutcome.refreshed,
          accessToken: 'fresh-token',
        ),
      );

      final results = await Future.wait(futures);
      expect(results.length, 3);
      expect(refreshCalls, 1);
    });

    test('non-idempotent write (POST/PATCH/PUT/DELETE) 401 refreshes token but NEVER replays the write', () async {
      var currentToken = 'stale-token';
      var postCalls = 0;
      var patchCalls = 0;
      var putCalls = 0;
      var deleteCalls = 0;
      var localCleanups = 0;

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => currentToken,
        tokenRefresher: () async {
          currentToken = 'fresh-token';
          return const SessionRefreshResult(
            outcome: SessionRefreshOutcome.refreshed,
            accessToken: 'fresh-token',
          );
        },
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: MockClient((request) async {
          switch (request.method) {
            case 'POST':
              postCalls += 1;
            case 'PATCH':
              patchCalls += 1;
            case 'PUT':
              putCalls += 1;
            case 'DELETE':
              deleteCalls += 1;
          }
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }),
      );

      await expectLater(
        () => client.postJson(
          '/api/v1/expenses',
          body: const <String, Object?>{},
        ),
        throwsA(isA<SakuvaApiException>()),
      );
      currentToken = 'stale-token';
      await expectLater(
        () => client.patchJson(
          '/api/v1/expenses/1',
          body: const <String, Object?>{},
        ),
        throwsA(isA<SakuvaApiException>()),
      );
      currentToken = 'stale-token';
      await expectLater(
        () =>
            client.putJson('/api/v1/profile', body: const <String, Object?>{}),
        throwsA(isA<SakuvaApiException>()),
      );
      currentToken = 'stale-token';
      await expectLater(
        () => client.deleteNoContent('/api/v1/periods/1'),
        throwsA(isA<SakuvaApiException>()),
      );

      expect(postCalls, 1);
      expect(patchCalls, 1);
      expect(putCalls, 1);
      expect(deleteCalls, 1);
      expect(localCleanups, 0);
    });

    test('403 and 500 responses never trigger token refresh or local session cleanup', () async {
      var refreshCalls = 0;
      var localCleanups = 0;

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => 'valid-token',
        tokenRefresher: () async {
          refreshCalls += 1;
          return const SessionRefreshResult(
            outcome: SessionRefreshOutcome.refreshed,
            accessToken: 'fresh-token',
          );
        },
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/v1/forbidden') {
            return _jsonResponse(<String, Object?>{
              'success': false,
              'error_code': 'FORBIDDEN',
              'message': 'Forbidden',
            }, statusCode: 403);
          }
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UPSTREAM_UNAVAILABLE',
            'message': 'Upstream unavailable',
          }, statusCode: 500);
        }),
      );

      await expectLater(
        () => client.getJson('/api/v1/forbidden'),
        throwsA(
          isA<SakuvaApiException>().having((e) => e.statusCode, 'status', 403),
        ),
      );
      await expectLater(
        () => client.getJson('/api/v1/server-error'),
        throwsA(
          isA<SakuvaApiException>().having((e) => e.statusCode, 'status', 500),
        ),
      );

      expect(refreshCalls, 0);
      expect(localCleanups, 0);
    });
  });

  group('HTTP 401 guarded refresh-and-retry', () {
    test('GET 401 refreshes token once and retries with query params and refreshed Bearer token', () async {
      var currentToken = 'stale-token';
      var refreshCalls = 0;
      var localCleanups = 0;
      final requests = <http.Request>[];

      final mockClient = MockClient((request) async {
        requests.add(request);
        if (request.headers['Authorization'] == 'Bearer stale-token') {
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }
        return _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <String, Object?>{'recovered': true},
        });
      });

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => currentToken,
        tokenRefresher: () async {
          refreshCalls += 1;
          currentToken = 'fresh-token';
          return const SessionRefreshResult(
            outcome: SessionRefreshOutcome.refreshed,
            accessToken: 'fresh-token',
          );
        },
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: mockClient,
      );

      final response = await client.getJson(
        '/api/v1/dashboard/summary',
        queryParameters: const <String, String>{'period_id': _periodId},
      );

      expect(response['data'], <String, Object?>{'recovered': true});
      expect(refreshCalls, 1);
      expect(localCleanups, 0);
      expect(requests.length, 2);
      expect(requests[0].headers['Authorization'], 'Bearer stale-token');
      expect(requests[1].headers['Authorization'], 'Bearer fresh-token');
      expect(
        requests[1].url.toString(),
        'https://api.sakuva.test/api/v1/dashboard/summary?period_id=$_periodId',
      );
    });

    test('GET 401 with retryable network error during refresh throws NetworkApiException without local logout', () async {
      var httpCalls = 0;
      var localCleanups = 0;

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => 'stale-token',
        tokenRefresher: () async => const SessionRefreshResult(
          outcome: SessionRefreshOutcome.retryableNetworkError,
        ),
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: MockClient((_) async {
          httpCalls += 1;
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }),
      );

      await expectLater(
        () => client.getJson('/api/v1/profile'),
        throwsA(isA<NetworkApiException>()),
      );
      expect(httpCalls, 1);
      expect(localCleanups, 0);
    });

    test('GET 401 with revoked refresh token triggers local cleanup once and throws 401 without retry', () async {
      var httpCalls = 0;
      var localCleanups = 0;

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => 'revoked-token',
        tokenRefresher: () async => const SessionRefreshResult(
          outcome: SessionRefreshOutcome.invalidSession,
        ),
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: MockClient((_) async {
          httpCalls += 1;
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }),
      );

      await expectLater(
        () => client.getJson('/api/v1/profile'),
        throwsA(
          isA<SakuvaApiException>().having((e) => e.statusCode, 'status', 401),
        ),
      );
      expect(httpCalls, 1);
      expect(localCleanups, 1);
    });

    test('persistent 401 after single retry stops without infinite loop or wiping valid local session', () async {
      var httpCalls = 0;
      var refreshCalls = 0;
      var localCleanups = 0;

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => 'token-v1',
        tokenRefresher: () async {
          refreshCalls += 1;
          return const SessionRefreshResult(
            outcome: SessionRefreshOutcome.refreshed,
            accessToken: 'token-v2',
          );
        },
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: MockClient((_) async {
          httpCalls += 1;
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }),
      );

      await expectLater(
        () => client.getJson('/api/v1/profile'),
        throwsA(
          isA<SakuvaApiException>().having((e) => e.statusCode, 'status', 401),
        ),
      );
      expect(refreshCalls, 1);
      expect(httpCalls, 2);
      expect(localCleanups, 0);
    });

    test('concurrent 401 GET requests share one single-flight refresh and all succeed on retry', () async {
      var currentToken = 'stale-token';
      var refreshCalls = 0;
      final refreshCompleter = Completer<SessionRefreshResult>();

      final mockClient = MockClient((request) async {
        if (request.headers['Authorization'] == 'Bearer stale-token') {
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }
        return _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <String, Object?>{'path': request.url.path},
        });
      });

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => currentToken,
        tokenRefresher: () {
          refreshCalls += 1;
          return refreshCompleter.future;
        },
        httpClient: mockClient,
      );

      final futures = <Future<Map<String, dynamic>>>[
        client.getJson('/api/v1/profile'),
        client.getJson('/api/v1/periods'),
        client.getJson('/api/v1/categories'),
      ];

      await Future<void>.delayed(Duration.zero);
      expect(refreshCalls, 1);

      currentToken = 'fresh-token';
      refreshCompleter.complete(
        const SessionRefreshResult(
          outcome: SessionRefreshOutcome.refreshed,
          accessToken: 'fresh-token',
        ),
      );

      final results = await Future.wait(futures);
      expect(results.length, 3);
      expect(refreshCalls, 1);
    });

    test('non-idempotent write (POST/PATCH/PUT/DELETE) 401 refreshes token but NEVER replays the write', () async {
      var currentToken = 'stale-token';
      var postCalls = 0;
      var patchCalls = 0;
      var putCalls = 0;
      var deleteCalls = 0;
      var localCleanups = 0;

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => currentToken,
        tokenRefresher: () async {
          currentToken = 'fresh-token';
          return const SessionRefreshResult(
            outcome: SessionRefreshOutcome.refreshed,
            accessToken: 'fresh-token',
          );
        },
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: MockClient((request) async {
          switch (request.method) {
            case 'POST':
              postCalls += 1;
            case 'PATCH':
              patchCalls += 1;
            case 'PUT':
              putCalls += 1;
            case 'DELETE':
              deleteCalls += 1;
          }
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UNAUTHORIZED',
            'message': 'Unauthorized',
          }, statusCode: 401);
        }),
      );

      await expectLater(
        () => client.postJson(
          '/api/v1/expenses',
          body: const <String, Object?>{},
        ),
        throwsA(isA<SakuvaApiException>()),
      );
      currentToken = 'stale-token';
      await expectLater(
        () => client.patchJson(
          '/api/v1/expenses/1',
          body: const <String, Object?>{},
        ),
        throwsA(isA<SakuvaApiException>()),
      );
      currentToken = 'stale-token';
      await expectLater(
        () =>
            client.putJson('/api/v1/profile', body: const <String, Object?>{}),
        throwsA(isA<SakuvaApiException>()),
      );
      currentToken = 'stale-token';
      await expectLater(
        () => client.deleteNoContent('/api/v1/periods/1'),
        throwsA(isA<SakuvaApiException>()),
      );

      expect(postCalls, 1);
      expect(patchCalls, 1);
      expect(putCalls, 1);
      expect(deleteCalls, 1);
      expect(localCleanups, 0);
    });

    test('403 and 500 responses never trigger token refresh or local session cleanup', () async {
      var refreshCalls = 0;
      var localCleanups = 0;

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => 'valid-token',
        tokenRefresher: () async {
          refreshCalls += 1;
          return const SessionRefreshResult(
            outcome: SessionRefreshOutcome.refreshed,
            accessToken: 'fresh-token',
          );
        },
        onTerminalAuthFailure: () async {
          localCleanups += 1;
        },
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/v1/forbidden') {
            return _jsonResponse(<String, Object?>{
              'success': false,
              'error_code': 'FORBIDDEN',
              'message': 'Forbidden',
            }, statusCode: 403);
          }
          return _jsonResponse(<String, Object?>{
            'success': false,
            'error_code': 'UPSTREAM_UNAVAILABLE',
            'message': 'Upstream unavailable',
          }, statusCode: 500);
        }),
      );

      await expectLater(
        () => client.getJson('/api/v1/forbidden'),
        throwsA(
          isA<SakuvaApiException>().having((e) => e.statusCode, 'status', 403),
        ),
      );
      await expectLater(
        () => client.getJson('/api/v1/server-error'),
        throwsA(
          isA<SakuvaApiException>().having((e) => e.statusCode, 'status', 500),
        ),
      );

      expect(refreshCalls, 0);
      expect(localCleanups, 0);
    });

    test('locally expired token (null provider) triggers coordinated refresh before failing', () async {
      var refreshCalls = 0;
      var currentToken = '';
      final seenAuthHeaders = <String?>[];

      final client = SakuvaApiClient(
        config: _config,
        tokenProvider: () => currentToken.isEmpty ? null : currentToken,
        tokenRefresher: () async {
          refreshCalls += 1;
          currentToken = 'fresh-refreshed-jwt';
          return const SessionRefreshResult(
            outcome: SessionRefreshOutcome.refreshed,
            accessToken: 'fresh-refreshed-jwt',
          );
        },
        httpClient: MockClient((request) async {
          seenAuthHeaders.add(request.headers['Authorization']);
          return _jsonResponse(<String, Object?>{
            'success': true,
            'message': 'ok',
            'data': <String, Object?>{'id': 'user-1'},
          });
        }),
      );

      final res = await client.getJson('/api/v1/profile');
      expect(res['success'], isTrue);
      expect(refreshCalls, 1);
      expect(seenAuthHeaders, <String>['Bearer fresh-refreshed-jwt']);
    });

    test(
      'locally expired token (null provider) triggers coordinated refresh before failing',
      () async {
        var refreshCalls = 0;
        var currentToken = '';
        final seenAuthHeaders = <String?>[];

        final client = SakuvaApiClient(
          config: _config,
          tokenProvider: () => currentToken.isEmpty ? null : currentToken,
          tokenRefresher: () async {
            refreshCalls += 1;
            currentToken = 'fresh-refreshed-jwt';
            return const SessionRefreshResult(
              outcome: SessionRefreshOutcome.refreshed,
              accessToken: 'fresh-refreshed-jwt',
            );
          },
          httpClient: MockClient((request) async {
            seenAuthHeaders.add(request.headers['Authorization']);
            return _jsonResponse(<String, Object?>{
              'success': true,
              'message': 'ok',
              'data': <String, Object?>{'id': 'user-1'},
            });
          }),
        );

        final res = await client.getJson('/api/v1/profile');
        expect(res['success'], isTrue);
        expect(refreshCalls, 1);
        expect(seenAuthHeaders, <String>['Bearer fresh-refreshed-jwt']);
      },
    );
  });
}
