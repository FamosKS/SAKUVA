import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/features/auth/auth_service.dart';
import 'package:sakuva/features/auth/auth_state.dart';
import 'package:sakuva/features/auth/session_controller.dart';

class FakeAuthService implements AuthService {
  FakeAuthService(this.events, {this.hasValidSession = false});

  @override
  final Stream<SdkAuthEvent> events;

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
  Future<void> signOut() async {}

  @override
  final bool hasValidSession;

  @override
  String? get validAccessToken => null;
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

    controller.dispose();
  });
}
