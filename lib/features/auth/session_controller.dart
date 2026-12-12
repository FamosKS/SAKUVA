import 'dart:async';

import 'package:flutter/foundation.dart';

import 'auth_error_mapper.dart';
import 'auth_service.dart';
import 'auth_state.dart';

class SessionController extends ChangeNotifier {
  SessionController(this._authService)
    : _state = const AuthState(status: AuthStatus.loading) {
    _subscription = _authService.events.listen(
      _handleEvent,
      onError: _handleStreamError,
      onDone: _handleStreamDone,
      cancelOnError: false,
    );
  }

  final AuthService _authService;
  AuthState _state;
  StreamSubscription<SdkAuthEvent>? _subscription;
  Future<SessionRefreshResult>? _inFlightRefresh;
  bool _disposed = false;
  bool _initialResolved = false;
  bool _awaitingInitialRecovery = false;
  int _tokenRefreshGeneration = 0;

  AuthState get state => _state;

  bool get isSignedIn => _state.status == AuthStatus.signedIn;

  bool get isLoading => _state.status == AuthStatus.loading;

  /// Monotonically incremented on every successful [SdkAuthEventType.tokenRefreshed]
  /// so downstream listeners (e.g., ConsentGate recovery) can react once per refresh.
  int get tokenRefreshGeneration => _tokenRefreshGeneration;

  String? get validAccessToken => _authService.validAccessToken;

  Future<void> signIn({required String email, required String password}) async {
    await _authService.signIn(email: email, password: password);
  }

  Future<void> signUp({required String email, required String password}) async {
    await _authService.signUp(email: email, password: password);
  }

  /// Signs out the current device by default ([AuthSignOutScope.local]) so
  /// unrelated active clients are not unexpectedly invalidated. Pass
  /// [AuthSignOutScope.global] only for an explicit global logout action.
  Future<void> signOut({
    AuthSignOutScope scope = AuthSignOutScope.local,
  }) async {
    final service = _authService;
    if (service is SessionRefreshCapability) {
      await service.signOutWithScope(scope);
      return;
    }
    await service.signOut();
  }

  /// Clears only the local device session after a terminal auth failure.
  Future<void> clearLocalSession() => signOut(scope: AuthSignOutScope.local);

  /// Performs a single-flight coordinated session refresh so concurrent 401
  /// responses share one refresh request instead of racing.
  Future<SessionRefreshResult> refreshSession() {
    if (_disposed) {
      return Future<SessionRefreshResult>.value(
        const SessionRefreshResult(outcome: SessionRefreshOutcome.unavailable),
      );
    }

    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing;
    }

    final service = _authService;
    if (service is! SessionRefreshCapability) {
      return Future<SessionRefreshResult>.value(
        const SessionRefreshResult(outcome: SessionRefreshOutcome.unavailable),
      );
    }

    final future = service.refreshSession();
    _inFlightRefresh = future;
    future.whenComplete(() {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
      }
    });
    return future;
  }

  void _handleEvent(SdkAuthEvent event) {
    if (_disposed) {
      return;
    }

    switch (event.type) {
      case SdkAuthEventType.initialSession:
        if (_initialResolved) {
          return;
        }
        if (event.isRecovering) {
          _awaitingInitialRecovery = true;
          _setState(const AuthState(status: AuthStatus.loading));
          return;
        }
        _initialResolved = true;
        _awaitingInitialRecovery = false;
        _setState(
          event.hasSession
              ? const AuthState(status: AuthStatus.signedIn)
              : const AuthState(status: AuthStatus.signedOut),
        );
      case SdkAuthEventType.signedIn:
        if (!_initialResolved && !_awaitingInitialRecovery) {
          return;
        }
        _initialResolved = true;
        _awaitingInitialRecovery = false;
        _setState(
          event.hasSession
              ? const AuthState(status: AuthStatus.signedIn)
              : const AuthState(status: AuthStatus.signedOut),
        );
      case SdkAuthEventType.tokenRefreshed:
        if (!_initialResolved && !_awaitingInitialRecovery) {
          return;
        }
        _initialResolved = true;
        _awaitingInitialRecovery = false;
        if (event.hasSession) {
          _tokenRefreshGeneration += 1;
          _state = const AuthState(status: AuthStatus.signedIn);
          notifyListeners();
        } else {
          _setState(const AuthState(status: AuthStatus.signedOut));
        }
      case SdkAuthEventType.signedOut:
        if (!_initialResolved && !_awaitingInitialRecovery) {
          return;
        }
        _initialResolved = true;
        _awaitingInitialRecovery = false;
        _setState(const AuthState(status: AuthStatus.signedOut));
    }
  }

  void _handleStreamError(Object error, [StackTrace? stackTrace]) {
    if (_disposed) {
      return;
    }

    final AuthError authError = AuthErrorMapper.mapStreamError(error);
    if (!_initialResolved) {
      _setState(AuthState(status: AuthStatus.loading, error: authError));
      return;
    }

    // Never destructively log out a signed-in user on a transient network error.
    if (authError.code == AuthErrorCode.networkFailure &&
        _state.status == AuthStatus.signedIn) {
      _setState(AuthState(status: AuthStatus.signedIn, error: authError));
      return;
    }

    final AuthStatus status = _authService.hasValidSession
        ? AuthStatus.signedIn
        : AuthStatus.signedOut;
    _setState(AuthState(status: status, error: authError));
  }

  void _handleStreamDone() {
    if (_disposed) {
      return;
    }

    _setState(
      const AuthState(
        status: AuthStatus.failure,
        error: AuthError(
          code: AuthErrorCode.streamUnavailable,
          message: 'Sesi autentikasi tidak tersedia. Masuk kembali.',
        ),
      ),
    );
  }

  void _setState(AuthState state) {
    if (_disposed ||
        _state.status == state.status && _state.error == state.error) {
      return;
    }
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
