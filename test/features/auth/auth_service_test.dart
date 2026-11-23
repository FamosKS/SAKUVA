import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sakuva/features/auth/auth_error_mapper.dart';
import 'package:sakuva/features/auth/auth_state.dart';

void main() {
  test('invalid credentials maps to safe auth error', () {
    const exception = AuthException(
      'raw provider detail',
      statusCode: '400',
      code: 'invalid_credentials',
    );

    final error = AuthErrorMapper.map(exception);

    expect(error.code, AuthErrorCode.invalidCredentials);
    expect(error.message, isNot(contains('raw provider detail')));
  });

  test('email already registered maps to safe auth error', () {
    const exception = AuthException(
      'raw provider detail',
      statusCode: '422',
      code: 'user_already_exists',
    );

    final error = AuthErrorMapper.map(exception);

    expect(error.code, AuthErrorCode.emailAlreadyRegistered);
  });

  test('network failure maps to safe auth error', () {
    final error = AuthErrorMapper.map(
      AuthRetryableFetchException(message: 'raw network detail'),
    );

    expect(error.code, AuthErrorCode.networkFailure);
  });

  test('email confirmation is mapped without a session', () {
    final error = AuthErrorMapper.map(
      const AuthException(
        'Confirmation is required',
        statusCode: '200',
        code: 'email_not_confirmed',
      ),
    );

    expect(error.code, AuthErrorCode.emailConfirmationRequired);
  });

  test('unknown exception never exposes raw details', () {
    final error = AuthErrorMapper.map(Exception('raw secret detail'));

    expect(error.code, AuthErrorCode.unknownAuthFailure);
    expect(error.message, isNot(contains('raw secret detail')));
  });
}
