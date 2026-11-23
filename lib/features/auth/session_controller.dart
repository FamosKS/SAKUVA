import 'dart:async';

import 'package:flutter/foundation.dart';

import 'auth_service.dart';
import 'auth_state.dart';
import 'auth_error_mapper.dart';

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
  bool _disposed = false;
  bool _initialResolved = false;

  AuthState get state => _state;

  bool get isSignedIn => _state.status == AuthStatus.signedIn;

  bool get isLoading => _state.status == AuthStatus.loading;

  String? get validAccessToken => _authService.validAccessToken;

  Future<void> signIn({required String email, required String password}) async {
    await _authService.signIn(email: email, password: password);
  }

  Future<void> signUp({required String email, required String password}) async {
    await _authService.signUp(email: email, password: password);
  }

  Future<void> signOut() async {
    await _authService.signOut();
  }

  void _handleEvent(SdkAuthEvent event) {
    if (_disposed) {
      return;
    }

    switch (event.type) {
      case SdkAuthEventType.initialSession:
        _initialResolved = true;
        _setState(
          event.hasSession
              ? const AuthState(status: AuthStatus.signedIn)
              : const AuthState(status: AuthStatus.signedOut),
        );
      case SdkAuthEventType.signedIn:
      case SdkAuthEventType.tokenRefreshed:
        if (!_initialResolved) {
          return;
        }
        _setState(
          event.hasSession
              ? const AuthState(status: AuthStatus.signedIn)
              : const AuthState(status: AuthStatus.signedOut),
        );
      case SdkAuthEventType.signedOut:
        if (!_initialResolved) {
          return;
        }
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
