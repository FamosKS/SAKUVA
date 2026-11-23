import 'auth_state.dart';

abstract interface class AuthService {
  Stream<SdkAuthEvent> get events;

  bool get hasValidSession;

  String? get validAccessToken;

  Future<void> signIn({required String email, required String password});

  Future<void> signUp({required String email, required String password});

  Future<void> signOut();
}
