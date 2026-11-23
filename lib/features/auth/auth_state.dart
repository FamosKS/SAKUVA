enum AuthStatus { loading, signedOut, signedIn, failure }

enum AuthErrorCode {
  invalidCredentials,
  emailAlreadyRegistered,
  networkFailure,
  emailConfirmationRequired,
  sessionUnavailable,
  initializationFailure,
  unknownAuthFailure,
  streamUnavailable,
}

class AuthError implements Exception {
  const AuthError({required this.code, required this.message});

  final AuthErrorCode code;
  final String message;
}

class AuthState {
  const AuthState({required this.status, this.error});

  final AuthStatus status;
  final AuthError? error;

  AuthState copyWith({AuthStatus? status, AuthError? error}) {
    return AuthState(status: status ?? this.status, error: error);
  }
}

class SdkAuthEvent {
  const SdkAuthEvent.initialSession({required this.hasSession})
    : type = SdkAuthEventType.initialSession;

  const SdkAuthEvent.signedIn()
    : type = SdkAuthEventType.signedIn,
      hasSession = true;

  const SdkAuthEvent.signedOut()
    : type = SdkAuthEventType.signedOut,
      hasSession = false;

  const SdkAuthEvent.tokenRefreshed()
    : type = SdkAuthEventType.tokenRefreshed,
      hasSession = true;

  final SdkAuthEventType type;
  final bool hasSession;
}

enum SdkAuthEventType { initialSession, signedIn, signedOut, tokenRefreshed }
