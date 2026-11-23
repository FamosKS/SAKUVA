import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_error_mapper.dart';
import 'auth_service.dart';
import 'auth_state.dart';

class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._client);

  final SupabaseClient _client;

  @override
  Stream<SdkAuthEvent> get events =>
      _client.auth.onAuthStateChange.map((state) {
        switch (state.event) {
          case AuthChangeEvent.initialSession:
            return SdkAuthEvent.initialSession(
              hasSession:
                  state.session != null &&
                  state.session!.accessToken.isNotEmpty &&
                  !state.session!.isExpired,
            );
          case AuthChangeEvent.signedIn:
            return const SdkAuthEvent.signedIn();
          case AuthChangeEvent.signedOut:
            return const SdkAuthEvent.signedOut();
          case AuthChangeEvent.tokenRefreshed:
            return const SdkAuthEvent.tokenRefreshed();
          default:
            return state.session != null &&
                    state.session!.accessToken.isNotEmpty &&
                    !state.session!.isExpired
                ? const SdkAuthEvent.signedIn()
                : const SdkAuthEvent.signedOut();
        }
      });

  @override
  bool get hasValidSession {
    final session = _client.auth.currentSession;
    return session != null &&
        session.accessToken.isNotEmpty &&
        !session.isExpired;
  }

  @override
  String? get validAccessToken {
    final session = _client.auth.currentSession;
    if (session == null || session.accessToken.isEmpty || session.isExpired) {
      return null;
    }
    return session.accessToken;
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
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }
}
