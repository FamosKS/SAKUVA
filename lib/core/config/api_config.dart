class MissingApiConfiguration implements Exception {
  const MissingApiConfiguration();
}

/// Validates and holds the SAKUVA FastAPI base URL (`--dart-define=API_BASE_URL`).
///
/// Enforces HTTPS strictly per approved owner decision P11-D05.
class ApiConfig {
  const ApiConfig({required this.baseUrl});

  final String baseUrl;

  static ApiConfig validate({required String baseUrl}) {
    final normalized = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (normalized.isEmpty) {
      throw const MissingApiConfiguration();
    }

    final Uri? uri = Uri.tryParse(normalized);
    if (uri == null ||
        uri.scheme != 'https' ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const MissingApiConfiguration();
    }

    return ApiConfig(baseUrl: normalized);
  }

  factory ApiConfig.fromDartDefines() {
    return validate(baseUrl: const String.fromEnvironment('API_BASE_URL'));
  }
}
