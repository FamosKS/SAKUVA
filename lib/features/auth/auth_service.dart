import 'auth_state.dart';

abstract interface class AuthService {
  Stream<SdkAuthEvent> get events;

  bool get hasValidSession;

  String? get validAccessToken;

  Future<void> signIn({required String email, required String password});

  Future<void> signUp({required String email, required String password});

  Future<void> signOut();
}

/// Optional capability implemented by session-backed auth services (such as
/// Supabase) to support coordinated token refresh and explicit sign-out scope.
abstract interface class SessionRefreshCapability implements AuthService {
  Future<SessionRefreshResult> refreshSession();

  Future<void> signOutWithScope(AuthSignOutScope scope);
}
