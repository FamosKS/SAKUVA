import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sakuva/app/app.dart';
import 'package:sakuva/app/router.dart';
import 'package:sakuva/core/config/api_config.dart';
import 'package:sakuva/core/network/sakuva_api_client.dart';
import 'package:sakuva/features/auth/auth_service.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/login_page.dart';
import 'package:sakuva/features/auth/register_page.dart';
import 'package:sakuva/features/auth/session_controller.dart';
import 'package:sakuva/features/financial/data/sakuva_financial_api.dart';
import 'package:sakuva/features/profile/consent_gate.dart';

class _TestAuthService implements AuthService {
  _TestAuthService(this._controller, {this.token});

  final StreamController<SdkAuthEvent> _controller;
  final String? token;
  int signOutCalls = 0;

  @override
  Stream<SdkAuthEvent> get events => _controller.stream;

  @override
  bool get hasValidSession => token != null && token!.isNotEmpty;

  @override
  String? get validAccessToken => token;

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signUp({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
    _controller.add(const SdkAuthEvent.signedOut());
  }
}

void main() {
  test(
    'loading state redirects protected route to /auth/loading without loop',
    () {
      expect(authRedirect(AuthStatus.loading, '/app'), '/auth/loading');
      expect(authRedirect(AuthStatus.loading, '/auth/loading'), isNull);
    },
  );

  test(
    'signed-out users exit /auth/loading and cannot enter protected route',
    () {
      expect(authRedirect(AuthStatus.signedOut, '/auth/loading'), '/login');
      expect(authRedirect(AuthStatus.signedOut, '/'), '/login');
      expect(authRedirect(AuthStatus.signedOut, '/app'), '/login');
    },
  );

  test('signed-in users exit /auth/loading and can enter protected route', () {
    expect(authRedirect(AuthStatus.signedIn, '/auth/loading'), '/app');
    expect(authRedirect(AuthStatus.signedIn, '/'), '/app');
    expect(authRedirect(AuthStatus.signedIn, '/app'), isNull);
  });

  test('failure state exits /auth/loading and fails closed to /login', () {
    expect(authRedirect(AuthStatus.failure, '/auth/loading'), '/login');
    expect(authRedirect(AuthStatus.failure, '/app'), '/login');
    expect(authRedirect(AuthStatus.failure, '/'), '/login');
    expect(authRedirect(AuthStatus.failure, '/login'), isNull);
  });

  test('signed-out auth pages do not redirect in loops', () {
    expect(authRedirect(AuthStatus.signedOut, '/login'), isNull);
    expect(authRedirect(AuthStatus.signedOut, '/register'), isNull);
  });

  test('signed-in users leave authentication pages', () {
    expect(authRedirect(AuthStatus.signedIn, '/login'), '/app');
    expect(authRedirect(AuthStatus.signedIn, '/register'), '/app');
  });

  testWidgets(
    'GoRouter transitions from /auth/loading to /login when initialSession has no session',
    (tester) async {
      final stream = StreamController<SdkAuthEvent>.broadcast();
      final controller = SessionController(_TestAuthService(stream));
      addTearDown(() async {
        controller.dispose();
        await stream.close();
      });

      await tester.pumpWidget(SakuvaApp(sessionController: controller));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      stream.add(const SdkAuthEvent.initialSession(hasSession: false));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets(
    'GoRouter transitions from /auth/loading to /app and returns to /login on logout',
    (tester) async {
      final stream = StreamController<SdkAuthEvent>.broadcast();
      final service = _TestAuthService(stream);
      final controller = SessionController(service);
      addTearDown(() async {
        controller.dispose();
        await stream.close();
      });

      await tester.pumpWidget(SakuvaApp(sessionController: controller));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      stream.add(const SdkAuthEvent.initialSession(hasSession: true));
      await tester.pumpAndSettle();

      expect(find.text('Keluar'), findsOneWidget);

      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();

      // Confirmation dialog must appear and not sign out yet
      expect(find.text('Keluar dari akun?'), findsOneWidget);
      expect(service.signOutCalls, 0);

      await tester.tap(find.text('Ya, Keluar'));
      await tester.pumpAndSettle();

      expect(service.signOutCalls, 1);
      expect(find.byType(LoginPage), findsOneWidget);
    },
  );

  testWidgets(
    'GoRouter fails closed from /app to /login on unexpected stream completion',
    (tester) async {
      final stream = StreamController<SdkAuthEvent>.broadcast();
      final controller = SessionController(_TestAuthService(stream));
      addTearDown(controller.dispose);

      await tester.pumpWidget(SakuvaApp(sessionController: controller));
      stream.add(const SdkAuthEvent.initialSession(hasSession: true));
      await tester.pumpAndSettle();
      expect(find.text('Keluar'), findsOneWidget);

      await stream.close();
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Keluar'), findsNothing);
    },
  );

  testWidgets(
    'SakuvaApp preserves GoRouter state across parent rebuilds and does not dispose SessionController',
    (tester) async {
      final stream = StreamController<SdkAuthEvent>.broadcast();
      final controller = SessionController(_TestAuthService(stream));
      addTearDown(() async {
        controller.dispose();
        await stream.close();
      });

      final tick = ValueNotifier<int>(0);
      addTearDown(tick.dispose);

      await tester.pumpWidget(
        ValueListenableBuilder<int>(
          valueListenable: tick,
          builder: (_, _, _) => SakuvaApp(sessionController: controller),
        ),
      );
      stream.add(const SdkAuthEvent.initialSession(hasSession: false));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);

      await tester.tap(find.text('Belum punya akun? Daftar'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterPage), findsOneWidget);

      tick.value = 1;
      await tester.pumpAndSettle();
      expect(find.byType(RegisterPage), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      stream.add(const SdkAuthEvent.signedIn());
      await tester.pump();
      expect(controller.state.status, AuthStatus.signedIn);
    },
  );

  test('consentRedirect fails closed to /app/onboarding without loop', () {
    final missingGate = ConsentGateStatus.failClosed(
      ConsentGateFailureReason.profileMissing,
    );
    expect(
      consentRedirect(
        phase: ConsentLoadPhase.loaded,
        gate: missingGate,
        location: '/app',
      ),
      '/app/onboarding',
    );
    expect(
      consentRedirect(
        phase: ConsentLoadPhase.loaded,
        gate: missingGate,
        location: '/app/onboarding',
      ),
      isNull,
    );

    final apiErrorGate = ConsentGateStatus.failClosed(
      ConsentGateFailureReason.apiError,
    );
    expect(
      consentRedirect(
        phase: ConsentLoadPhase.loaded,
        gate: apiErrorGate,
        location: '/app',
      ),
      isNull,
    );
  });

  testWidgets(
    'ShellRoute redirects signed-in user with missing profile to /app/onboarding and resets consent on logout',
    (tester) async {
      final stream = StreamController<SdkAuthEvent>.broadcast();
      final authService = _TestAuthService(stream, token: 'valid-user-jwt');
      final session = SessionController(authService);
      final api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => session.validAccessToken,
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/v1/profile') {
              return http.Response(
                jsonEncode(<String, Object?>{
                  'success': false,
                  'message': 'Profile not found',
                  'error_code': 'PROFILE_NOT_FOUND',
                }),
                404,
                headers: const <String, String>{
                  'content-type': 'application/json',
                },
              );
            }
            return http.Response(
              jsonEncode(<String, Object?>{
                'success': true,
                'message': 'ok',
                'data': <Object?>[],
              }),
              200,
              headers: const <String, String>{
                'content-type': 'application/json',
              },
            );
          }),
        ),
      );
      final consent = ConsentGateController(api);
      addTearDown(() async {
        consent.dispose();
        session.dispose();
        await stream.close();
      });

      await tester.pumpWidget(
        SakuvaApp(
          sessionController: session,
          financialApi: api,
          consentController: consent,
        ),
      );
      stream.add(const SdkAuthEvent.initialSession(hasSession: true));
      await tester.pumpAndSettle();

      expect(find.text('Onboarding & Persetujuan'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      expect(find.text('Keluar dari akun?'), findsOneWidget);

      await tester.tap(find.text('Ya, Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(consent.phase, ConsentLoadPhase.idle);
    },
  );

  testWidgets(
    'ShellRoute rebuilds in place on /app from loading to satisfied',
    (tester) async {
      final stream = StreamController<SdkAuthEvent>.broadcast();
      final authService = _TestAuthService(stream, token: 'valid-user-jwt');
      final session = SessionController(authService);
      final profileCompleter = Completer<http.Response>();
      final api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => session.validAccessToken,
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/v1/profile') {
              return profileCompleter.future;
            }
            return http.Response(
              jsonEncode(<String, Object?>{
                'success': true,
                'message': 'ok',
                'data': <Object?>[
                  <String, Object?>{
                    'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                    'consent_type': 'privacy_notice',
                    'status': 'accepted',
                    'policy_version': '1.0',
                    'recorded_at': '2026-11-24T01:00:00Z',
                  },
                ],
              }),
              200,
              headers: const <String, String>{
                'content-type': 'application/json',
              },
            );
          }),
        ),
      );
      final consent = ConsentGateController(api);
      addTearDown(() async {
        consent.dispose();
        session.dispose();
        await stream.close();
      });

      await tester.pumpWidget(
        SakuvaApp(
          sessionController: session,
          financialApi: api,
          consentController: consent,
        ),
      );
      stream.add(const SdkAuthEvent.initialSession(hasSession: true));
      await tester.pump();
      await tester.pump();

      expect(
        find.text('Memverifikasi profil dan persetujuan...'),
        findsOneWidget,
      );
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Dashboard SAKUVA'), findsNothing);

      profileCompleter.complete(
        http.Response(
          jsonEncode(<String, Object?>{
            'success': true,
            'message': 'ok',
            'data': <String, Object?>{
              'id': '11111111-1111-4111-8111-111111111111',
              'display_name': 'Alya',
              'education_level': 'Mahasiswa',
              'age_group': '19-20',
              'created_at': '2026-11-01T00:00:00Z',
            },
          }),
          200,
          headers: const <String, String>{'content-type': 'application/json'},
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Memverifikasi profil dan persetujuan...'),
        findsNothing,
      );
      expect(find.text('Dashboard SAKUVA'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    },
  );

  testWidgets(
    'ShellRoute rebuilds in place on /app from loading to apiError and retries',
    (tester) async {
      final stream = StreamController<SdkAuthEvent>.broadcast();
      final authService = _TestAuthService(stream, token: 'valid-user-jwt');
      final session = SessionController(authService);
      final firstProfileCompleter = Completer<http.Response>();
      var profileCalls = 0;
      final api = SakuvaFinancialApi(
        SakuvaApiClient(
          config: const ApiConfig(baseUrl: 'https://api.sakuva.test'),
          tokenProvider: () => session.validAccessToken,
          httpClient: MockClient((request) async {
            if (request.url.path == '/api/v1/profile') {
              profileCalls += 1;
              if (profileCalls == 1) {
                return firstProfileCompleter.future;
              }
              return http.Response(
                jsonEncode(<String, Object?>{
                  'success': true,
                  'message': 'ok',
                  'data': <String, Object?>{
                    'id': '11111111-1111-4111-8111-111111111111',
                    'display_name': 'Alya',
                    'education_level': 'Mahasiswa',
                    'age_group': '19-20',
                    'created_at': '2026-11-01T00:00:00Z',
                  },
                }),
                200,
                headers: const <String, String>{
                  'content-type': 'application/json',
                },
              );
            }
            return http.Response(
              jsonEncode(<String, Object?>{
                'success': true,
                'message': 'ok',
                'data': <Object?>[
                  <String, Object?>{
                    'id': 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1',
                    'consent_type': 'privacy_notice',
                    'status': 'accepted',
                    'policy_version': '1.0',
                    'recorded_at': '2026-11-24T01:00:00Z',
                  },
                ],
              }),
              200,
              headers: const <String, String>{
                'content-type': 'application/json',
              },
            );
          }),
        ),
      );
      final consent = ConsentGateController(api);
      addTearDown(() async {
        consent.dispose();
        session.dispose();
        await stream.close();
      });

      await tester.pumpWidget(
        SakuvaApp(
          sessionController: session,
          financialApi: api,
          consentController: consent,
        ),
      );
      stream.add(const SdkAuthEvent.initialSession(hasSession: true));
      await tester.pump();
      await tester.pump();

      expect(
        find.text('Memverifikasi profil dan persetujuan...'),
        findsOneWidget,
      );
      expect(find.byType(NavigationBar), findsNothing);

      firstProfileCompleter.complete(
        http.Response(
          jsonEncode(<String, Object?>{
            'success': false,
            'message': 'Upstream down',
            'error_code': 'UPSTREAM_UNAVAILABLE',
          }),
          500,
          headers: const <String, String>{'content-type': 'application/json'},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.text('Onboarding & Persetujuan'), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(profileCalls, 2);
      expect(find.text('Dashboard SAKUVA'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    },
  );
}
