import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/features/auth/auth_service.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/session_controller.dart';
import 'package:sakuva/features/auth/supabase_auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthService implements AuthService, SessionRefreshCapability {
  FakeAuthService(this.events, {this.hasValidSession = false, this.onRefresh});

  @override
  final Stream<SdkAuthEvent> events;

  final Future<SessionRefreshResult> Function()? onRefresh;
  int refreshCalls = 0;
  final List<AuthSignOutScope> signOutScopes = <AuthSignOutScope>[];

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
  Future<void> signOut() => signOutWithScope(AuthSignOutScope.local);

  @override
  Future<void> signOutWithScope(AuthSignOutScope scope) async {
    signOutScopes.add(scope);
  }

  @override
  Future<SessionRefreshResult> refreshSession() {
    refreshCalls += 1;
    final callback = onRefresh;
    if (callback != null) {
      return callback();
    }
    return Future<SessionRefreshResult>.value(
      const SessionRefreshResult(
        outcome: SessionRefreshOutcome.refreshed,
        accessToken: 'refreshed-jwt',
      ),
    );
  }

  @override
  final bool hasValidSession;

  @override
  String? get validAccessToken => null;
}

String _syntheticJwt({required DateTime expiresAt}) {
  String encode(Map<String, Object?> payload) =>
      base64Url.encode(utf8.encode(jsonEncode(payload))).replaceAll('=', '');
  final header = encode(<String, Object?>{'alg': 'ES256', 'typ': 'JWT'});
  final body = encode(<String, Object?>{
    'sub': '11111111-1111-4111-8111-111111111111',
    'exp': expiresAt.millisecondsSinceEpoch ~/ 1000,
  });
  return '$header.$body.synthetic-sig';
}

Session _syntheticSession({
  required DateTime expiresAt,
  String? refreshToken = 'synthetic-refresh-token',
}) {
  return Session(
    accessToken: _syntheticJwt(expiresAt: expiresAt),
    tokenType: 'bearer',
    refreshToken: refreshToken,
    user: const User(
      id: '11111111-1111-4111-8111-111111111111',
      appMetadata: <String, dynamic>{},
      userMetadata: <String, dynamic>{},
      aud: 'authenticated',
      createdAt: '2026-11-01T00:00:00Z',
    ),
  );
}

void main() {
  test('initialSession establishes signed-out state', () async {
    final StreamController<SdkAuthEvent> stream =
        StreamController<SdkAuthEvent>.broadcast();
    final SessionController controller = SessionController(
      FakeAuthService(stream.stream),
    );

    expect(controller.state.status, AuthStatus.loading);

    stream.add(const SdkAuthEvent.initialSession(hasSession: false));
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.status, AuthStatus.signedOut);

    controller.dispose();
  });

  test('SupabaseAuthService.mapAuthChangeState distinguishes valid, recovering expired, and empty sessions', () {
    final validSession = _syntheticSession(
      expiresAt: DateTime.now().add(const Duration(minutes: 10)),
    );
    final expiredRecoverable = _syntheticSession(
      expiresAt: DateTime.now().subtract(const Duration(minutes: 5)),
      refreshToken: 'valid-refresh',
    );
    final expiredUnrecoverable = _syntheticSession(
      expiresAt: DateTime.now().subtract(const Duration(minutes: 5)),
      refreshToken: null,
    );

    final validEvent = SupabaseAuthService.mapAuthChangeState(
      AuthChangeEvent.initialSession,
      validSession,
    );
    expect(validEvent.hasSession, isTrue);
    expect(validEvent.isRecovering, isFalse);

    final recoveringEvent = SupabaseAuthService.mapAuthChangeState(
      AuthChangeEvent.initialSession,
      expiredRecoverable,
    );
    expect(recoveringEvent.hasSession, isFalse);
    expect(recoveringEvent.isRecovering, isTrue);

    final unrecoverableEvent = SupabaseAuthService.mapAuthChangeState(
      AuthChangeEvent.initialSession,
      expiredUnrecoverable,
    );
    expect(unrecoverableEvent.hasSession, isFalse);
    expect(unrecoverableEvent.isRecovering, isFalse);

    final emptyEvent = SupabaseAuthService.mapAuthChangeState(
      AuthChangeEvent.initialSession,
      null,
    );
    expect(emptyEvent.hasSession, isFalse);
    expect(emptyEvent.isRecovering, isFalse);
  });

  test('expired persisted access token with valid refresh token stays loading then recovers to signedIn', () async {
    final stream = StreamController<SdkAuthEvent>.broadcast();
    final controller = SessionController(FakeAuthService(stream.stream));
    addTearDown(() async {
      controller.dispose();
      await stream.close();
    });

    final observedStatuses = <AuthStatus>[];
    controller.addListener(() => observedStatuses.add(controller.state.status));

    stream.add(
      const SdkAuthEvent.initialSession(hasSession: false, isRecovering: true),
    );
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.status, AuthStatus.loading);
    expect(observedStatuses, isNot(contains(AuthStatus.signedOut)));

    stream.add(const SdkAuthEvent.tokenRefreshed());
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.status, AuthStatus.signedIn);
    expect(controller.tokenRefreshGeneration, 1);
    expect(observedStatuses, <AuthStatus>[AuthStatus.signedIn]);
  });

  test('expired persisted access token with revoked refresh token transitions cleanly to signedOut', () async {
    final stream = StreamController<SdkAuthEvent>.broadcast();
    final controller = SessionController(FakeAuthService(stream.stream));
    addTearDown(() async {
      controller.dispose();
      await stream.close();
    });

    stream.add(
      const SdkAuthEvent.initialSession(hasSession: false, isRecovering: true),
    );
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.status, AuthStatus.loading);

    stream.add(const SdkAuthEvent.signedOut());
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.status, AuthStatus.signedOut);
  });

  test('expired access token with temporary network failure during recovery does not force destructive logout', () async {
    final stream = StreamController<SdkAuthEvent>.broadcast();
    final controller = SessionController(FakeAuthService(stream.stream));
    addTearDown(() async {
      controller.dispose();
      await stream.close();
    });

    stream.add(
      const SdkAuthEvent.initialSession(hasSession: false, isRecovering: true),
    );
    await Future<void>.delayed(Duration.zero);

    stream.addError(AuthRetryableFetchException(message: 'offline'));
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.status, AuthStatus.loading);
    expect(controller.state.error?.code, AuthErrorCode.networkFailure);

    stream.add(const SdkAuthEvent.tokenRefreshed());
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.status, AuthStatus.signedIn);
    expect(controller.state.error, isNull);
  });

  test('duplicate initialSession events after resolution do not produce duplicate state transitions', () async {
    final stream = StreamController<SdkAuthEvent>.broadcast();
    final controller = SessionController(FakeAuthService(stream.stream));
    addTearDown(() async {
      controller.dispose();
      await stream.close();
    });

    var notifications = 0;
    controller.addListener(() => notifications += 1);

    stream.add(const SdkAuthEvent.initialSession(hasSession: true));
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.status, AuthStatus.signedIn);
    expect(notifications, 1);

    stream.add(const SdkAuthEvent.initialSession(hasSession: false));
    stream.add(const SdkAuthEvent.initialSession(hasSession: true));
    await Future<void>.delayed(Duration.zero);

    expect(controller.state.status, AuthStatus.signedIn);
    expect(notifications, 1);
  });

  test('concurrent refreshSession calls coalesce into a single coordinated SDK refresh', () async {
    final stream = StreamController<SdkAuthEvent>.broadcast();
    final refreshCompleter = Completer<SessionRefreshResult>();
    final fakeService = FakeAuthService(
      stream.stream,
      hasValidSession: true,
      onRefresh: () => refreshCompleter.future,
    );
    final controller = SessionController(fakeService);
    addTearDown(() async {
      controller.dispose();
      await stream.close();
    });

    final f1 = controller.refreshSession();
    final f2 = controller.refreshSession();
    final f3 = controller.refreshSession();
    expect(fakeService.refreshCalls, 1);

    refreshCompleter.complete(
      const SessionRefreshResult(
        outcome: SessionRefreshOutcome.refreshed,
        accessToken: 'new-token',
      ),
    );
    final results = await Future.wait<SessionRefreshResult>([f1, f2, f3]);
    expect(results.every((r) => r.accessToken == 'new-token'), isTrue);
    expect(fakeService.refreshCalls, 1);
  });

  test(
    'signOut defaults to local scope and supports explicit global scope',
    () async {
      final stream = StreamController<SdkAuthEvent>.broadcast();
      final fakeService = FakeAuthService(stream.stream);
      final controller = SessionController(fakeService);
      addTearDown(() async {
        controller.dispose();
        await stream.close();
      });

      await controller.signOut();
      await controller.clearLocalSession();
      await controller.signOut(scope: AuthSignOutScope.global);

      expect(fakeService.signOutScopes, <AuthSignOutScope>[
        AuthSignOutScope.local,
        AuthSignOutScope.local,
        AuthSignOutScope.global,
      ]);
    },
  );

  test(
    'stream error while session exists does not mark explicit logout',
    () async {
      final StreamController<SdkAuthEvent> stream =
          StreamController<SdkAuthEvent>.broadcast();
      final SessionController controller = SessionController(
        FakeAuthService(stream.stream, hasValidSession: true),
      );

      stream.add(const SdkAuthEvent.initialSession(hasSession: true));
      await Future<void>.delayed(Duration.zero);
      stream.addError(Exception('network refresh failure'));
      await Future<void>.delayed(Duration.zero);
      expect(controller.state.status, AuthStatus.signedIn);
      expect(controller.state.error, isNotNull);
      expect(controller.state.error!.code, AuthErrorCode.networkFailure);

      controller.dispose();
    },
  );

  test('stream error before initialSession keeps loading and hides protected content', () async {
    final StreamController<SdkAuthEvent> stream =
        StreamController<SdkAuthEvent>.broadcast();
    final SessionController controller = SessionController(
      FakeAuthService(stream.stream, hasValidSession: true),
    );

    stream.addError(Exception('network refresh failure'));
    await Future<void>.delayed(Duration.zero);

    expect(controller.state.status, AuthStatus.loading);
    expect(controller.state.error?.code, AuthErrorCode.networkFailure);

    controller.dispose();
  });

  test('unexpected stream completion fail closes protected state', () async {
    final StreamController<SdkAuthEvent> stream =
        StreamController<SdkAuthEvent>.broadcast();
    final SessionController controller = SessionController(
      FakeAuthService(stream.stream),
    );

    stream.add(const SdkAuthEvent.initialSession(hasSession: true));
    await stream.close();
    await Future<void>.delayed(Duration.zero);

    expect(controller.state.status, AuthStatus.failure);
    expect(controller.state.error!.code, AuthErrorCode.streamUnavailable);
  });

  test('disposal cancels subscription without auth failure', () async {
    final StreamController<SdkAuthEvent> stream =
        StreamController<SdkAuthEvent>.broadcast();
    final SessionController controller = SessionController(
      FakeAuthService(stream.stream),
    );

    stream.add(const SdkAuthEvent.initialSession(hasSession: false));
    await Future<void>.delayed(Duration.zero);
    controller.dispose();

    expect(controller.state.status, AuthStatus.signedOut);
  });

  test('token refreshed event preserves signed-in state', () async {
    final StreamController<SdkAuthEvent> stream =
        StreamController<SdkAuthEvent>.broadcast();
    final SessionController controller = SessionController(
      FakeAuthService(stream.stream),
    );

    stream.add(const SdkAuthEvent.initialSession(hasSession: true));
    await Future<void>.delayed(Duration.zero);
    stream.add(const SdkAuthEvent.tokenRefreshed());
    await Future<void>.delayed(Duration.zero);

    expect(controller.state.status, AuthStatus.signedIn);
    expect(controller.tokenRefreshGeneration, 1);

    controller.dispose();
  });
}
