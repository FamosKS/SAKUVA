import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/router.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/financial/models/financial_models.dart';
import 'package:sakuva/features/profile/consent_gate.dart';
import 'package:sakuva/features/profile/onboarding_controller.dart';
import 'package:sakuva/features/profile/onboarding_page.dart';
import 'package:sakuva/features/profile/settings_controller.dart';
import 'package:sakuva/features/profile/settings_page.dart';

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

Map<String, dynamic> _profileData({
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

Map<String, dynamic> _consentData({
  required String id,
  required String consentType,
  String status = 'accepted',
  String policyVersion = '1.0',
  String recordedAt = '2026-11-24T01:00:00Z',
}) {
  return <String, dynamic>{
    'id': id,
    'consent_type': consentType,
    'status': status,
    'policy_version': policyVersion,
    'recorded_at': recordedAt,
  };
}

SakuvaFinancialApi _buildApi(MockClientHandler handler) {
  final client = SakuvaApiClient(
    config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
    tokenProvider: () => 'test-token',
    httpClient: MockClient(handler),
  );
  return SakuvaFinancialApi(client);
}

void main() {
  // Stage 2A scope: onboarding tests only; Settings-specific tests are deferred to Stage 2B.
  group('OnboardingPage widget behavior', () {
    testWidgets(
      'checkboxes default unchecked and selecting 17-18 reveals separate guardian acknowledgement and legal validation note',
      (WidgetTester tester) async {
        final api = _buildApi((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/profile') {
            return _errorResponse(
              statusCode: 404,
              errorCode: 'PROFILE_NOT_FOUND',
              message: 'Profile not found',
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/consents') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          fail('Unexpected request: ${request.method} ${request.url}');
        });

        final consentController = ConsentGateController(api);
        addTearDown(consentController.dispose);
        await consentController.refresh();

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: OnboardingPage(
                api: api,
                consentController: consentController,
                now: () => DateTime.utc(2026, 11, 24, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Onboarding & Persetujuan'), findsOneWidget);

        final privacyCheckbox = tester.widget<CheckboxListTile>(
          find.byKey(const Key('onboarding_privacy_checkbox')),
        );
        expect(privacyCheckbox.value, isFalse);
        expect(
          find.byKey(const Key('onboarding_guardian_checkbox')),
          findsNothing,
        );

        await tester.tap(find.byKey(const Key('onboarding_age_group')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(kOnboardingAgeGroupOptions.first.label).last,
        );
        await tester.pumpAndSettle();

        final guardianCheckbox = tester.widget<CheckboxListTile>(
          find.byKey(const Key('onboarding_guardian_checkbox')),
        );
        expect(guardianCheckbox.value, isFalse);
        expect(find.text(kUnder18PolicyValidationNote), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly at 320x640 narrow viewport with zero overflow and >=44dp interactive targets',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final api = _buildApi((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/profile') {
            return _errorResponse(
              statusCode: 404,
              errorCode: 'PROFILE_NOT_FOUND',
              message: 'Profile not found',
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/consents') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          fail('Unexpected request: ${request.method} ${request.url}');
        });

        final consentController = ConsentGateController(api);
        addTearDown(consentController.dispose);
        await consentController.refresh();

        await tester.pumpWidget(
          MaterialApp(
            theme: SakuvaTheme.light(),
            home: Scaffold(
              body: OnboardingPage(
                api: api,
                consentController: consentController,
                now: () => DateTime.utc(2026, 11, 24, 10, 0),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final ageGroupFinder = find.byKey(const Key('onboarding_age_group'));
        expect(
          tester.getSize(ageGroupFinder).height,
          greaterThanOrEqualTo(44.0),
        );
        expect(
          find.text(
            'Kelompok usia 17–18 tahun memerlukan persetujuan orang tua/wali.',
          ),
          findsOneWidget,
        );

        await tester.ensureVisible(ageGroupFinder);
        await tester.tap(ageGroupFinder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.text(kOnboardingAgeGroupOptions.first.label).last,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.text(kUnder18PolicyValidationNote), findsOneWidget);
        expect(
          find.byKey(const Key('onboarding_guardian_checkbox')),
          findsOneWidget,
        );

        final submitFinder = find.byKey(const Key('onboarding_submit_profile'));
        await tester.ensureVisible(submitFinder);
        expect(tester.getSize(submitFinder).height, greaterThanOrEqualTo(44.0));
      },
    );
  });

  group('OnboardingController validation and consent safety', () {
    test('upfront validation blocks invalid profile or unchecked consents with 0 HTTP requests', () async {
      var httpCalls = 0;
      final api = _buildApi((request) async {
        httpCalls += 1;
        return _jsonResponse(<String, dynamic>{}, statusCode: 500);
      });
      final consentController = ConsentGateController(api);
      final controller = OnboardingController(
        api: api,
        consentController: consentController,
      );
      addTearDown(() {
        controller.dispose();
        consentController.dispose();
      });

      final missingName = await controller.submitProfileAndConsent(
        displayName: '   ',
        educationLevel: 'Mahasiswa',
        ageGroup: '19-20',
        privacyNoticeAccepted: false,
        guardianAcknowledgementAccepted: false,
      );
      expect(missingName, isFalse);
      expect(controller.validationErrors['display_name'], isNotNull);
      expect(controller.validationErrors['privacy_notice'], isNotNull);
      expect(httpCalls, 0);

      final missingGuardian = await controller.submitProfileAndConsent(
        displayName: 'Dira',
        educationLevel: 'SMA/SMK',
        ageGroup: '17-18',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: false,
      );
      expect(missingGuardian, isFalse);
      expect(
        controller.validationErrors['guardian_acknowledgement'],
        isNotNull,
      );
      expect(httpCalls, 0);
    });

    test('preflight failure before any POST enters preflightFailed (not ambiguousWrite) and recovers to normal first submission without existing consents', () async {
      var failPreflight = true;
      var profileSavedOnServer = false;
      final serverConsents = <Map<String, dynamic>>[];
      var putProfileCalls = 0;
      var postConsentCalls = 0;

      final api = _buildApi((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v1/profile') {
          if (failPreflight) {
            return _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_ERROR',
              message: 'Server sementara sibuk',
            );
          }
          if (!profileSavedOnServer) {
            return _errorResponse(
              statusCode: 404,
              errorCode: 'PROFILE_NOT_FOUND',
              message: 'Profile not found',
            );
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _profileData(),
          });
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/consents') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': serverConsents,
          });
        }
        if (request.method == 'PUT' && request.url.path == '/api/v1/profile') {
          putProfileCalls += 1;
          profileSavedOnServer = true;
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Saved',
            'data': _profileData(),
          });
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/consents') {
          postConsentCalls += 1;
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          final record = _consentData(
            id: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa$postConsentCalls',
            consentType: payload['consent_type'] as String,
            status: payload['status'] as String,
            policyVersion: payload['policy_version'] as String,
          );
          serverConsents.insert(0, record);
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': record,
          }, statusCode: 201);
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final consentController = ConsentGateController(api);
      final controller = OnboardingController(
        api: api,
        consentController: consentController,
      );
      addTearDown(() {
        controller.dispose();
        consentController.dispose();
      });

      // 1. First submit fails during preflight before any write.
      final firstAttempt = await controller.submitProfileAndConsent(
        displayName: 'Alya',
        educationLevel: 'Mahasiswa',
        ageGroup: '19-20',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: false,
      );
      expect(firstAttempt, isFalse);
      expect(controller.hasPreflightFailure, isTrue);
      expect(controller.hasAmbiguousConsentWrite, isFalse);
      expect(
        controller.consentSyncState,
        OnboardingConsentSyncState.preflightFailed,
      );
      expect(putProfileCalls, 0);
      expect(postConsentCalls, 0);

      // 2. Refresh-only recovery succeeds for a brand-new user (404 profile + [] consents).
      failPreflight = false;
      final refreshed = await controller.refreshConsentStatus(
        selectedAgeGroup: '19-20',
      );
      expect(refreshed, isTrue);
      expect(controller.hasPreflightFailure, isFalse);
      expect(controller.hasAmbiguousConsentWrite, isFalse);
      expect(controller.consentSyncState, OnboardingConsentSyncState.ready);
      expect(postConsentCalls, 0);

      // 3. Normal first submission now succeeds cleanly.
      final secondAttempt = await controller.submitProfileAndConsent(
        displayName: 'Alya',
        educationLevel: 'Mahasiswa',
        ageGroup: '19-20',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: false,
      );
      expect(secondAttempt, isTrue);
      expect(controller.profileAndConsentSaved, isTrue);
      expect(putProfileCalls, 1);
      expect(postConsentCalls, 1);
    });

    test('17-18 partial failure (201 privacy_notice, 422 guardian_acknowledgement) skips privacy_notice on retry', () async {
      final postedTypes = <String>[];
      final serverConsents = <Map<String, dynamic>>[];
      var rejectGuardianOnce = true;

      final api = _buildApi((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v1/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _profileData(
              displayName: 'Dira',
              educationLevel: 'SMA/SMK',
              ageGroup: '17-18',
            ),
          });
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/consents') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': serverConsents,
          });
        }
        if (request.method == 'PUT' && request.url.path == '/api/v1/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Saved',
            'data': _profileData(
              displayName: 'Dira',
              educationLevel: 'SMA/SMK',
              ageGroup: '17-18',
            ),
          });
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/consents') {
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          final type = payload['consent_type'] as String;
          postedTypes.add(type);
          if (type == 'guardian_acknowledgement' && rejectGuardianOnce) {
            rejectGuardianOnce = false;
            return _errorResponse(
              statusCode: 422,
              errorCode: 'VALIDATION_ERROR',
              message: 'Validation error',
            );
          }
          final record = _consentData(
            id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb${postedTypes.length}',
            consentType: type,
          );
          serverConsents.insert(0, record);
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': record,
          }, statusCode: 201);
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final consentController = ConsentGateController(api);
      final controller = OnboardingController(
        api: api,
        consentController: consentController,
      );
      addTearDown(() {
        controller.dispose();
        consentController.dispose();
      });

      await consentController.refresh();

      final first = await controller.submitProfileAndConsent(
        displayName: 'Dira',
        educationLevel: 'SMA/SMK',
        ageGroup: '17-18',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: true,
      );
      expect(first, isFalse);
      expect(controller.hasAmbiguousConsentWrite, isFalse);
      expect(postedTypes, <String>[
        'privacy_notice',
        'guardian_acknowledgement',
      ]);

      final retry = await controller.submitProfileAndConsent(
        displayName: 'Dira',
        educationLevel: 'SMA/SMK',
        ageGroup: '17-18',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: true,
      );
      expect(retry, isTrue);
      expect(controller.profileAndConsentSaved, isTrue);
      // privacy_notice must never be posted a second time.
      expect(postedTypes.where((t) => t == 'privacy_notice').length, 1);
      expect(
        postedTypes.where((t) => t == 'guardian_acknowledgement').length,
        2,
      );
    });

    test('ambiguous consent POST (network failure) resolves cleanly with 0 duplicate POSTs when authoritative refresh confirms server persistence', () async {
      var postConsentCalls = 0;
      final serverConsents = <Map<String, dynamic>>[];

      final api = _buildApi((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v1/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _profileData(),
          });
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/consents') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': serverConsents,
          });
        }
        if (request.method == 'PUT' && request.url.path == '/api/v1/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Saved',
            'data': _profileData(),
          });
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/consents') {
          postConsentCalls += 1;
          // Simulate backend committing the row before the HTTP connection drops.
          serverConsents.insert(
            0,
            _consentData(
              id: 'cccccccc-cccc-4ccc-8ccc-ccccccccccc1',
              consentType: 'privacy_notice',
            ),
          );
          throw Exception('Connection reset after commit');
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final consentController = ConsentGateController(api);
      final controller = OnboardingController(
        api: api,
        consentController: consentController,
      );
      addTearDown(() {
        controller.dispose();
        consentController.dispose();
      });

      await consentController.refresh();
      final ok = await controller.submitProfileAndConsent(
        displayName: 'Alya',
        educationLevel: 'Mahasiswa',
        ageGroup: '19-20',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: false,
      );

      expect(ok, isTrue);
      expect(controller.profileAndConsentSaved, isTrue);
      expect(controller.hasAmbiguousConsentWrite, isFalse);
      expect(postConsentCalls, 1);
    });

    test('ambiguous consent POST remains fail-closed on unconfirmed consentMissing, apiError, or truncatedHistory and blocks further POSTs until refresh confirms', () async {
      var postConsentCalls = 0;
      var mode = 'empty'; // 'empty' | 'apiError' | 'truncated' | 'confirmed'

      final api = _buildApi((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v1/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _profileData(),
          });
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/consents') {
          if (mode == 'apiError') {
            return _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_ERROR',
              message: 'Database unavailable',
            );
          }
          if (mode == 'truncated') {
            final page = int.parse(request.url.queryParameters['page'] ?? '1');
            final batch = List<Map<String, dynamic>>.generate(
              kConsentPageSize,
              (index) => _consentData(
                id: 'dddddddd-dddd-4ddd-8ddd-${(page * 1000 + index).toString().padLeft(12, '0')}',
                consentType: 'marketing_opt_in',
              ),
            );
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': batch,
            });
          }
          if (mode == 'confirmed') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _consentData(
                  id: 'eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1',
                  consentType: 'privacy_notice',
                ),
              ],
            });
          }
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': const <Object>[],
          });
        }
        if (request.method == 'PUT' && request.url.path == '/api/v1/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Saved',
            'data': _profileData(),
          });
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/consents') {
          postConsentCalls += 1;
          return _errorResponse(
            statusCode: 503,
            errorCode: 'UPSTREAM_UNAVAILABLE',
            message: 'Data service temporarily unavailable',
          );
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final consentController = ConsentGateController(api);
      final controller = OnboardingController(
        api: api,
        consentController: consentController,
      );
      addTearDown(() {
        controller.dispose();
        consentController.dispose();
      });

      await consentController.refresh();

      // Ambiguous 503 POST + refresh returns empty (consentMissing) -> fail closed.
      final first = await controller.submitProfileAndConsent(
        displayName: 'Alya',
        educationLevel: 'Mahasiswa',
        ageGroup: '19-20',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: false,
      );
      expect(first, isFalse);
      expect(controller.hasAmbiguousConsentWrite, isTrue);
      expect(controller.hasPreflightFailure, isFalse);
      expect(postConsentCalls, 1);

      // Retry under apiError -> stays ambiguousWrite with 0 extra POSTs.
      mode = 'apiError';
      final retryOnApiError = await controller.submitProfileAndConsent(
        displayName: 'Alya',
        educationLevel: 'Mahasiswa',
        ageGroup: '19-20',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: false,
      );
      expect(retryOnApiError, isFalse);
      expect(controller.hasAmbiguousConsentWrite, isTrue);
      expect(postConsentCalls, 1);

      // Refresh-only check under 5-page truncatedHistory -> stays ambiguousWrite, 0 extra POSTs.
      mode = 'truncated';
      final refreshOnTruncated = await controller.refreshConsentStatus(
        selectedAgeGroup: '19-20',
      );
      expect(refreshOnTruncated, isFalse);
      expect(controller.hasAmbiguousConsentWrite, isTrue);
      expect(
        consentController.gate.failureReason,
        ConsentGateFailureReason.truncatedHistory,
      );
      expect(postConsentCalls, 1);

      // Refresh-only check when server finally confirms -> unlocks with 0 extra POSTs.
      mode = 'confirmed';
      final refreshConfirmed = await controller.refreshConsentStatus(
        selectedAgeGroup: '19-20',
      );
      expect(refreshConfirmed, isTrue);
      expect(controller.hasAmbiguousConsentWrite, isFalse);
      expect(controller.profileAndConsentSaved, isTrue);
      expect(postConsentCalls, 1);
    });

    test('disposal during preflight refresh, ambiguous-write recovery refresh, and in-flight submit is safe, and single-flight blocks duplicate submits', () async {
      // Case 1: Disposal during preflight refresh.
      final preflightCompleter = Completer<http.Response>();
      final preflightApi = _buildApi((request) {
        return preflightCompleter.future;
      });
      final preflightConsent = ConsentGateController(preflightApi);
      final preflightController = OnboardingController(
        api: preflightApi,
        consentController: preflightConsent,
      );
      var preflightNotificationsAfterDispose = 0;
      var preflightDisposed = false;
      preflightController.addListener(() {
        if (preflightDisposed) {
          preflightNotificationsAfterDispose += 1;
        }
      });

      final preflightFuture = preflightController.submitProfileAndConsent(
        displayName: 'Alya',
        educationLevel: 'Mahasiswa',
        ageGroup: '19-20',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: false,
      );
      preflightDisposed = true;
      preflightController.dispose();
      preflightCompleter.complete(
        _errorResponse(
          statusCode: 404,
          errorCode: 'PROFILE_NOT_FOUND',
          message: 'Profile not found',
        ),
      );
      expect(await preflightFuture, isFalse);
      expect(preflightNotificationsAfterDispose, 0);
      preflightConsent.dispose();

      // Case 2: Disposal during ambiguous-write recovery refresh.
      final recoveryRefreshCompleter = Completer<http.Response>();
      var consentGetCount = 0;
      final recoveryApi = _buildApi((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v1/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _profileData(),
          });
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/consents') {
          consentGetCount += 1;
          if (consentGetCount == 1) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': const <Object>[],
            });
          }
          return recoveryRefreshCompleter.future;
        }
        if (request.method == 'PUT' && request.url.path == '/api/v1/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Saved',
            'data': _profileData(),
          });
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/v1/consents') {
          throw Exception('Network drop');
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });
      final recoveryConsent = ConsentGateController(recoveryApi);
      await recoveryConsent.refresh();
      final recoveryController = OnboardingController(
        api: recoveryApi,
        consentController: recoveryConsent,
      );
      var recoveryNotificationsAfterDispose = 0;
      var recoveryDisposed = false;
      recoveryController.addListener(() {
        if (recoveryDisposed) {
          recoveryNotificationsAfterDispose += 1;
        }
      });

      final recoveryFuture = recoveryController.submitProfileAndConsent(
        displayName: 'Alya',
        educationLevel: 'Mahasiswa',
        ageGroup: '19-20',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: false,
      );
      await Future<void>.delayed(Duration.zero);
      recoveryDisposed = true;
      recoveryController.dispose();
      recoveryRefreshCompleter.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'OK',
          'data': const <Object>[],
        }),
      );
      expect(await recoveryFuture, isFalse);
      expect(recoveryNotificationsAfterDispose, 0);
      recoveryConsent.dispose();

      // Case 3: Single-flight blocks concurrent duplicate submitProfileAndConsent.
      final putCompleter = Completer<http.Response>();
      var putCalls = 0;
      final singleFlightApi = _buildApi((request) async {
        if (request.method == 'GET' && request.url.path == '/api/v1/profile') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _profileData(),
          });
        }
        if (request.method == 'GET' && request.url.path == '/api/v1/consents') {
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _consentData(
                id: 'ffffffff-ffff-4fff-8fff-fffffffffff1',
                consentType: 'privacy_notice',
              ),
            ],
          });
        }
        if (request.method == 'PUT' && request.url.path == '/api/v1/profile') {
          putCalls += 1;
          return putCompleter.future;
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });
      final sfConsent = ConsentGateController(singleFlightApi);
      await sfConsent.refresh();
      final sfController = OnboardingController(
        api: singleFlightApi,
        consentController: sfConsent,
      );
      addTearDown(() {
        sfController.dispose();
        sfConsent.dispose();
      });

      final firstCall = sfController.submitProfileAndConsent(
        displayName: 'Alya',
        educationLevel: 'Mahasiswa',
        ageGroup: '19-20',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: false,
      );
      final duplicateCall = await sfController.submitProfileAndConsent(
        displayName: 'Alya',
        educationLevel: 'Mahasiswa',
        ageGroup: '19-20',
        privacyNoticeAccepted: true,
        guardianAcknowledgementAccepted: false,
      );
      expect(duplicateCall, isFalse);
      putCompleter.complete(
        _jsonResponse(<String, dynamic>{
          'success': true,
          'message': 'Saved',
          'data': _profileData(),
        }),
      );
      expect(await firstCall, isTrue);
      expect(putCalls, 1);
    });

    test('optional initial period validates endDate >= startDate upfront, posts valid period, and handles 409 overlap', () async {
      var periodPostCalls = 0;
      var returnConflict = false;

      final api = _buildApi((request) async {
        if (request.method == 'POST' && request.url.path == '/api/v1/periods') {
          periodPostCalls += 1;
          if (returnConflict) {
            return _errorResponse(
              statusCode: 409,
              errorCode: 'CONFLICT',
              message: 'Financial period dates overlap an existing period',
            );
          }
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          return _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'Created',
            'data': <String, dynamic>{
              'id': '22222222-2222-4222-8222-222222222222',
              'name': payload['name'],
              'start_date': payload['start_date'],
              'end_date': payload['end_date'],
              'opening_balance': payload['opening_balance'],
              'status': 'ACTIVE',
            },
          }, statusCode: 201);
        }
        fail('Unexpected request: ${request.method} ${request.url}');
      });

      final consentController = ConsentGateController(api);
      final controller = OnboardingController(
        api: api,
        consentController: consentController,
      );
      addTearDown(() {
        controller.dispose();
        consentController.dispose();
      });

      final invalidRange = await controller.createInitialPeriod(
        name: 'November',
        startDate: '2026-11-30',
        endDate: '2026-11-01',
        openingBalanceInput: '500000',
      );
      expect(invalidRange, isFalse);
      expect(controller.validationErrors['period_end_date'], isNotNull);
      expect(periodPostCalls, 0);

      final created = await controller.createInitialPeriod(
        name: 'November 2026',
        startDate: '2026-11-01',
        endDate: '2026-11-30',
        openingBalanceInput: '500.000',
      );
      expect(created, isTrue);
      expect(controller.createdPeriod?.openingBalance, 500000);
      expect(periodPostCalls, 1);

      returnConflict = true;
      final conflict = await controller.createInitialPeriod(
        name: 'Overlap',
        startDate: '2026-11-15',
        endDate: '2026-12-15',
        openingBalanceInput: '0',
      );
      expect(conflict, isFalse);
      expect(controller.errorMessage, contains('konflik data'));
      expect(
        controller.errorMessage,
        contains('Financial period dates overlap an existing period'),
      );
    });
  });

  group(
    'SettingsController and SettingsPage security and consent invariants',
    () {
      Map<String, dynamic> periodJson({
        required String id,
        String name = 'November 2026',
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

      Map<String, dynamic> categoryJson({
        required String id,
        required String name,
        String transactionType = 'EXPENSE',
        bool isSystem = false,
        bool isActive = true,
      }) {
        return <String, dynamic>{
          'id': id,
          'name': name,
          'transaction_type': transactionType,
          'is_system': isSystem,
          'is_active': isActive,
        };
      }

      testWidgets(
        'changing age_group to 17-18 in Settings refreshes ConsentGateController and redirects to /app/onboarding via GoRouter',
        (tester) async {
          var currentAgeGroup = '19-20';
          var putCalls = 0;

          final api = _buildApi((request) async {
            if (request.url.path == '/api/v1/profile' &&
                request.method == 'GET') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _profileData(
                  displayName: 'Alya',
                  educationLevel: 'Mahasiswa',
                  ageGroup: currentAgeGroup,
                ),
              });
            }
            if (request.url.path == '/api/v1/profile' &&
                request.method == 'PUT') {
              putCalls += 1;
              final payload = jsonDecode(request.body) as Map<String, dynamic>;
              currentAgeGroup = payload['age_group'] as String;
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _profileData(
                  displayName: payload['display_name'] as String,
                  educationLevel: payload['education_level'] as String,
                  ageGroup: currentAgeGroup,
                ),
              });
            }
            if (request.url.path == '/api/v1/consents' &&
                request.method == 'GET') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': <Map<String, dynamic>>[
                  _consentData(id: 'c-priv', consentType: 'privacy_notice'),
                ],
              });
            }
            if (request.url.path == '/api/v1/periods' &&
                request.method == 'GET') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': const <Map<String, dynamic>>[],
              });
            }
            if (request.url.path == '/api/v1/categories' &&
                request.method == 'GET') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': const <Map<String, dynamic>>[],
              });
            }
            return _errorResponse(
              statusCode: 404,
              errorCode: 'NOT_FOUND',
              message: 'Unhandled ${request.method} ${request.url.path}',
            );
          });

          final consentController = ConsentGateController(api);
          addTearDown(consentController.dispose);
          await consentController.refresh();
          expect(consentController.isSatisfied, isTrue);

          final router = GoRouter(
            initialLocation: '/app/settings',
            refreshListenable: consentController,
            redirect: (context, state) => consentRedirect(
              phase: consentController.phase,
              gate: consentController.gate,
              location: state.uri.path,
            ),
            routes: <RouteBase>[
              GoRoute(
                path: '/app/settings',
                builder: (_, _) => Scaffold(
                  body: SettingsPage(
                    api: api,
                    consentController: consentController,
                  ),
                ),
              ),
              GoRoute(
                path: '/app/onboarding',
                builder: (_, _) => Scaffold(
                  body: OnboardingPage(
                    api: api,
                    consentController: consentController,
                  ),
                ),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            MaterialApp.router(
              theme: SakuvaTheme.light(),
              routerConfig: router,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SettingsPage), findsOneWidget);
          expect(find.byType(OnboardingPage), findsNothing);

          await tester.tap(
            find.byKey(const Key('settings_age_group_dropdown')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('17–18 tahun').last);
          await tester.pumpAndSettle();

          final saveProfileButton = find.byKey(
            const Key('settings_save_profile_button'),
          );
          await tester.ensureVisible(saveProfileButton);
          await tester.tap(saveProfileButton);
          await tester.pumpAndSettle();

          expect(putCalls, 1);
          expect(consentController.isSatisfied, isFalse);
          expect(
            consentController.gate.failureReason,
            ConsentGateFailureReason.consentMissing,
          );
          expect(find.byType(OnboardingPage), findsOneWidget);
          expect(find.byType(SettingsPage), findsNothing);
        },
      );

      test('updateProfile returns true and keeps consent fail-closed across apiError, invalidData, and truncatedHistory refresh failures', () async {
        final scenarios =
            <
              ({
                String name,
                ConsentGateFailureReason expectedReason,
                http.Response Function(http.Request request) consentsHandler,
              })
            >[
              (
                name: 'apiError',
                expectedReason: ConsentGateFailureReason.apiError,
                consentsHandler: (_) => _errorResponse(
                  statusCode: 500,
                  errorCode: 'INTERNAL_SERVER_ERROR',
                  message: 'Consent service unavailable',
                ),
              ),
              (
                name: 'invalidData',
                expectedReason: ConsentGateFailureReason.invalidData,
                consentsHandler: (_) => _jsonResponse(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    _consentData(
                      id: 'bad-ts',
                      consentType: 'privacy_notice',
                      recordedAt: 'not-a-timestamp',
                    ),
                  ],
                }),
              ),
              (
                name: 'truncatedHistory',
                expectedReason: ConsentGateFailureReason.truncatedHistory,
                consentsHandler: (request) {
                  final page = int.parse(
                    request.url.queryParameters['page'] ?? '1',
                  );
                  final pageItems = List<Map<String, dynamic>>.generate(
                    100,
                    (index) => _consentData(
                      id: 'other-$page-$index',
                      consentType: 'marketing_opt_in',
                      recordedAt: '2026-11-24T01:00:00Z',
                    ),
                  );
                  return _jsonResponse(<String, dynamic>{
                    'success': true,
                    'message': 'OK',
                    'data': pageItems,
                  });
                },
              ),
            ];

        for (final scenario in scenarios) {
          var failConsentRefresh = false;

          final api = _buildApi((request) async {
            if (request.url.path == '/api/v1/profile' &&
                request.method == 'GET') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _profileData(
                  displayName: 'Alya',
                  educationLevel: 'Mahasiswa',
                  ageGroup: '19-20',
                ),
              });
            }
            if (request.url.path == '/api/v1/profile' &&
                request.method == 'PUT') {
              failConsentRefresh = true;
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _profileData(
                  displayName: 'Alya Updated',
                  educationLevel: 'Mahasiswa',
                  ageGroup: '19-20',
                ),
              });
            }
            if (request.url.path == '/api/v1/consents' &&
                request.method == 'GET') {
              if (!failConsentRefresh) {
                return _jsonResponse(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    _consentData(id: 'c-priv', consentType: 'privacy_notice'),
                  ],
                });
              }
              return scenario.consentsHandler(request);
            }
            return _errorResponse(
              statusCode: 404,
              errorCode: 'NOT_FOUND',
              message: 'Unhandled',
            );
          });

          final consentController = ConsentGateController(api);
          final controller = SettingsController(
            api: api,
            consentController: consentController,
          );
          try {
            await consentController.refresh();
            expect(consentController.isSatisfied, isTrue);

            final saved = await controller.updateProfile(
              displayName: 'Alya Updated',
              educationLevel: 'Mahasiswa',
              ageGroup: '19-20',
            );

            expect(saved, isTrue, reason: scenario.name);
            expect(
              consentController.isSatisfied,
              isFalse,
              reason: scenario.name,
            );
            expect(
              consentController.gate.failureReason,
              scenario.expectedReason,
              reason: scenario.name,
            );
            expect(controller.mutationSuccessMessage, isNotNull);
            expect(
              controller.needsConsentRefresh,
              isTrue,
              reason: scenario.name,
            );
            expect(
              controller.refreshWarningMessage,
              isNotNull,
              reason: scenario.name,
            );
            expect(
              controller.refreshWarningMessage,
              isNot(equals('Muat Ulang')),
              reason: scenario.name,
            );
            expect(
              controller.refreshWarningMessage,
              contains('persetujuan'),
              reason: scenario.name,
            );
            expect(controller.mutationErrorMessage, isNull);
          } finally {
            controller.dispose();
            consentController.dispose();
          }
        }
      });

      testWidgets(
        'retryConsentRefresh distinguishes Outcome A (satisfied), Outcome B (consentMissing), Outcome C (refresh error), and disposal safety with zero PUT calls',
        (tester) async {
          var consentMode = 'initial_ok';
          var currentAgeGroup = '19-20';
          var putCalls = 0;
          var periodsCalls = 0;
          var categoriesCalls = 0;
          Completer<void>? retryGateReached;
          Completer<http.Response>? retryGateResponse;

          final api = _buildApi((request) async {
            if (request.url.path == '/api/v1/profile' &&
                request.method == 'GET') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _profileData(
                  displayName: 'Alya',
                  educationLevel: 'Mahasiswa',
                  ageGroup: currentAgeGroup,
                ),
              });
            }
            if (request.url.path == '/api/v1/profile' &&
                request.method == 'PUT') {
              putCalls += 1;
              final payload = jsonDecode(request.body) as Map<String, dynamic>;
              currentAgeGroup = payload['age_group'] as String;
              consentMode = 'error_500';
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _profileData(
                  displayName: payload['display_name'] as String,
                  educationLevel: payload['education_level'] as String,
                  ageGroup: currentAgeGroup,
                ),
              });
            }
            if (request.url.path == '/api/v1/consents' &&
                request.method == 'GET') {
              if (consentMode == 'pending_dispose') {
                retryGateReached?.complete();
                return retryGateResponse!.future;
              }
              if (consentMode == 'error_500') {
                return _errorResponse(
                  statusCode: 500,
                  errorCode: 'INTERNAL_SERVER_ERROR',
                  message: 'Temporary consent error',
                );
              }
              if (consentMode == 'missing_guardian') {
                return _jsonResponse(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    _consentData(id: 'c-priv', consentType: 'privacy_notice'),
                  ],
                });
              }
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': <Map<String, dynamic>>[
                  _consentData(id: 'c-priv', consentType: 'privacy_notice'),
                  _consentData(
                    id: 'c-guard',
                    consentType: 'guardian_acknowledgement',
                  ),
                ],
              });
            }
            if (request.url.path == '/api/v1/periods') {
              periodsCalls += 1;
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': const <Map<String, dynamic>>[],
              });
            }
            if (request.url.path == '/api/v1/categories') {
              categoriesCalls += 1;
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': const <Map<String, dynamic>>[],
              });
            }
            return _errorResponse(
              statusCode: 404,
              errorCode: 'NOT_FOUND',
              message: 'Unhandled',
            );
          });

          final consentController = ConsentGateController(api);
          final controller = SettingsController(
            api: api,
            consentController: consentController,
          );
          addTearDown(consentController.dispose);

          await consentController.refresh();
          await controller.loadInitial();
          final periodsBeforeRetry = periodsCalls;
          final categoriesBeforeRetry = categoriesCalls;

          // Initial confirmed PUT followed by failing consent refresh.
          final saved = await controller.updateProfile(
            displayName: 'Alya',
            educationLevel: 'SMA/SMK',
            ageGroup: '17-18',
          );
          expect(saved, isTrue);
          expect(putCalls, 1);
          expect(controller.needsConsentRefresh, isTrue);

          // Outcome C: retry still fails with apiError.
          final outcomeC = await controller.retryConsentRefresh();
          expect(outcomeC, isFalse);
          expect(putCalls, 1);
          expect(periodsCalls, periodsBeforeRetry);
          expect(categoriesCalls, categoriesBeforeRetry);
          expect(consentController.isSatisfied, isFalse);
          expect(controller.needsConsentRefresh, isTrue);
          expect(controller.refreshWarningMessage, isNotNull);

          // Outcome B: retry succeeds at HTTP level, but guardian consent is missing.
          consentMode = 'missing_guardian';
          final outcomeB = await controller.retryConsentRefresh();
          expect(outcomeB, isFalse);
          expect(putCalls, 1);
          expect(periodsCalls, periodsBeforeRetry);
          expect(categoriesCalls, categoriesBeforeRetry);
          expect(consentController.isSatisfied, isFalse);
          expect(
            consentController.gate.failureReason,
            ConsentGateFailureReason.consentMissing,
          );
          expect(controller.requiresGuardianOnboarding, isTrue);
          expect(controller.needsConsentRefresh, isFalse);
          expect(controller.mutationSuccessMessage, isNull);

          // Verify SettingsPage surfaces the onboarding notice + CTA and no misleading success banner.
          await tester.pumpWidget(
            MaterialApp(
              theme: SakuvaTheme.light(),
              home: Scaffold(
                body: SettingsPage(
                  api: api,
                  consentController: consentController,
                  controller: controller,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('settings_under18_notice')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('settings_go_onboarding_button')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('settings_mutation_success_banner')),
            findsNothing,
          );

          // Unmount SettingsPage before Outcome A and disposal test.
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();

          // Outcome A: guardian consent now present -> satisfied.
          consentMode = 'all_accepted';
          final outcomeA = await controller.retryConsentRefresh();
          expect(outcomeA, isTrue);
          expect(putCalls, 1);
          expect(consentController.isSatisfied, isTrue);
          expect(controller.needsConsentRefresh, isFalse);
          expect(controller.requiresGuardianOnboarding, isFalse);
          expect(controller.refreshWarningMessage, isNull);

          // Disposal while retryConsentRefresh is in flight: zero post-disposal notifications, zero PUTs.
          consentMode = 'pending_dispose';
          retryGateReached = Completer<void>();
          retryGateResponse = Completer<http.Response>();

          final pendingRetry = controller.retryConsentRefresh();
          await retryGateReached.future;

          var postDisposalNotifications = 0;
          controller.addListener(() {
            postDisposalNotifications += 1;
          });
          controller.dispose();

          retryGateResponse.complete(
            _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _consentData(id: 'c-priv', consentType: 'privacy_notice'),
                _consentData(
                  id: 'c-guard',
                  consentType: 'guardian_acknowledgement',
                ),
              ],
            }),
          );
          await pendingRetry;

          expect(postDisposalNotifications, 0);
          expect(putCalls, 1);
        },
      );

      test('Revision 4 Case A: disposing SettingsController during pending 200 PUT still executes ConsentGateController.refresh into fail-closed consentMissing with zero post-disposal mutations', () async {
        final putReached = Completer<void>();
        final putGate = Completer<http.Response>();
        var currentAgeGroup = '19-20';
        var refreshProfileCalls = 0;
        var refreshConsentCalls = 0;
        var initialRefreshDone = false;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/profile' &&
              request.method == 'GET') {
            if (initialRefreshDone) {
              refreshProfileCalls += 1;
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _profileData(
                displayName: 'Alya',
                educationLevel: 'Mahasiswa',
                ageGroup: currentAgeGroup,
              ),
            });
          }
          if (request.url.path == '/api/v1/profile' &&
              request.method == 'PUT') {
            putReached.complete();
            return putGate.future;
          }
          if (request.url.path == '/api/v1/consents' &&
              request.method == 'GET') {
            if (initialRefreshDone) {
              refreshConsentCalls += 1;
            }
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                _consentData(id: 'c-priv', consentType: 'privacy_notice'),
              ],
            });
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unhandled',
          );
        });

        final consentController = ConsentGateController(api);
        final controller = SettingsController(
          api: api,
          consentController: consentController,
        );
        addTearDown(consentController.dispose);

        await consentController.refresh();
        expect(consentController.isSatisfied, isTrue);
        initialRefreshDone = true;

        final updateFuture = controller.updateProfile(
          displayName: 'Alya Remaja',
          educationLevel: 'SMA/SMK',
          ageGroup: '17-18',
        );
        await putReached.future;

        var postDisposalNotifications = 0;
        controller.addListener(() {
          postDisposalNotifications += 1;
        });
        controller.dispose();

        currentAgeGroup = '17-18';
        putGate.complete(
          _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': _profileData(
              displayName: 'Alya Remaja',
              educationLevel: 'SMA/SMK',
              ageGroup: '17-18',
            ),
          }),
        );

        final saved = await updateFuture;
        expect(saved, isTrue);
        expect(refreshProfileCalls, 1);
        expect(refreshConsentCalls, 1);
        expect(consentController.isSatisfied, isFalse);
        expect(
          consentController.gate.failureReason,
          ConsentGateFailureReason.consentMissing,
        );
        expect(postDisposalNotifications, 0);
        expect(controller.profile, isNull);
      });

      test('Revision 4 Case B: disposing SettingsController before failing ConsentGateController.refresh (HTTP 500 and network error) keeps app-scoped consent fail-closed with zero post-disposal mutations', () async {
        for (final throwNetworkError in <bool>[false, true]) {
          final consentReached = Completer<void>();
          final consentGate = Completer<http.Response>();
          var initialRefreshDone = false;

          final api = _buildApi((request) async {
            if (request.url.path == '/api/v1/profile' &&
                request.method == 'GET') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _profileData(
                  displayName: 'Alya',
                  educationLevel: 'Mahasiswa',
                  ageGroup: '19-20',
                ),
              });
            }
            if (request.url.path == '/api/v1/profile' &&
                request.method == 'PUT') {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': _profileData(
                  displayName: 'Alya Edited',
                  educationLevel: 'Mahasiswa',
                  ageGroup: '19-20',
                ),
              });
            }
            if (request.url.path == '/api/v1/consents' &&
                request.method == 'GET') {
              if (!initialRefreshDone) {
                return _jsonResponse(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    _consentData(id: 'c-priv', consentType: 'privacy_notice'),
                  ],
                });
              }
              consentReached.complete();
              return consentGate.future;
            }
            return _errorResponse(
              statusCode: 404,
              errorCode: 'NOT_FOUND',
              message: 'Unhandled',
            );
          });

          final consentController = ConsentGateController(api);
          final controller = SettingsController(
            api: api,
            consentController: consentController,
          );
          try {
            await consentController.refresh();
            expect(consentController.isSatisfied, isTrue);
            initialRefreshDone = true;

            final updateFuture = controller.updateProfile(
              displayName: 'Alya Edited',
              educationLevel: 'Mahasiswa',
              ageGroup: '19-20',
            );
            await consentReached.future;

            var postDisposalNotifications = 0;
            controller.addListener(() {
              postDisposalNotifications += 1;
            });
            controller.dispose();

            if (throwNetworkError) {
              consentGate.completeError(http.ClientException('offline'));
            } else {
              consentGate.complete(
                _errorResponse(
                  statusCode: 500,
                  errorCode: 'INTERNAL_SERVER_ERROR',
                  message: 'Consent refresh failed',
                ),
              );
            }

            final saved = await updateFuture;
            expect(saved, isTrue);
            expect(consentController.isSatisfied, isFalse);
            expect(
              consentController.gate.failureReason,
              ConsentGateFailureReason.apiError,
            );
            expect(postDisposalNotifications, 0);
          } finally {
            consentController.dispose();
          }
        }
      });

      test('Revision 4 Case C: disposing SettingsController before satisfied ConsentGateController.refresh completes updates app-scoped consent without mutating SettingsController', () async {
        final consentReached = Completer<void>();
        final consentGate = Completer<http.Response>();
        var initialRefreshDone = false;

        final api = _buildApi((request) async {
          if (request.url.path == '/api/v1/profile' &&
              request.method == 'GET') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _profileData(
                displayName: 'Alya',
                educationLevel: 'Mahasiswa',
                ageGroup: '19-20',
              ),
            });
          }
          if (request.url.path == '/api/v1/profile' &&
              request.method == 'PUT') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': _profileData(
                displayName: 'Alya Baru',
                educationLevel: 'Mahasiswa',
                ageGroup: '19-20',
              ),
            });
          }
          if (request.url.path == '/api/v1/consents' &&
              request.method == 'GET') {
            if (!initialRefreshDone) {
              return _jsonResponse(<String, dynamic>{
                'success': true,
                'message': 'OK',
                'data': <Map<String, dynamic>>[
                  _consentData(id: 'c-priv', consentType: 'privacy_notice'),
                ],
              });
            }
            consentReached.complete();
            return consentGate.future;
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unhandled',
          );
        });

        final consentController = ConsentGateController(api);
        final controller = SettingsController(
          api: api,
          consentController: consentController,
        );
        addTearDown(consentController.dispose);

        await consentController.refresh();
        expect(consentController.isSatisfied, isTrue);
        initialRefreshDone = true;

        final updateFuture = controller.updateProfile(
          displayName: 'Alya Baru',
          educationLevel: 'Mahasiswa',
          ageGroup: '19-20',
        );
        await consentReached.future;

        var postDisposalNotifications = 0;
        controller.addListener(() {
          postDisposalNotifications += 1;
        });
        controller.dispose();

        consentGate.complete(
          _jsonResponse(<String, dynamic>{
            'success': true,
            'message': 'OK',
            'data': <Map<String, dynamic>>[
              _consentData(id: 'c-priv', consentType: 'privacy_notice'),
            ],
          }),
        );

        final saved = await updateFuture;
        expect(saved, isTrue);
        expect(consentController.isSatisfied, isTrue);
        expect(postDisposalNotifications, 0);
        expect(controller.profile, isNull);
      });

      test('Revision 4 Case D: failed PUT (500, 422, network error) never invokes ConsentGateController.refresh whether alive or disposed', () async {
        final failures = <({String label, Object failure})>[
          (
            label: 'http_500',
            failure: _errorResponse(
              statusCode: 500,
              errorCode: 'INTERNAL_SERVER_ERROR',
              message: 'Server failed',
            ),
          ),
          (
            label: 'http_422',
            failure: _errorResponse(
              statusCode: 422,
              errorCode: 'VALIDATION_ERROR',
              message: 'Invalid age_group',
            ),
          ),
          (
            label: 'network_error',
            failure: http.ClientException('connection reset'),
          ),
        ];

        for (final disposeWhilePending in <bool>[false, true]) {
          for (final item in failures) {
            final putReached = Completer<void>();
            final putGate = Completer<http.Response>();
            var postInitRefreshCalls = 0;
            var initialRefreshDone = false;

            final api = _buildApi((request) async {
              if (request.url.path == '/api/v1/profile' &&
                  request.method == 'GET') {
                if (initialRefreshDone) {
                  postInitRefreshCalls += 1;
                }
                return _jsonResponse(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': _profileData(),
                });
              }
              if (request.url.path == '/api/v1/consents' &&
                  request.method == 'GET') {
                if (initialRefreshDone) {
                  postInitRefreshCalls += 1;
                }
                return _jsonResponse(<String, dynamic>{
                  'success': true,
                  'message': 'OK',
                  'data': <Map<String, dynamic>>[
                    _consentData(id: 'c-priv', consentType: 'privacy_notice'),
                  ],
                });
              }
              if (request.url.path == '/api/v1/profile' &&
                  request.method == 'PUT') {
                putReached.complete();
                return putGate.future;
              }
              return _errorResponse(
                statusCode: 404,
                errorCode: 'NOT_FOUND',
                message: 'Unhandled',
              );
            });

            final consentController = ConsentGateController(api);
            final controller = SettingsController(
              api: api,
              consentController: consentController,
            );
            try {
              await consentController.refresh();
              expect(consentController.isSatisfied, isTrue);
              initialRefreshDone = true;

              final updateFuture = controller.updateProfile(
                displayName: 'Alya',
                educationLevel: 'Mahasiswa',
                ageGroup: '19-20',
              );
              await putReached.future;

              var postDisposalNotifications = 0;
              if (disposeWhilePending) {
                controller.addListener(() {
                  postDisposalNotifications += 1;
                });
                controller.dispose();
              }

              if (item.failure is http.Response) {
                putGate.complete(item.failure as http.Response);
              } else {
                putGate.completeError(item.failure);
              }

              final saved = await updateFuture;
              expect(
                saved,
                isFalse,
                reason: '${item.label} dispose=$disposeWhilePending',
              );
              expect(
                postInitRefreshCalls,
                0,
                reason: '${item.label} dispose=$disposeWhilePending',
              );
              if (disposeWhilePending) {
                expect(postDisposalNotifications, 0);
              } else {
                expect(controller.mutationErrorMessage, isNotNull);
              }
            } finally {
              if (!disposeWhilePending) {
                controller.dispose();
              }
              consentController.dispose();
            }
          }
        }
      });

      test('SettingsController rejects unsupported education_level upfront with zero HTTP calls and guards period 422 ON DELETE NO ACTION and category 403 system protection', () async {
        var totalHttpCalls = 0;
        var consentCalls = 0;

        final api = _buildApi((request) async {
          totalHttpCalls += 1;
          if (request.url.path == '/api/v1/consents') {
            consentCalls += 1;
          }
          if (request.url.path == '/api/v1/periods' &&
              request.method == 'GET') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[periodJson(id: 'per-1')],
            });
          }
          if (request.url.path == '/api/v1/categories' &&
              request.method == 'GET') {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'message': 'OK',
              'data': <Map<String, dynamic>>[
                categoryJson(id: 'cat-sys', name: 'Makan', isSystem: true),
              ],
            });
          }
          if (request.url.path == '/api/v1/periods/per-1' &&
              request.method == 'DELETE') {
            return _errorResponse(
              statusCode: 422,
              errorCode: 'PERIOD_DELETE_BLOCKED',
              message: 'Cannot delete period with linked records (ON DELETE NO ACTION)',
            );
          }
          if (request.url.path == '/api/v1/categories/cat-sys' &&
              (request.method == 'PUT' || request.method == 'DELETE')) {
            return _errorResponse(
              statusCode: 403,
              errorCode: 'FORBIDDEN',
              message: 'System categories are read-only',
            );
          }
          return _errorResponse(
            statusCode: 404,
            errorCode: 'NOT_FOUND',
            message: 'Unhandled',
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

        // Strict canonical education_level guard -> 0 HTTP calls, 0 consent refreshes.
        final badEdu = await controller.updateProfile(
          displayName: 'Alya',
          educationLevel: 'S2',
          ageGroup: '19-20',
        );
        expect(badEdu, isFalse);
        expect(totalHttpCalls, 0);
        expect(consentCalls, 0);
        expect(controller.mutationErrorMessage, isNotNull);

        await controller.loadPeriods();
        await controller.loadCategories();
        expect(controller.periods.length, 1);
        expect(controller.categories.length, 1);

        // Period 422 ON DELETE NO ACTION -> preserves periods list, recommends CLOSED/ARCHIVED.
        final deleted = await controller.deletePeriod('per-1');
        expect(deleted, isFalse);
        expect(controller.periods.length, 1);
        expect(controller.mutationErrorMessage, contains('CLOSED'));
        expect(controller.mutationErrorMessage, contains('ARCHIVED'));

        // Category 403 FORBIDDEN on PUT & DELETE -> preserves categories list, zero consent calls.
        final updatedSys = await controller.updateCategory(
          categoryId: 'cat-sys',
          name: 'Ubah Sistem',
          transactionType: CategoryTransactionType.expense,
          isActive: true,
        );
        expect(updatedSys, isFalse);
        expect(controller.categories.single.name, 'Makan');
        expect(
          controller.mutationErrorMessage,
          contains('Kategori bawaan sistem'),
        );

        final deactivatedSys = await controller.deactivateCategory('cat-sys');
        expect(deactivatedSys, isFalse);
        expect(controller.categories.single.isActive, isTrue);
        expect(
          controller.mutationErrorMessage,
          contains('Kategori bawaan sistem'),
        );
        expect(consentCalls, 0);
      });
    },
  );
}
