enum AuthStatus { loading, signedOut, signedIn, failure }

enum AuthSignOutScope { local, global }

enum SessionRefreshOutcome {
  refreshed,
  invalidSession,
  retryableNetworkError,
  unavailable,
}

class SessionRefreshResult {
  const SessionRefreshResult({required this.outcome, this.accessToken});

  final SessionRefreshOutcome outcome;
  final String? accessToken;

  bool get isRefreshed =>
      outcome == SessionRefreshOutcome.refreshed &&
      accessToken != null &&
      accessToken!.trim().isNotEmpty;
}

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
  const SdkAuthEvent.initialSession({
    required this.hasSession,
    this.isRecovering = false,
  }) : type = SdkAuthEventType.initialSession;

  const SdkAuthEvent.signedIn()
    : type = SdkAuthEventType.signedIn,
      hasSession = true,
      isRecovering = false;

  const SdkAuthEvent.signedOut()
    : type = SdkAuthEventType.signedOut,
      hasSession = false,
      isRecovering = false;

  const SdkAuthEvent.tokenRefreshed()
    : type = SdkAuthEventType.tokenRefreshed,
      hasSession = true,
      isRecovering = false;

  final SdkAuthEventType type;
  final bool hasSession;
  final bool isRecovering;
}

enum SdkAuthEventType { initialSession, signedIn, signedOut, tokenRefreshed }
