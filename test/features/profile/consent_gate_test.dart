import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/financial/models/financial_models.dart';
import 'package:sakuva/features/profile/consent_gate.dart';

const _adultProfile = UserProfile(
  id: '11111111-1111-4111-8111-111111111111',
  displayName: 'Alya',
  educationLevel: 'Mahasiswa',
  ageGroup: '19-20',
  createdAt: '2026-11-01T00:00:00Z',
);

const _under18Profile = UserProfile(
  id: '11111111-1111-4111-8111-111111111111',
  displayName: 'Dira',
  educationLevel: 'SMA/SMK',
  ageGroup: '17-18',
  createdAt: '2026-11-01T00:00:00Z',
);

http.Response _jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: const <String, String>{'content-type': 'application/json'},
  );
}

void main() {
  test('preserves backend order without timestamp re-sorting', () {
    final gate = evaluateConsentGate(_adultProfile, const <ConsentRecord>[
      ConsentRecord(
        id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2',
        consentType: 'privacy_notice',
        status: 'accepted',
        policyVersion: '1.0',
        recordedAt: '2026-11-24T01:00:00Z',
      ),
      ConsentRecord(
        id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
        consentType: 'privacy_notice',
        status: 'declined',
        policyVersion: '1.0',
        recordedAt: '2026-11-23T01:00:00Z',
      ),
    ]);

    expect(gate.isSatisfied, isTrue);
    expect(gate.missingConsents, isEmpty);
  });

  test(
    'latest declined or revoked record overrides earlier accepted record',
    () {
      final revoked = evaluateConsentGate(
        _under18Profile,
        const <ConsentRecord>[
          ConsentRecord(
            id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb3',
            consentType: 'guardian_acknowledgement',
            status: 'revoked',
            policyVersion: '1.0',
            recordedAt: '2026-11-24T02:00:00Z',
          ),
          ConsentRecord(
            id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb2',
            consentType: 'guardian_acknowledgement',
            status: 'accepted',
            policyVersion: '1.0',
            recordedAt: '2026-11-20T02:00:00Z',
          ),
          ConsentRecord(
            id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1',
            consentType: 'privacy_notice',
            status: 'accepted',
            policyVersion: '1.0',
            recordedAt: '2026-11-20T02:00:00Z',
          ),
        ],
      );

      expect(revoked.isSatisfied, isFalse);
      expect(revoked.requiresGuardianAcknowledgement, isTrue);
      expect(revoked.hasAcceptedGuardianAcknowledgement, isFalse);
      expect(revoked.missingConsents, <String>['guardian_acknowledgement']);
    },
  );

  test(
    'microsecond-differing timestamps and id tie-breaks preserve backend order',
    () {
      final microsecondGate = evaluateConsentGate(
        _adultProfile,
        const <ConsentRecord>[
          ConsentRecord(
            id: '00000000-0000-4000-8000-000000000001',
            consentType: 'privacy_notice',
            status: 'revoked',
            policyVersion: '1.0',
            recordedAt: '2026-11-24T01:00:00.123456Z',
          ),
          ConsentRecord(
            id: 'ffffffff-ffff-4fff-8fff-ffffffffffff',
            consentType: 'privacy_notice',
            status: 'accepted',
            policyVersion: '1.0',
            recordedAt: '2026-11-24T01:00:00.123455Z',
          ),
        ],
      );
      expect(microsecondGate.isSatisfied, isFalse);

      final tieBreakGate = evaluateConsentGate(
        _adultProfile,
        const <ConsentRecord>[
          ConsentRecord(
            id: '22222222-2222-4222-8222-222222222222',
            consentType: 'privacy_notice',
            status: 'declined',
            policyVersion: '1.0',
            recordedAt: '2026-11-24T05:00:00.000000+07:00',
          ),
          ConsentRecord(
            id: '11111111-1111-4111-8111-111111111111',
            consentType: 'privacy_notice',
            status: 'accepted',
            policyVersion: '1.0',
            recordedAt: '2026-11-24T05:00:00.000000+07:00',
          ),
        ],
      );
      expect(tieBreakGate.isSatisfied, isFalse);
    },
  );

  test('invalid timestamp or truncated history fails closed', () {
    expect(isValidIsoTimestamp('2026-02-30T10:00:00Z'), isFalse);
    expect(isValidIsoTimestamp('2026-11-24T10:00:00.123456Z'), isTrue);

    final invalidGate = evaluateConsentGate(
      _adultProfile,
      const <ConsentRecord>[
        ConsentRecord(
          id: 'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
          consentType: 'privacy_notice',
          status: 'accepted',
          policyVersion: '1.0',
          recordedAt: 'not-a-timestamp',
        ),
      ],
    );
    expect(invalidGate.isSatisfied, isFalse);
    expect(invalidGate.failureReason, ConsentGateFailureReason.invalidData);

    expect(isUnder18AgeGroup('17-18'), isTrue);
    expect(isUnder18AgeGroup('under-18'), isTrue);
    expect(isUnder18AgeGroup('<18'), isTrue);
    expect(isUnder18AgeGroup('19-20'), isFalse);
  });

  test('ConsentGateController caps pagination at 5 pages, fails closed on truncation and API errors', () async {
    var pagesFetched = 0;
    final truncatedClient = MockClient((request) async {
      if (request.url.path == '/api/v1/profile') {
        return _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <String, Object?>{
            'id': _under18Profile.id,
            'display_name': _under18Profile.displayName,
            'education_level': _under18Profile.educationLevel,
            'age_group': _under18Profile.ageGroup,
            'created_at': _under18Profile.createdAt,
          },
        });
      }
      pagesFetched += 1;
      final batch = List<Map<String, Object?>>.generate(
        kConsentPageSize,
        (i) => <String, Object?>{
          'id':
              '00000000-0000-4000-8000-${(pagesFetched * 1000 + i).toString().padLeft(12, '0')}',
          'consent_type': 'privacy_notice',
          'status': 'accepted',
          'policy_version': '1.0',
          'recorded_at': '2026-11-24T00:00:00Z',
        },
      );
      return _jsonResponse(<String, Object?>{
        'success': true,
        'message': 'ok',
        'data': batch,
      });
    });

    final controller = ConsentGateController(
      SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => 'valid-jwt',
          httpClient: truncatedClient,
        ),
      ),
    );
    addTearDown(controller.dispose);

    final gate = await controller.refresh();
    expect(pagesFetched, kMaxConsentPages);
    expect(gate.isSatisfied, isFalse);
    expect(gate.failureReason, ConsentGateFailureReason.truncatedHistory);

    final failingController = ConsentGateController(
      SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => 'valid-jwt',
          httpClient: MockClient(
            (_) async => _jsonResponse(<String, Object?>{
              'success': false,
              'message': 'Upstream down',
              'error_code': 'UPSTREAM',
            }, statusCode: 500),
          ),
        ),
      ),
    );
    addTearDown(failingController.dispose);

    final failedGate = await failingController.refresh();
    expect(failedGate.isSatisfied, isFalse);
    expect(failedGate.failureReason, ConsentGateFailureReason.apiError);
  });

  test('stale refresh completing or throwing after reset is discarded without mutating state', () async {
    final profileCompleter = Completer<http.Response>();
    var consentsCalls = 0;
    final controller = ConsentGateController(
      SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => 'valid-jwt',
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/v1/profile') {
              return profileCompleter.future;
            }
            consentsCalls += 1;
            return _jsonResponse(<String, Object?>{
              'success': true,
              'message': 'ok',
              'data': <Object?>[],
            });
          }),
        ),
      ),
    );
    addTearDown(controller.dispose);

    final pending = controller.refresh();
    expect(controller.phase, ConsentLoadPhase.loading);

    controller.reset();
    expect(controller.phase, ConsentLoadPhase.idle);
    expect(controller.profile, isNull);
    expect(controller.isSatisfied, isFalse);

    var notificationsAfterReset = 0;
    controller.addListener(() {
      notificationsAfterReset += 1;
    });

    profileCompleter.complete(
      _jsonResponse(<String, Object?>{
        'success': true,
        'message': 'ok',
        'data': <String, Object?>{
          'id': _adultProfile.id,
          'display_name': _adultProfile.displayName,
          'education_level': _adultProfile.educationLevel,
          'age_group': _adultProfile.ageGroup,
          'created_at': _adultProfile.createdAt,
        },
      }),
    );
    await pending;

    expect(controller.phase, ConsentLoadPhase.idle);
    expect(controller.profile, isNull);
    expect(controller.consents, isEmpty);
    expect(controller.isSatisfied, isFalse);
    expect(consentsCalls, 0);
    expect(notificationsAfterReset, 0);

    final errorCompleter = Completer<http.Response>();
    final errorController = ConsentGateController(
      SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => 'valid-jwt',
          httpClient: MockClient((_) => errorCompleter.future),
        ),
      ),
    );
    addTearDown(errorController.dispose);

    final pendingError = errorController.refresh();
    errorController.reset();
    var errorNotificationsAfterReset = 0;
    errorController.addListener(() {
      errorNotificationsAfterReset += 1;
    });

    errorCompleter.complete(
      _jsonResponse(<String, Object?>{
        'success': false,
        'message': 'Upstream error',
        'error_code': 'UPSTREAM_UNAVAILABLE',
      }, statusCode: 500),
    );
    await pendingError;

    expect(errorController.phase, ConsentLoadPhase.idle);
    expect(errorController.errorMessage, isNull);
    expect(errorController.isSatisfied, isFalse);
    expect(errorNotificationsAfterReset, 0);
  });

  test(
    'stale refresh superseded by newer refresh or disposal is discarded',
    () async {
      final firstCompleter = Completer<http.Response>();
      var profileCalls = 0;
      final controller = ConsentGateController(
        SakuvaFinancialApi(
          SakuvaApiClient(
            config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
            tokenProvider: () => 'valid-jwt',
            httpClient: MockClient((request) async {
              if (request.url.path == '/api/v1/profile') {
                profileCalls += 1;
                if (profileCalls == 1) {
                  return firstCompleter.future;
                }
                return _jsonResponse(<String, Object?>{
                  'success': false,
                  'message': 'Profile not found',
                  'error_code': 'PROFILE_NOT_FOUND',
                }, statusCode: 404);
              }
              return _jsonResponse(<String, Object?>{
                'success': true,
                'message': 'ok',
                'data': <Object?>[],
              });
            }),
          ),
        ),
      );
      addTearDown(controller.dispose);

      final firstRefresh = controller.refresh();
      final secondRefresh = controller.refresh();
      await secondRefresh;

      expect(controller.phase, ConsentLoadPhase.loaded);
      expect(controller.profile, isNull);
      expect(controller.isSatisfied, isFalse);
      expect(
        controller.gate.failureReason,
        ConsentGateFailureReason.profileMissing,
      );

      var staleNotifications = 0;
      controller.addListener(() {
        staleNotifications += 1;
      });

      firstCompleter.complete(
        _jsonResponse(<String, Object?>{
          'success': true,
          'message': 'ok',
          'data': <String, Object?>{
            'id': _adultProfile.id,
            'display_name': _adultProfile.displayName,
            'education_level': _adultProfile.educationLevel,
            'age_group': _adultProfile.ageGroup,
            'created_at': _adultProfile.createdAt,
          },
        }),
      );
      await firstRefresh;

      expect(controller.profile, isNull);
      expect(controller.isSatisfied, isFalse);
      expect(
        controller.gate.failureReason,
        ConsentGateFailureReason.profileMissing,
      );
      expect(staleNotifications, 0);

      final disposeCompleter = Completer<http.Response>();
      final disposableController = ConsentGateController(
        SakuvaFinancialApi(
          SakuvaApiClient(
            config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
            tokenProvider: () => 'valid-jwt',
            httpClient: MockClient((_) => disposeCompleter.future),
          ),
        ),
      );
      final pendingDisposed = disposableController.refresh();
      disposableController.dispose();

      disposeCompleter.complete(
        _jsonResponse(<String, Object?>{
          'success': false,
          'message': 'Server error',
          'error_code': 'INTERNAL_ERROR',
        }, statusCode: 500),
      );
      await pendingDisposed;

      expect(disposableController.phase, ConsentLoadPhase.loading);
      expect(disposableController.errorMessage, isNull);
    },
  );
}
