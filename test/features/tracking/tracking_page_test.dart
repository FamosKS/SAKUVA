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
import 'package:sakuva/features/tracking/tracking_controller.dart';
import 'package:sakuva/features/tracking/tracking_page.dart';

const String _kPeriodOct = '22222222-2222-4222-8222-222222222221';
const String _kPeriodNov = '22222222-2222-4222-8222-222222222222';
const String _kDateA = '2026-11-24';
const String _kDateB = '2026-11-25';
const String _kDateUncovered = '2026-12-15';
const String _kSummaryId = '55555555-5555-4555-8555-555555555551';
const String _kExpenseId1 = '66666666-6666-4666-8666-666666666661';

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

List<Map<String, dynamic>> _defaultPeriodsJson() => <Map<String, dynamic>>[
  _periodJson(
    id: _kPeriodOct,
    name: 'Oktober 2026',
    startDate: '2026-10-01',
    endDate: '2026-10-31',
    status: 'CLOSED',
  ),
  _periodJson(
    id: _kPeriodNov,
    name: 'November 2026',
    startDate: '2026-11-01',
    endDate: '2026-11-30',
    status: 'ACTIVE',
  ),
];

Map<String, dynamic> _unconfirmedTrackingJson(
  String date, {
  String status = 'UNKNOWN',
}) {
  return <String, dynamic>{
    'tracking_date': date,
    'status': status,
    'confirmed_at': null,
  };
}

Map<String, dynamic> _detailTrackingJson(
  String date, {
  String status = 'COMPLETE',
  String confirmedAt = '2026-11-24T12:00:00Z',
  List<String> detailIds = const <String>[_kExpenseId1],
}) {
  return <String, dynamic>{
    'tracking_date': date,
    'status': status,
    'confirmed_at': confirmedAt,
    'detail_transaction_ids': detailIds,
  };
}

Map<String, dynamic> _dailySummaryJson({
  String id = _kSummaryId,
  String periodId = _kPeriodNov,
  String date = _kDateA,
  int totalAmount = 45000,
  String? note = 'Makan dan transport harian',
}) {
  return <String, dynamic>{
    'id': id,
    'period_id': periodId,
    'tracking_date': date,
    'total_amount': totalAmount,
    'note': note,
  };
}

Map<String, dynamic> _summaryTrackingJson(
  String date, {
  String periodId = _kPeriodNov,
  int totalAmount = 45000,
  String? note = 'Makan dan transport harian',
  String confirmedAt = '2026-11-24T14:30:00Z',
}) {
  return <String, dynamic>{
    'tracking_date': date,
    'status': 'DAILY_SUMMARY',
    'confirmed_at': confirmedAt,
    'summary': _dailySummaryJson(
      periodId: periodId,
      date: date,
      totalAmount: totalAmount,
      note: note,
    ),
  };
}

DateTime _fixedNow() => DateTime.utc(2026, 11, 24, 10, 0);

void main() {
  group(
    'TrackingController core statuses, guards, and definitive rejections',
    () {
      test('uses injected Asia/Jakarta default date, parses all 5 display statuses, and maps 404 to noCoveringPeriod', () async {
        final byDate = <String, http.Response>{
          '2026-11-24': _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _unconfirmedTrackingJson('2026-11-24', status: 'UNKNOWN'),
          }),
          '2026-11-23': _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _unconfirmedTrackingJson(
              '2026-11-23',
              status: 'INCOMPLETE',
            ),
          }),
          '2026-11-22': _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _detailTrackingJson('2026-11-22', status: 'COMPLETE'),
          }),
          '2026-11-21': _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _detailTrackingJson(
              '2026-11-21',
              status: 'NO_SPENDING',
              detailIds: const <String>[],
            ),
          }),
          '2026-11-20': _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _summaryTrackingJson('2026-11-20'),
          }),
          _kDateUncovered: _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Daily tracking record not found',
          ),
        };

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          final date = request.url.pathSegments.last;
          return byDate[date]!;
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        addTearDown(controller.dispose);
        expect(controller.selectedDate, _kDateA);

        await controller.loadInitial();
        expect(controller.tracking?.status, TrackingStatus.unknown);
        expect(controller.noCoveringPeriod, isFalse);

        await controller.loadForDate('2026-11-23');
        expect(controller.tracking?.status, TrackingStatus.incomplete);

        await controller.loadForDate('2026-11-22');
        expect(controller.tracking?.status, TrackingStatus.complete);
        expect(controller.tracking?.detailTransactionIds, <String>[
          _kExpenseId1,
        ]);

        await controller.loadForDate('2026-11-21');
        expect(controller.tracking?.status, TrackingStatus.noSpending);
        expect(controller.tracking?.detailTransactionIds, isEmpty);

        await controller.loadForDate('2026-11-20');
        expect(controller.tracking?.status, TrackingStatus.dailySummary);
        expect(controller.isDailySummaryReadOnly, isTrue);
        expect(controller.tracking?.summary?.totalAmount, 45000);

        await controller.loadForDate(_kDateUncovered);
        expect(controller.noCoveringPeriod, isTrue);
        expect(controller.tracking, isNull);
        expect(controller.loadErrorMessage, isNull);
      });

      test('rejects DAILY_SUMMARY on PUT, PUT while DAILY_SUMMARY or uncovered, bad dates, invalid Rupiah, and >500-char notes with zero HTTP calls', () async {
        var mutationCalls = 0;
        var mode = 'unknown';

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            if (mode == 'uncovered') {
              return _errorResponse(
                statusCode: 404,
                errorCode: 'NOT_FOUND',
                message: 'No covering period',
              );
            }
            if (mode == 'summary') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _summaryTrackingJson(_kDateA),
              });
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _unconfirmedTrackingJson(_kDateA),
            });
          }
          mutationCalls += 1;
          return _errorResponse(
            statusCode: 500,
            errorCode: 'UNEXPECTED',
            message: 'Should not have called mutation',
          );
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        addTearDown(controller.dispose);
        await controller.loadInitial();

        // DAILY_SUMMARY rejected on PUT
        expect(
          await controller.updateStatus(TrackingStatus.dailySummary),
          isFalse,
        );
        expect(controller.mutationErrorMessage, isNotNull);

        // Invalid calendar dates rejected with 0 calls
        for (final badDate in const <String>[
          '',
          '2026-02-30',
          '2026-13-01',
          '24-11-2026',
        ]) {
          expect(await controller.loadForDate(badDate), isFalse);
          expect(controller.selectedDate, _kDateA);
        }

        // Invalid Rupiah & >500-char note rejected with 0 calls
        for (final badAmount in const <String>[
          '',
          '0',
          '-1000',
          '1500.5',
          'abc',
        ]) {
          expect(
            await controller.recordDailySummary(totalAmountInput: badAmount),
            isFalse,
          );
        }
        expect(
          await controller.recordDailySummary(
            totalAmountInput: '50000',
            note: 'a' * (kMaxDailySummaryNoteLength + 1),
          ),
          isFalse,
        );

        // Lock PUT and POST while DAILY_SUMMARY is active
        mode = 'summary';
        await controller.refresh();
        expect(controller.isDailySummaryReadOnly, isTrue);
        expect(await controller.updateStatus(TrackingStatus.complete), isFalse);
        expect(await controller.updateStatus(TrackingStatus.unknown), isFalse);
        expect(
          await controller.recordDailySummary(totalAmountInput: '50000'),
          isFalse,
        );

        // Reject PUT and POST when noCoveringPeriod == true
        mode = 'uncovered';
        await controller.loadForDate(_kDateUncovered);
        expect(controller.noCoveringPeriod, isTrue);
        expect(await controller.updateStatus(TrackingStatus.complete), isFalse);
        expect(
          await controller.recordDailySummary(totalAmountInput: '50000'),
          isFalse,
        );

        expect(mutationCalls, 0);
      });

      test('supports all 4 PUT transitions and handles 409 conflicts and definitive 4xx POST rejections without reconciliation GET or POST retry', () async {
        final putStatuses = <String>[];
        var postCalls = 0;
        var getCallsAfterPost = 0;
        var postTriggered = false;
        var conflictOnNoSpending = false;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            if (postTriggered) {
              getCallsAfterPost += 1;
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _unconfirmedTrackingJson(_kDateA),
            });
          }
          if (request.method == 'PUT') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final status = body['status'] as String;
            putStatuses.add(status);
            if (conflictOnNoSpending && status == 'NO_SPENDING') {
              return _errorResponse(
                statusCode: 409,
                errorCode: 'CONFLICT',
                message: 'Tracking status conflicts with existing financial records for this date',
              );
            }
            if (status == 'COMPLETE' || status == 'NO_SPENDING') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'Updated',
                'data': _detailTrackingJson(
                  _kDateA,
                  status: status,
                  detailIds: const <String>[],
                ),
              });
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Updated',
              'data': _unconfirmedTrackingJson(_kDateA, status: status),
            });
          }
          if (request.method == 'POST') {
            postCalls += 1;
            postTriggered = true;
            return _errorResponse(
              statusCode: 409,
              errorCode: 'CONFLICT',
              message: 'Daily summary and detailed expenses cannot exist on the same date',
            );
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        addTearDown(controller.dispose);
        await controller.loadInitial();

        expect(await controller.updateStatus(TrackingStatus.complete), isTrue);
        expect(controller.tracking?.status, TrackingStatus.complete);

        expect(
          await controller.updateStatus(TrackingStatus.noSpending),
          isTrue,
        );
        expect(controller.tracking?.status, TrackingStatus.noSpending);

        expect(
          await controller.updateStatus(TrackingStatus.incomplete),
          isTrue,
        );
        expect(controller.tracking?.status, TrackingStatus.incomplete);

        expect(await controller.updateStatus(TrackingStatus.unknown), isTrue);
        expect(controller.tracking?.status, TrackingStatus.unknown);

        expect(putStatuses, <String>[
          'COMPLETE',
          'NO_SPENDING',
          'INCOMPLETE',
          'UNKNOWN',
        ]);

        // 409 conflict on NO_SPENDING
        conflictOnNoSpending = true;
        expect(
          await controller.updateStatus(TrackingStatus.noSpending),
          isFalse,
        );
        expect(controller.mutationErrorMessage, contains('konflik data'));

        // Definitive 409 conflict on POST /summary: 0 reconciliation GETs, 0 retries
        expect(
          await controller.recordDailySummary(totalAmountInput: '50000'),
          isFalse,
        );
        expect(postCalls, 1);
        expect(getCallsAfterPost, 0);
        expect(controller.mutationErrorMessage, contains('konflik data'));
        expect(controller.needsRefresh, isFalse);
      });
    },
  );

  group('TrackingController P2 periods loader pagination', () {
    test('handles <100 early stop with deduplication, page-10 truncation cap, and page-2 500 fail-closed error', () async {
      // 1) Early stop + deduplication resolving covering period on page 2
      final requestedPages1 = <int>[];
      final apiEarly = _buildApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          final page = int.parse(request.url.queryParameters['page'] ?? '1');
          requestedPages1.add(page);
          if (page == 1) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': List<Map<String, dynamic>>.generate(
                100,
                (i) => _periodJson(
                  id: 'p-$i',
                  name: 'Periode $i',
                  startDate: '2025-01-01',
                  endDate: '2025-01-31',
                ),
              ),
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _periodJson(
                id: 'p-99',
                name: 'Duplikat 99',
                startDate: '2025-01-01',
                endDate: '2025-01-31',
              ),
              _periodJson(
                id: _kPeriodNov,
                name: 'November 2026',
                startDate: '2026-11-01',
                endDate: '2026-11-30',
              ),
            ],
          });
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': _unconfirmedTrackingJson(_kDateA),
        });
      });

      final ctrlEarly = TrackingController(api: apiEarly, now: _fixedNow);
      addTearDown(ctrlEarly.dispose);
      await ctrlEarly.loadInitial();

      expect(requestedPages1, <int>[1, 2]);
      expect(ctrlEarly.periods, hasLength(101));
      expect(ctrlEarly.isPeriodsTruncated, isFalse);
      expect(ctrlEarly.coveringPeriod?.id, _kPeriodNov);

      // 2) Truncation at page 10
      final requestedPages2 = <int>[];
      final apiTruncated = _buildApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          final page = int.parse(request.url.queryParameters['page'] ?? '1');
          requestedPages2.add(page);
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': List<Map<String, dynamic>>.generate(
              100,
              (i) => _periodJson(
                id: 'p-$page-$i',
                name: 'Periode $page-$i',
                startDate: '2025-01-01',
                endDate: '2025-01-31',
              ),
            ),
          });
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': _unconfirmedTrackingJson(_kDateA),
        });
      });

      final ctrlTruncated = TrackingController(
        api: apiTruncated,
        now: _fixedNow,
      );
      addTearDown(ctrlTruncated.dispose);
      await ctrlTruncated.loadInitial();

      expect(requestedPages2, List<int>.generate(10, (i) => i + 1));
      expect(ctrlTruncated.periods, hasLength(1000));
      expect(ctrlTruncated.isPeriodsTruncated, isTrue);

      // 3) Page-2 500 failure fails closed without presenting partial list or false noCoveringPeriod
      final apiFailPage2 = _buildApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          final page = int.parse(request.url.queryParameters['page'] ?? '1');
          if (page == 1) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': List<Map<String, dynamic>>.generate(
                100,
                (i) => _periodJson(
                  id: 'p-$i',
                  name: 'Periode $i',
                  startDate: '2025-01-01',
                  endDate: '2025-01-31',
                ),
              ),
            });
          }
          return _errorResponse(
            statusCode: 500,
            errorCode: 'INTERNAL_SERVER_ERROR',
            message: 'Period page 2 failed',
          );
        }
        return _errorResponse(
          statusCode: 404,
          errorCode: 'NOT_FOUND',
          message: 'Should not be reached',
        );
      });

      final ctrlFail = TrackingController(api: apiFailPage2, now: _fixedNow);
      addTearDown(ctrlFail.dispose);
      await ctrlFail.loadInitial();

      expect(ctrlFail.loadErrorMessage, isNotNull);
      expect(ctrlFail.periods, isEmpty);
      expect(ctrlFail.isPeriodsTruncated, isFalse);
      expect(ctrlFail.noCoveringPeriod, isFalse);
    });
  });

  group('TrackingController 3-outcome, ambiguous POST reconciliation, and P1 disposal', () {
    test('POST 201 + follow-up GET 500 on same date returns true with success message, needsRefresh, and refreshWarningMessage (no mutationErrorMessage)', () async {
      var trackingGetCount = 0;
      final api = _buildApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _defaultPeriodsJson(),
          });
        }
        if (request.method == 'GET') {
          trackingGetCount += 1;
          if (trackingGetCount == 1) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _unconfirmedTrackingJson(_kDateA),
            });
          }
          return _errorResponse(
            statusCode: 500,
            errorCode: 'INTERNAL_SERVER_ERROR',
            message: 'Follow-up GET failed',
          );
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Created',
          'data': _dailySummaryJson(date: _kDateA, totalAmount: 60000),
        }, statusCode: 201);
      });

      final controller = TrackingController(api: api, now: _fixedNow);
      addTearDown(controller.dispose);
      await controller.loadInitial();

      final ok = await controller.recordDailySummary(
        totalAmountInput: '60000',
        note: 'Makan siang',
      );

      expect(ok, isTrue);
      expect(controller.mutationSuccessMessage, isNotNull);
      expect(controller.needsRefresh, isTrue);
      expect(controller.refreshWarningMessage, contains('Muat Ulang'));
      expect(controller.mutationErrorMessage, isNull);
      // Zero fabricated optimistic DailySummaryTracking
      expect(controller.tracking?.status, TrackingStatus.unknown);
    });

    test('invalidates stale pre-POST read after confirmed POST 201 and before follow-up GET so stale data cannot overwrite UI', () async {
      final staleReadReached = Completer<void>();
      final staleReadCompleter = Completer<http.Response>();
      final followUpGetReached = Completer<void>();
      final followUpGetCompleter = Completer<http.Response>();
      var trackingGetCalls = 0;

      final api = _buildApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _defaultPeriodsJson(),
          });
        }
        if (request.method == 'GET') {
          trackingGetCalls += 1;
          if (trackingGetCalls == 1) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _detailTrackingJson(
                _kDateA,
                status: 'COMPLETE',
                detailIds: const <String>[],
              ),
            });
          }
          if (trackingGetCalls == 2) {
            // Stale pre-POST refresh held open
            staleReadReached.complete();
            return staleReadCompleter.future;
          }
          followUpGetReached.complete();
          return followUpGetCompleter.future;
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Created',
          'data': _dailySummaryJson(
            date: _kDateA,
            totalAmount: 55000,
            note: null,
          ),
        }, statusCode: 201);
      });

      final controller = TrackingController(api: api, now: _fixedNow);
      addTearDown(controller.dispose);
      await controller.loadInitial();
      expect(controller.tracking?.status, TrackingStatus.complete);

      // Start a slow refresh BEFORE POST and wait until its GET is in flight
      final staleRefreshFuture = controller.refresh();
      await staleReadReached.future;

      // Submit Daily Summary -> POST 201 confirms, invalidates stale read BEFORE follow-up GET
      final postFuture = controller.recordDailySummary(
        totalAmountInput: '55000',
      );
      await followUpGetReached.future;

      // Now complete the stale pre-POST read while follow-up GET is in flight
      staleReadCompleter.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': _unconfirmedTrackingJson(_kDateA, status: 'UNKNOWN'),
        }),
      );
      await staleRefreshFuture;

      // Stale UNKNOWN response must NOT have overwritten tracking
      expect(controller.tracking?.status, TrackingStatus.complete);
      expect(controller.isLoading, isFalse);

      // Complete follow-up GET -> transitions cleanly to DAILY_SUMMARY
      followUpGetCompleter.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': _summaryTrackingJson(_kDateA, totalAmount: 55000, note: null),
        }),
      );
      expect(await postFuture, isTrue);
      expect(controller.tracking?.status, TrackingStatus.dailySummary);
      expect(controller.tracking?.summary?.totalAmount, 55000);
    });

    test('ambiguous POST failure reconciles via single read-only GET (matching summary, non-matching summary, non-summary, and failed recon GET) with zero POST retries', () async {
      // 1B-a: NetworkApiException -> recon GET finds matching DAILY_SUMMARY
      {
        var postCalls = 0;
        var getCalls = 0;
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            getCalls += 1;
            if (getCalls == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _unconfirmedTrackingJson(_kDateA),
              });
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _summaryTrackingJson(
                _kDateA,
                totalAmount: 75000,
                note: 'Catatan cocok',
              ),
            });
          }
          postCalls += 1;
          throw http.ClientException('Connection dropped after send');
        });

        final ctrl = TrackingController(api: api, now: _fixedNow);
        addTearDown(ctrl.dispose);
        await ctrl.loadInitial();

        final ok = await ctrl.recordDailySummary(
          totalAmountInput: '75000',
          note: 'Catatan cocok',
        );
        expect(ok, isTrue);
        expect(postCalls, 1);
        expect(getCalls, 2);
        expect(ctrl.tracking?.status, TrackingStatus.dailySummary);
        expect(ctrl.mutationSuccessMessage, isNotNull);
        expect(ctrl.mutationErrorMessage, isNull);
        expect(ctrl.needsRefresh, isFalse);
      }

      // 1B-b: 500 -> recon GET finds non-matching DAILY_SUMMARY
      {
        var postCalls = 0;
        var getCalls = 0;
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            getCalls += 1;
            if (getCalls == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _unconfirmedTrackingJson(_kDateA),
              });
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _summaryTrackingJson(
                _kDateA,
                totalAmount: 99000,
                note: 'Dari perangkat lain',
              ),
            });
          }
          postCalls += 1;
          return _errorResponse(
            statusCode: 500,
            errorCode: 'INTERNAL_SERVER_ERROR',
            message: 'Gateway error',
          );
        });

        final ctrl = TrackingController(api: api, now: _fixedNow);
        addTearDown(ctrl.dispose);
        await ctrl.loadInitial();

        final ok = await ctrl.recordDailySummary(totalAmountInput: '75000');
        expect(ok, isFalse);
        expect(postCalls, 1);
        expect(ctrl.tracking?.status, TrackingStatus.dailySummary);
        expect(ctrl.tracking?.summary?.totalAmount, 99000);
        expect(ctrl.refreshWarningMessage, isNotNull);
        expect(ctrl.mutationSuccessMessage, isNull);
      }

      // 1B-c: 500 -> recon GET finds UNKNOWN (not persisted)
      {
        var postCalls = 0;
        var getCalls = 0;
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            getCalls += 1;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _unconfirmedTrackingJson(_kDateA),
            });
          }
          postCalls += 1;
          return _errorResponse(
            statusCode: 500,
            errorCode: 'INTERNAL_SERVER_ERROR',
            message: 'Server failed before commit',
          );
        });

        final ctrl = TrackingController(api: api, now: _fixedNow);
        addTearDown(ctrl.dispose);
        await ctrl.loadInitial();

        final ok = await ctrl.recordDailySummary(totalAmountInput: '75000');
        expect(ok, isFalse);
        expect(postCalls, 1);
        expect(getCalls, 2);
        expect(ctrl.mutationErrorMessage, isNotNull);
        expect(ctrl.needsRefresh, isFalse);
      }

      // 1B-d: Network error -> recon GET also fails (status unverified)
      {
        var postCalls = 0;
        var getCalls = 0;
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            getCalls += 1;
            if (getCalls == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _unconfirmedTrackingJson(_kDateA),
              });
            }
            throw http.ClientException('Still offline');
          }
          postCalls += 1;
          throw http.ClientException('Offline');
        });

        final ctrl = TrackingController(api: api, now: _fixedNow);
        addTearDown(ctrl.dispose);
        await ctrl.loadInitial();

        final ok = await ctrl.recordDailySummary(totalAmountInput: '75000');
        expect(ok, isFalse);
        expect(postCalls, 1);
        expect(getCalls, 2);
        expect(ctrl.needsRefresh, isTrue);
        expect(ctrl.refreshWarningMessage, contains('Muat Ulang'));
        expect(ctrl.mutationSuccessMessage, isNull);
        expect(ctrl.mutationErrorMessage, isNull);
      }
    });

    test('P1 disposal: updateStatus returns true on 200 and false on 500/network with 0 post-disposal notifications or state mutations', () async {
      for (final mode in const <String>['ok', 'server500', 'network']) {
        final putReached = Completer<void>();
        final putResponse = Completer<http.Response>();
        var disposed = false;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _unconfirmedTrackingJson(_kDateA),
            });
          }
          putReached.complete();
          return putResponse.future;
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        await controller.loadInitial();

        var postDisposeNotifications = 0;
        controller.addListener(() {
          if (disposed) {
            postDisposeNotifications += 1;
          }
        });

        final future = controller.updateStatus(TrackingStatus.complete);
        await putReached.future;

        final submittingBefore = controller.isSubmitting;
        final trackingBefore = controller.tracking;
        disposed = true;
        controller.dispose();

        if (mode == 'ok') {
          putResponse.complete(
            _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Updated',
              'data': _detailTrackingJson(
                _kDateA,
                status: 'COMPLETE',
                detailIds: const <String>[],
              ),
            }),
          );
        } else if (mode == 'server500') {
          putResponse.complete(
            _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_SERVER_ERROR',
              message: 'Failed',
            ),
          );
        } else {
          putResponse.completeError(http.ClientException('Dropped'));
        }

        expect(await future, mode == 'ok', reason: 'mode=$mode');
        expect(postDisposeNotifications, 0);
        expect(controller.isSubmitting, submittingBefore);
        expect(controller.tracking, same(trackingBefore));
      }
    });

    test('P1 disposal: recordDailySummary during pending POST returns true on 201 and false on error with 0 follow-up/reconciliation GETs and 0 post-disposal notifications', () async {
      for (final mode in const <String>['ok201', 'server500', 'network']) {
        final postReached = Completer<void>();
        final postResponse = Completer<http.Response>();
        var disposed = false;
        var postDisposeGets = 0;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            if (disposed) {
              postDisposeGets += 1;
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _unconfirmedTrackingJson(_kDateA),
            });
          }
          postReached.complete();
          return postResponse.future;
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        await controller.loadInitial();

        var postDisposeNotifications = 0;
        controller.addListener(() {
          if (disposed) {
            postDisposeNotifications += 1;
          }
        });

        final future = controller.recordDailySummary(totalAmountInput: '50000');
        await postReached.future;
        disposed = true;
        controller.dispose();

        if (mode == 'ok201') {
          postResponse.complete(
            _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': _dailySummaryJson(date: _kDateA, totalAmount: 50000),
            }, statusCode: 201),
          );
        } else if (mode == 'server500') {
          postResponse.complete(
            _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_SERVER_ERROR',
              message: 'Failed',
            ),
          );
        } else {
          postResponse.completeError(http.ClientException('Dropped'));
        }

        expect(await future, mode == 'ok201', reason: 'mode=$mode');
        expect(postDisposeGets, 0, reason: 'mode=$mode');
        expect(postDisposeNotifications, 0, reason: 'mode=$mode');
      }
    });

    test('P1 disposal: recordDailySummary during follow-up GET after 201 returns true with 0 post-disposal notifications (200 and 500 reload)', () async {
      for (final reloadFails in const <bool>[false, true]) {
        final followUpReached = Completer<void>();
        final followUpResponse = Completer<http.Response>();
        var getCount = 0;
        var disposed = false;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            getCount += 1;
            if (getCount == 1) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _unconfirmedTrackingJson(_kDateA),
              });
            }
            followUpReached.complete();
            return followUpResponse.future;
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': _dailySummaryJson(date: _kDateA, totalAmount: 50000),
          }, statusCode: 201);
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        await controller.loadInitial();

        var postDisposeNotifications = 0;
        controller.addListener(() {
          if (disposed) {
            postDisposeNotifications += 1;
          }
        });

        final future = controller.recordDailySummary(totalAmountInput: '50000');
        await followUpReached.future;
        final trackingBefore = controller.tracking;
        disposed = true;
        controller.dispose();

        if (reloadFails) {
          followUpResponse.complete(
            _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_SERVER_ERROR',
              message: 'Reload error',
            ),
          );
        } else {
          followUpResponse.complete(
            _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _summaryTrackingJson(_kDateA, totalAmount: 50000),
            }),
          );
        }

        expect(await future, isTrue);
        expect(postDisposeNotifications, 0);
        expect(controller.tracking, same(trackingBefore));
      }
    });

    test('date-switch read race discards stale data and stale 500 errors from superseded dates', () async {
      final dateADataReached = Completer<void>();
      final dateADataCompleter = Completer<http.Response>();
      final dateAErrorReached = Completer<void>();
      final dateAErrorCompleter = Completer<http.Response>();
      var dateACalls = 0;

      final api = _buildApi((request) async {
        if (request.url.path == '/api/v1/periods') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _defaultPeriodsJson(),
          });
        }
        if (request.url.path.endsWith('/$_kDateA')) {
          dateACalls += 1;
          if (dateACalls == 1) {
            dateADataReached.complete();
            return dateADataCompleter.future;
          }
          dateAErrorReached.complete();
          return dateAErrorCompleter.future;
        }
        return _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': _detailTrackingJson(
            _kDateB,
            status: 'NO_SPENDING',
            detailIds: const <String>[],
          ),
        });
      });

      final controller = TrackingController(api: api, now: _fixedNow);
      addTearDown(controller.dispose);

      final slowA1 = controller.loadForDate(_kDateA);
      await dateADataReached.future;
      final fastB1 = controller.loadForDate(_kDateB);
      await fastB1;
      expect(controller.selectedDate, _kDateB);
      expect(controller.tracking?.status, TrackingStatus.noSpending);

      dateADataCompleter.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': _detailTrackingJson(_kDateA, status: 'COMPLETE'),
        }),
      );
      await slowA1;
      expect(controller.selectedDate, _kDateB);
      expect(controller.tracking?.status, TrackingStatus.noSpending);
      expect(controller.loadErrorMessage, isNull);

      final slowA2 = controller.loadForDate(_kDateA);
      await dateAErrorReached.future;
      final fastB2 = controller.loadForDate(_kDateB);
      await fastB2;
      dateAErrorCompleter.complete(
        _errorResponse(
          statusCode: 500,
          errorCode: 'INTERNAL_SERVER_ERROR',
          message: 'Stale Date A error',
        ),
      );
      await slowA2;
      expect(controller.selectedDate, _kDateB);
      expect(controller.tracking?.status, TrackingStatus.noSpending);
      expect(controller.loadErrorMessage, isNull);
    });
  });

  group(
    'TrackingController single-flight and mutation-vs-date-switch concurrency',
    () {
      test('single-flight blocks concurrent writes while allowing Date B navigation/reads and re-enables writes after Date A settles', () async {
        final firstWriteReached = Completer<void>();
        final firstWriteResponse = Completer<http.Response>();
        var putCalls = 0;
        var postCalls = 0;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            final date = request.url.pathSegments.last;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _unconfirmedTrackingJson(date),
            });
          }
          if (request.method == 'PUT') {
            putCalls += 1;
            if (putCalls == 1) {
              firstWriteReached.complete();
              return firstWriteResponse.future;
            }
            final date = request.url.pathSegments.last;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Updated',
              'data': _detailTrackingJson(
                date,
                status: 'COMPLETE',
                detailIds: const <String>[],
              ),
            });
          }
          postCalls += 1;
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': _dailySummaryJson(date: _kDateB),
          }, statusCode: 201);
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        addTearDown(controller.dispose);
        await controller.loadInitial();

        final firstPut = controller.updateStatus(TrackingStatus.complete);
        await firstWriteReached.future;
        expect(controller.isSubmitting, isTrue);

        // Date B navigation/read MUST NOT be blocked by Date A's pending write
        expect(await controller.loadForDate(_kDateB), isTrue);
        expect(controller.selectedDate, _kDateB);
        expect(controller.tracking?.trackingDate, _kDateB);
        expect(controller.isLoading, isFalse);

        // Concurrent writes remain blocked while Date A's write is in flight
        expect(
          await controller.updateStatus(TrackingStatus.noSpending),
          isFalse,
        );
        expect(
          await controller.recordDailySummary(totalAmountInput: '30000'),
          isFalse,
        );
        expect(putCalls, 1);
        expect(postCalls, 0);

        // Complete Date A's write -> re-enables Date B writes cleanly without disturbing Date B view
        firstWriteResponse.complete(
          _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Updated',
            'data': _detailTrackingJson(
              _kDateA,
              status: 'COMPLETE',
              detailIds: const <String>[],
            ),
          }),
        );
        expect(await firstPut, isTrue);
        expect(controller.isSubmitting, isFalse);
        expect(controller.selectedDate, _kDateB);
        expect(controller.tracking?.status, TrackingStatus.unknown);

        // Now Date B write succeeds
        expect(await controller.updateStatus(TrackingStatus.complete), isTrue);
        expect(putCalls, 2);
        expect(controller.tracking?.trackingDate, _kDateB);
        expect(controller.tracking?.status, TrackingStatus.complete);
      });

      test('PUT for Date A succeeds after navigation to Date B without overwriting Date B view or misattributing feedback', () async {
        final putDateAReached = Completer<void>();
        final putDateAResponse = Completer<http.Response>();
        String? putPath;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            final date = request.url.pathSegments.last;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': date == _kDateB
                  ? _unconfirmedTrackingJson(_kDateB, status: 'INCOMPLETE')
                  : _unconfirmedTrackingJson(_kDateA, status: 'UNKNOWN'),
            });
          }
          putPath = request.url.path;
          putDateAReached.complete();
          return putDateAResponse.future;
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        addTearDown(controller.dispose);
        await controller.loadInitial();

        final putFuture = controller.updateStatus(TrackingStatus.complete);
        await putDateAReached.future;

        // Navigate to Date B while Date A PUT is pending; Date B GET finishes first
        await controller.loadForDate(_kDateB);
        expect(controller.selectedDate, _kDateB);
        expect(controller.tracking?.status, TrackingStatus.incomplete);
        expect(controller.isLoading, isFalse);

        // Resolve Date A PUT -> returns true, Date B untouched, zero misattributed feedback
        putDateAResponse.complete(
          _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Updated',
            'data': _detailTrackingJson(
              _kDateA,
              status: 'COMPLETE',
              detailIds: const <String>[],
            ),
          }),
        );
        expect(await putFuture, isTrue);
        expect(putPath, '/api/v1/tracking/days/$_kDateA');
        expect(controller.selectedDate, _kDateB);
        expect(controller.tracking?.trackingDate, _kDateB);
        expect(controller.tracking?.status, TrackingStatus.incomplete);
        expect(controller.isLoading, isFalse);
        expect(controller.mutationSuccessMessage, isNull);
        expect(controller.mutationErrorMessage, isNull);
      });

      test('POST for Date A succeeds after navigation to Date B using captured snapshot with 0 unnecessary follow-up GETs', () async {
        final postDateAReached = Completer<void>();
        final postDateAResponse = Completer<http.Response>();
        String? postPath;
        Map<String, dynamic>? postBody;
        var dateAGetCallsAfterNav = 0;
        var navigatedToB = false;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            final date = request.url.pathSegments.last;
            if (navigatedToB && date == _kDateA) {
              dateAGetCallsAfterNav += 1;
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _unconfirmedTrackingJson(date),
            });
          }
          postPath = request.url.path;
          postBody = jsonDecode(request.body) as Map<String, dynamic>;
          postDateAReached.complete();
          return postDateAResponse.future;
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        addTearDown(controller.dispose);
        await controller.loadInitial();

        final postFuture = controller.recordDailySummary(
          totalAmountInput: '40000',
          note: 'Ringkasan A',
        );
        await postDateAReached.future;

        navigatedToB = true;
        await controller.loadForDate(_kDateB);
        expect(controller.selectedDate, _kDateB);
        expect(controller.tracking?.trackingDate, _kDateB);

        postDateAResponse.complete(
          _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': _dailySummaryJson(
              date: _kDateA,
              totalAmount: 40000,
              note: 'Ringkasan A',
            ),
          }, statusCode: 201),
        );

        expect(await postFuture, isTrue);
        expect(postPath, '/api/v1/tracking/days/$_kDateA/summary');
        expect(postBody, <String, dynamic>{
          'period_id': _kPeriodNov,
          'total_amount': 40000,
          'note': 'Ringkasan A',
        });
        expect(dateAGetCallsAfterNav, 0);
        expect(controller.selectedDate, _kDateB);
        expect(controller.tracking?.trackingDate, _kDateB);
        expect(controller.mutationSuccessMessage, isNull);
        expect(controller.refreshWarningMessage, isNull);
      });

      test('POST for Date A succeeds, then follow-up GET on original Date A fails after navigation to Date B without polluting Date B', () async {
        final followUpDateAGetReached = Completer<void>();
        final followUpDateAGetResponse = Completer<http.Response>();
        final followUpGetPaths = <String>[];
        var dateAGetCount = 0;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            final date = request.url.pathSegments.last;
            if (date == _kDateA) {
              dateAGetCount += 1;
              if (dateAGetCount == 1) {
                return _jsonResponse(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': _unconfirmedTrackingJson(_kDateA),
                });
              }
              followUpGetPaths.add(request.url.path);
              followUpDateAGetReached.complete();
              return followUpDateAGetResponse.future;
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _detailTrackingJson(
                _kDateB,
                status: 'NO_SPENDING',
                detailIds: const <String>[],
              ),
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': _dailySummaryJson(date: _kDateA, totalAmount: 65000),
          }, statusCode: 201);
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        addTearDown(controller.dispose);
        await controller.loadInitial();

        final postFuture = controller.recordDailySummary(
          totalAmountInput: '65000',
        );
        await followUpDateAGetReached.future;

        // Navigate to Date B while Date A's follow-up GET is pending
        await controller.loadForDate(_kDateB);
        expect(controller.selectedDate, _kDateB);
        expect(controller.tracking?.status, TrackingStatus.noSpending);

        // Fail Date A's follow-up GET -> POST still returns true, Date B untouched
        followUpDateAGetResponse.complete(
          _errorResponse(
            statusCode: 500,
            errorCode: 'INTERNAL_SERVER_ERROR',
            message: 'Follow-up failed',
          ),
        );

        expect(await postFuture, isTrue);
        expect(followUpGetPaths, <String>['/api/v1/tracking/days/$_kDateA']);
        expect(controller.selectedDate, _kDateB);
        expect(controller.tracking?.trackingDate, _kDateB);
        expect(controller.tracking?.status, TrackingStatus.noSpending);
        expect(controller.isLoading, isFalse);
        expect(controller.needsRefresh, isFalse);
        expect(controller.refreshWarningMessage, isNull);
        expect(controller.mutationErrorMessage, isNull);
        expect(controller.mutationSuccessMessage, isNull);
      });

      test('Date A mutation completion does not invalidate a newer in-flight Date B read', () async {
        final putDateAReached = Completer<void>();
        final putDateAResponse = Completer<http.Response>();
        final getDateBReached = Completer<void>();
        final getDateBResponse = Completer<http.Response>();

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            if (request.url.path.endsWith('/$_kDateB')) {
              getDateBReached.complete();
              return getDateBResponse.future;
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _unconfirmedTrackingJson(_kDateA),
            });
          }
          putDateAReached.complete();
          return putDateAResponse.future;
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        addTearDown(controller.dispose);
        await controller.loadInitial();

        final putDateAFuture = controller.updateStatus(TrackingStatus.complete);
        await putDateAReached.future;

        // Start Date B read and hold it pending
        final loadDateBFuture = controller.loadForDate(_kDateB);
        await getDateBReached.future;
        expect(controller.selectedDate, _kDateB);
        expect(controller.isLoading, isTrue);

        // Complete Date A mutation BEFORE Date B read completes
        putDateAResponse.complete(
          _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Updated',
            'data': _detailTrackingJson(
              _kDateA,
              status: 'COMPLETE',
              detailIds: const <String>[],
            ),
          }),
        );
        expect(await putDateAFuture, isTrue);

        // Date B read MUST still be active (not invalidated) and Date A data not shown
        expect(controller.selectedDate, _kDateB);
        expect(controller.isLoading, isTrue);
        expect(controller.tracking, isNull);

        // Complete Date B read -> lands cleanly
        getDateBResponse.complete(
          _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _detailTrackingJson(
              _kDateB,
              status: 'NO_SPENDING',
              detailIds: const <String>[],
            ),
          }),
        );
        await loadDateBFuture;

        expect(controller.selectedDate, _kDateB);
        expect(controller.isLoading, isFalse);
        expect(controller.tracking?.trackingDate, _kDateB);
        expect(controller.tracking?.status, TrackingStatus.noSpending);
      });

      test('failed Date A mutations (definitive 4xx and ambiguous 500) after navigation to Date B skip reconciliation GET and do not misattribute errors to Date B', () async {
        for (final statusCode in const <int>[409, 500]) {
          final postReached = Completer<void>();
          final postResponse = Completer<http.Response>();
          var reconDateAGetCalls = 0;
          var navigated = false;

          final api = _buildApi((request) async {
            if (request.url.path == '/api/v1/periods') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _defaultPeriodsJson(),
              });
            }
            if (request.method == 'GET') {
              final date = request.url.pathSegments.last;
              if (navigated && date == _kDateA) {
                reconDateAGetCalls += 1;
              }
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _unconfirmedTrackingJson(date),
              });
            }
            postReached.complete();
            return postResponse.future;
          });

          final controller = TrackingController(api: api, now: _fixedNow);
          addTearDown(controller.dispose);
          await controller.loadInitial();

          final postFuture = controller.recordDailySummary(
            totalAmountInput: '50000',
          );
          await postReached.future;

          navigated = true;
          await controller.loadForDate(_kDateB);

          postResponse.complete(
            _errorResponse(
              statusCode: statusCode,
              errorCode: statusCode == 409
                  ? 'CONFLICT'
                  : 'INTERNAL_SERVER_ERROR',
              message: 'Date A failure $statusCode',
            ),
          );

          expect(await postFuture, isFalse);
          expect(reconDateAGetCalls, 0);
          expect(controller.selectedDate, _kDateB);
          expect(controller.mutationErrorMessage, isNull);
          expect(controller.mutationSuccessMessage, isNull);
          expect(controller.refreshWarningMessage, isNull);
          expect(controller.needsRefresh, isFalse);
        }
      });
    },
  );

  group('TrackingPage widget, accessibility, and responsive tests', () {
    testWidgets(
      'renders NO_SPENDING distinctly from UNKNOWN/INCOMPLETE and updates status via check-in button',
      (WidgetTester tester) async {
        var currentStatus = 'UNKNOWN';
        String? lastPutStatus;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': currentStatus == 'NO_SPENDING'
                  ? _detailTrackingJson(
                      _kDateA,
                      status: 'NO_SPENDING',
                      detailIds: const <String>[],
                    )
                  : _unconfirmedTrackingJson(_kDateA, status: currentStatus),
            });
          }
          if (request.method == 'PUT') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            lastPutStatus = body['status'] as String;
            currentStatus = lastPutStatus!;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Updated',
              'data': currentStatus == 'NO_SPENDING'
                  ? _detailTrackingJson(
                      _kDateA,
                      status: 'NO_SPENDING',
                      detailIds: const <String>[],
                    )
                  : _unconfirmedTrackingJson(_kDateA, status: currentStatus),
            });
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TrackingPage(api: api, now: _fixedNow),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // UNKNOWN explicitly distinguished from Rp0
        expect(find.text('Belum Dikonfirmasi'), findsOneWidget);
        expect(
          find.textContaining('tidak dihitung sebagai Rp0'),
          findsOneWidget,
        );

        // Tap "Tidak Ada Pengeluaran" -> PUT NO_SPENDING
        final noSpendingBtn = find.byKey(
          const Key('tracking_status_no_spending_button'),
        );
        await tester.ensureVisible(noSpendingBtn);
        await tester.tap(noSpendingBtn);
        await tester.pumpAndSettle();

        expect(lastPutStatus, 'NO_SPENDING');
        expect(
          find.text('Tidak Ada Pengeluaran (Rp0 Terkonfirmasi)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders DAILY_SUMMARY strictly read-only with untruncated Rupiah, locked PUT buttons, hidden summary form, and zero edit/delete actions',
      (WidgetTester tester) async {
        var putCalls = 0;
        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _summaryTrackingJson(
                _kDateA,
                totalAmount: 1250000,
                note: 'Pengeluaran seminar kampus',
              ),
            });
          }
          putCalls += 1;
          return _errorResponse(
            statusCode: 500,
            errorCode: 'UNEXPECTED',
            message: 'Should not call PUT',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TrackingPage(api: api, now: _fixedNow),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('tracking_daily_summary_readonly_card')),
          findsOneWidget,
        );
        expect(
          find.text('Total Ringkasan Harian: Rp1.250.000'),
          findsOneWidget,
        );
        expect(
          find.text('Catatan: Pengeluaran seminar kampus'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('tracking_daily_summary_lock_notice')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('tracking_summary_form_card')),
          findsNothing,
        );

        // Zero Edit/Delete summary actions invented
        expect(find.textContaining('Edit Ringkasan'), findsNothing);
        expect(find.textContaining('Hapus Ringkasan'), findsNothing);

        // All 4 check-in PUT buttons disabled
        final completeBtn = tester.widget<FilledButton>(
          find.byKey(const Key('tracking_status_complete_button')),
        );
        final noSpendBtn = tester.widget<FilledButton>(
          find.byKey(const Key('tracking_status_no_spending_button')),
        );
        final incompleteBtn = tester.widget<OutlinedButton>(
          find.byKey(const Key('tracking_status_incomplete_button')),
        );
        final unknownBtn = tester.widget<OutlinedButton>(
          find.byKey(const Key('tracking_status_unknown_button')),
        );
        expect(completeBtn.onPressed, isNull);
        expect(noSpendBtn.onPressed, isNull);
        expect(incompleteBtn.onPressed, isNull);
        expect(unknownBtn.onPressed, isNull);
        expect(putCalls, 0);
      },
    );

    testWidgets(
      'submits Daily Summary form with exact POST payload and transitions to read-only DAILY_SUMMARY view',
      (WidgetTester tester) async {
        Map<String, dynamic>? capturedPostBody;
        var summaryCreated = false;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          if (request.method == 'GET') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': summaryCreated
                  ? _summaryTrackingJson(
                      _kDateA,
                      totalAmount: 85000,
                      note: 'Makan & print tugas',
                    )
                  : _unconfirmedTrackingJson(_kDateA),
            });
          }
          if (request.method == 'POST') {
            capturedPostBody = jsonDecode(request.body) as Map<String, dynamic>;
            summaryCreated = true;
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'Created',
              'data': _dailySummaryJson(
                date: _kDateA,
                totalAmount: 85000,
                note: 'Makan & print tugas',
              ),
            }, statusCode: 201);
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unexpected',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TrackingPage(api: api, now: _fixedNow),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final amountInput = find.byKey(
          const Key('tracking_summary_amount_input'),
        );
        final noteInput = find.byKey(const Key('tracking_summary_note_input'));
        final submitBtn = find.byKey(
          const Key('tracking_summary_submit_button'),
        );

        await tester.ensureVisible(amountInput);
        await tester.enterText(amountInput, 'Rp 85.000');
        await tester.enterText(noteInput, '  Makan & print tugas  ');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(capturedPostBody, <String, dynamic>{
          'period_id': _kPeriodNov,
          'total_amount': 85000,
          'note': 'Makan & print tugas',
        });
        expect(
          find.byKey(const Key('tracking_daily_summary_readonly_card')),
          findsOneWidget,
        );
        expect(find.text('Total Ringkasan Harian: Rp85.000'), findsOneWidget);
        expect(
          find.byKey(const Key('tracking_summary_form_card')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'renders 404 uncovered-date empty state with >=44dp Settings CTA and load error retry',
      (WidgetTester tester) async {
        var navigatedToSettings = false;
        var failFirst = true;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            if (failFirst) {
              return _errorResponse(
                statusCode: 500,
                errorCode: 'INTERNAL_SERVER_ERROR',
                message: 'Temporary error',
              );
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Daily tracking record not found',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TrackingPage(
                api: api,
                now: _fixedNow,
                onNavigateToSettings: () => navigatedToSettings = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final retryBtn = find.byKey(const Key('tracking_retry_button'));
        expect(retryBtn, findsOneWidget);
        expect(tester.getSize(retryBtn).height, greaterThanOrEqualTo(44.0));

        failFirst = false;
        await tester.tap(retryBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('tracking_no_period_card')),
          findsOneWidget,
        );
        final settingsBtn = find.byKey(
          const Key('tracking_go_settings_button'),
        );
        expect(tester.getSize(settingsBtn).height, greaterThanOrEqualTo(44.0));
        await tester.tap(settingsBtn);
        await tester.pumpAndSettle();
        expect(navigatedToSettings, isTrue);
      },
    );

    testWidgets(
      'injected controller initializes once across parent rebuilds and is not disposed on unmount',
      (WidgetTester tester) async {
        var trackingGetCalls = 0;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          trackingGetCalls += 1;
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _unconfirmedTrackingJson(_kDateA),
          });
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TrackingPage(api: api, controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(trackingGetCalls, 1);

        // Parent rebuild does not re-initialize
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              appBar: AppBar(title: const Text('Rebuild')),
              body: TrackingPage(api: api, controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(trackingGetCalls, 1);

        // Unmount page: injected controller stays alive
        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: const Scaffold(body: SizedBox.shrink()),
          ),
        );
        await tester.pumpAndSettle();

        var notified = false;
        controller.addListener(() => notified = true);
        await controller.refresh();
        expect(notified, isTrue);
        expect(trackingGetCalls, 2);
      },
    );

    testWidgets(
      'renders cleanly at 320x640 narrow viewport across UNKNOWN and DAILY_SUMMARY states with >=44dp targets and untruncated Rupiah',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        var showSummary = false;
        const longNote =
            'Catatan pengeluaran harian yang cukup panjang untuk menguji pembungkusan teks pada layar sempit 320dp';

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/periods') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _defaultPeriodsJson(),
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': showSummary
                ? _summaryTrackingJson(
                    _kDateA,
                    totalAmount: 1250000,
                    note: longNote,
                  )
                : _unconfirmedTrackingJson(_kDateA),
          });
        });

        final controller = TrackingController(api: api, now: _fixedNow);
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: TrackingPage(api: api, controller: controller),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (final key in const <Key>[
          Key('tracking_refresh_button'),
          Key('tracking_prev_day_button'),
          Key('tracking_next_day_button'),
          Key('tracking_today_button'),
          Key('tracking_load_date_button'),
        ]) {
          expect(
            tester.getSize(find.byKey(key)).height,
            greaterThanOrEqualTo(44.0),
          );
        }

        for (final key in const <Key>[
          Key('tracking_status_complete_button'),
          Key('tracking_status_no_spending_button'),
          Key('tracking_status_incomplete_button'),
          Key('tracking_status_unknown_button'),
          Key('tracking_summary_submit_button'),
        ]) {
          expect(
            tester.getSize(find.byKey(key)).height,
            greaterThanOrEqualTo(48.0),
          );
        }

        // Switch to DAILY_SUMMARY with large Rupiah and long note at 320x640
        showSummary = true;
        await controller.refresh();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text('Total Ringkasan Harian: Rp1.250.000'),
          findsOneWidget,
        );
        expect(find.text('Catatan: $longNote'), findsOneWidget);
      },
    );
  });
}
