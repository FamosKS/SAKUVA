import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_error_mapper.dart';
import 'auth_service.dart';
import 'auth_state.dart';

class SupabaseAuthService implements AuthService, SessionRefreshCapability {
  SupabaseAuthService(this._client);

  final SupabaseClient _client;

  static bool _hasUsableAccessToken(Session? session) {
    return session != null &&
        session.accessToken.isNotEmpty &&
        !session.isExpired;
  }

  static bool _hasRefreshToken(Session? session) {
    final token = session?.refreshToken?.trim();
    return token != null && token.isNotEmpty;
  }

  /// Maps a Supabase SDK auth event + session snapshot into SAKUVA's
  /// deterministic [SdkAuthEvent] without treating a recoverable expired access
  /// token as an immediate logout before SDK `recoverSession()` completes.
  static SdkAuthEvent mapAuthChangeState(
    AuthChangeEvent event,
    Session? session,
  ) {
    switch (event) {
      case AuthChangeEvent.initialSession:
        if (_hasUsableAccessToken(session)) {
          return const SdkAuthEvent.initialSession(hasSession: true);
        }
        if (_hasRefreshToken(session)) {
          return const SdkAuthEvent.initialSession(
            hasSession: false,
            isRecovering: true,
          );
        }
        return const SdkAuthEvent.initialSession(hasSession: false);
      case AuthChangeEvent.signedIn:
        return const SdkAuthEvent.signedIn();
      case AuthChangeEvent.signedOut:
        return const SdkAuthEvent.signedOut();
      case AuthChangeEvent.tokenRefreshed:
        return const SdkAuthEvent.tokenRefreshed();
      default:
        if (_hasUsableAccessToken(session)) {
          return const SdkAuthEvent.signedIn();
        }
        if (_hasRefreshToken(session)) {
          return const SdkAuthEvent.initialSession(
            hasSession: false,
            isRecovering: true,
          );
        }
        return const SdkAuthEvent.signedOut();
    }
  }

  @override
  Stream<SdkAuthEvent> get events => _client.auth.onAuthStateChange.map(
    (state) => mapAuthChangeState(state.event, state.session),
  );

  @override
  bool get hasValidSession =>
      _hasUsableAccessToken(_client.auth.currentSession);

  @override
  String? get validAccessToken {
    final session = _client.auth.currentSession;
    if (!_hasUsableAccessToken(session)) {
      return null;
    }
    return session!.accessToken;
  }

  @override
  Future<SessionRefreshResult> refreshSession() async {
    final current = _client.auth.currentSession;
    if (!_hasRefreshToken(current)) {
      return const SessionRefreshResult(
        outcome: SessionRefreshOutcome.invalidSession,
      );
    }

    try {
      final response = await _client.auth.refreshSession();
      final refreshed = response.session ?? _client.auth.currentSession;
      if (_hasUsableAccessToken(refreshed)) {
        return SessionRefreshResult(
          outcome: SessionRefreshOutcome.refreshed,
          accessToken: refreshed!.accessToken,
        );
      }
      return const SessionRefreshResult(
        outcome: SessionRefreshOutcome.invalidSession,
      );
    } on AuthRetryableFetchException {
      return const SessionRefreshResult(
        outcome: SessionRefreshOutcome.retryableNetworkError,
      );
    } on AuthApiException catch (error) {
      if (error.code == 'refresh_token_already_used') {
        final latest = _client.auth.currentSession;
        if (_hasUsableAccessToken(latest)) {
          return SessionRefreshResult(
            outcome: SessionRefreshOutcome.refreshed,
            accessToken: latest!.accessToken,
          );
        }
      }
      return const SessionRefreshResult(
        outcome: SessionRefreshOutcome.invalidSession,
      );
    } on AuthException {
      return const SessionRefreshResult(
        outcome: SessionRefreshOutcome.invalidSession,
      );
    } catch (error) {
      final mapped = AuthErrorMapper.mapStreamError(error);
      if (mapped.code == AuthErrorCode.networkFailure) {
        return const SessionRefreshResult(
          outcome: SessionRefreshOutcome.retryableNetworkError,
        );
      }
      return const SessionRefreshResult(
        outcome: SessionRefreshOutcome.unavailable,
      );
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
      );
      if (response.session == null) {
        throw const AuthError(
          code: AuthErrorCode.emailConfirmationRequired,
          message: 'Periksa email untuk mengonfirmasi akun.',
        );
      }
    } catch (error) {
      if (error is AuthError) {
        rethrow;
      }
      throw AuthErrorMapper.map(error);
    }
  }

  @override
  Future<void> signOut() => signOutWithScope(AuthSignOutScope.local);

  @override
  Future<void> signOutWithScope(AuthSignOutScope scope) async {
    final sdkScope = scope == AuthSignOutScope.global
        ? SignOutScope.global
        : SignOutScope.local;
    try {
      await _client.auth.signOut(scope: sdkScope);
    } catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }
}
