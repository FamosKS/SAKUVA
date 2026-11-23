import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/app/app.dart';
import 'package:sakuva/app/router.dart';
import 'package:sakuva/features/auth/auth_service.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/login_page.dart';
import 'package:sakuva/features/auth/register_page.dart';
import 'package:sakuva/features/auth/session_controller.dart';

class _TestAuthService implements AuthService {
  _TestAuthService(this._controller);

  final StreamController<SdkAuthEvent> _controller;
  int signOutCalls = 0;

  @override
  Stream<SdkAuthEvent> get events => _controller.stream;

  @override
  bool get hasValidSession => false;

  @override
  String? get validAccessToken => null;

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
}
