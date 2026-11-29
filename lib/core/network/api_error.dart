class SakuvaApiException implements Exception {
  const SakuvaApiException({
    required this.statusCode,
    required this.errorCode,
    required this.message,
  });

  final int statusCode;
  final String errorCode;
  final String message;

  @override
  String toString() =>
      'SakuvaApiException(statusCode: $statusCode, errorCode: $errorCode, message: $message)';
}

class UnauthenticatedApiException extends SakuvaApiException {
  const UnauthenticatedApiException()
    : super(
        statusCode: 401,
        errorCode: 'UNAUTHORIZED',
        message: 'Sesi Anda tidak valid atau telah berakhir. Masuk kembali.',
      );
}

class ProfileNotFoundException extends SakuvaApiException {
  const ProfileNotFoundException()
    : super(
        statusCode: 404,
        errorCode: 'PROFILE_NOT_FOUND',
        message: 'Profil belum tersedia.',
      );
}

class NetworkApiException extends SakuvaApiException {
  const NetworkApiException([
    String message = 'Koneksi ke server gagal. Periksa jaringan Anda.',
  ]) : super(statusCode: 0, errorCode: 'NETWORK_ERROR', message: message);
}

class InvalidResponseApiException extends SakuvaApiException {
  const InvalidResponseApiException([
    String message = 'Format respons server tidak sesuai.',
  ]) : super(statusCode: 502, errorCode: 'INVALID_RESPONSE', message: message);
}

/// Maps API exceptions into supportive, non-judgmental Indonesian copy.
String formatApiErrorMessage(Object error) {
  if (error is UnauthenticatedApiException) {
    return error.message;
  }
  if (error is ProfileNotFoundException) {
    return 'Profil Anda belum tersedia. Lengkapi pengaturan awal di halaman Onboarding.';
  }
  if (error is NetworkApiException) {
    return error.message;
  }
  if (error is SakuvaApiException) {
    if (error.statusCode == 401) {
      return 'Sesi Anda telah berakhir. Silakan masuk kembali.';
    }
    if (error.statusCode == 403) {
      return 'Anda tidak memiliki izin untuk melakukan tindakan ini.';
    }
    if (error.statusCode == 404) {
      return 'Data yang diminta tidak ditemukan atau tanggal belum tercakup periode keuangan.';
    }
    if (error.statusCode == 409) {
      return 'Perubahan tidak dapat disimpan karena konflik data: ${error.message}';
    }
    if (error.statusCode == 400 || error.statusCode == 422) {
      return 'Periksa kembali data yang dimasukkan: ${error.message}';
    }
    return 'Permintaan belum dapat diproses saat ini. Silakan coba lagi nanti.';
  }
  return 'Terjadi kendala saat memproses permintaan. Silakan coba lagi.';
}
