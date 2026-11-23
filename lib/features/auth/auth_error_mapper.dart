import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_state.dart';

abstract final class AuthErrorMapper {
  static AuthError mapStreamError(Object error) {
    if (error is AuthRetryableFetchException) {
      return const AuthError(
        code: AuthErrorCode.networkFailure,
        message: 'Jaringan tidak tersedia. Silakan coba lagi.',
      );
    }

    final String detail = error.toString().toLowerCase();
    if (detail.contains('network') ||
        detail.contains('timeout') ||
        detail.contains('socket')) {
      return const AuthError(
        code: AuthErrorCode.networkFailure,
        message: 'Jaringan tidak tersedia. Silakan coba lagi.',
      );
    }

    return const AuthError(
      code: AuthErrorCode.unknownAuthFailure,
      message: 'Sesi autentikasi mengalami gangguan. Silakan coba lagi.',
    );
  }

  static AuthError map(Object error) {
    if (error is AuthRetryableFetchException) {
      return const AuthError(
        code: AuthErrorCode.networkFailure,
        message: 'Jaringan tidak tersedia. Silakan coba lagi.',
      );
    }

    if (error is AuthException) {
      switch (error.code) {
        case 'invalid_credentials':
        case 'invalid_grant':
          return const AuthError(
            code: AuthErrorCode.invalidCredentials,
            message: 'Email atau password tidak valid.',
          );
        case 'user_already_exists':
        case 'email_exists':
          return const AuthError(
            code: AuthErrorCode.emailAlreadyRegistered,
            message: 'Email sudah terdaftar. Silakan masuk.',
          );
        case 'email_not_confirmed':
          return const AuthError(
            code: AuthErrorCode.emailConfirmationRequired,
            message: 'Periksa email untuk mengonfirmasi akun.',
          );
        default:
          if (error.statusCode == '400' &&
              error.code == null &&
              error.message.toLowerCase().contains('password')) {
            return const AuthError(
              code: AuthErrorCode.invalidCredentials,
              message: 'Email atau password tidak valid.',
            );
          }
          return const AuthError(
            code: AuthErrorCode.unknownAuthFailure,
            message: 'Terjadi kesalahan autentikasi. Silakan coba lagi.',
          );
      }
    }

    return const AuthError(
      code: AuthErrorCode.unknownAuthFailure,
      message: 'Terjadi kesalahan autentikasi. Silakan coba lagi.',
    );
  }
}
