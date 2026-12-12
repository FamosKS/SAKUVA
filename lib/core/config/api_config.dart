import 'package:flutter/foundation.dart';

class MissingApiConfiguration implements Exception {
  const MissingApiConfiguration([this.code = 'API_CONFIG_INVALID']);

  final String code;

  @override
  String toString() => 'MissingApiConfiguration($code)';
}

/// Validates and holds the SAKUVA FastAPI base URL (`--dart-define=API_BASE_URL`).
///
/// Enforces HTTPS strictly per approved owner decision P11-D05 for every
/// non-loopback endpoint and for every release/profile build. A narrowly scoped
/// local-loopback HTTP override is available strictly in debug/test builds
/// (`kDebugMode && !kReleaseMode`) when explicitly opted in via
/// `ALLOW_LOCAL_LOOPBACK_HTTP=true` and `SAKUVA_ENV=development|test`, and only
/// for approved loopback hosts (`127.0.0.1`, `localhost`, `::1`).
class ApiConfig {
  const ApiConfig({required this.baseUrl});

  final String baseUrl;

  static const Set<String> approvedLocalLoopbackHosts = <String>{
    '127.0.0.1',
    'localhost',
    '::1',
  };

  static const Set<String> _overrideEnvironments = <String>{
    'development',
    'test',
  };

  static ApiConfig validate({
    required String baseUrl,
    String environment = 'production',
    bool allowLocalLoopbackHttp = false,
    @visibleForTesting bool? isReleaseBuildOverride,
  }) {
    final normalized = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (normalized.isEmpty) {
      throw const MissingApiConfiguration('API_DEFINE_MISSING');
    }

    // Compile-time release/profile guard: in release and profile builds,
    // `kReleaseMode || !kDebugMode` is compile-time true and cannot be bypassed
    // by any runtime configuration, build flag, or caller argument.
    final bool effectiveReleaseBuild =
        kReleaseMode || !kDebugMode || (isReleaseBuildOverride ?? false);
    final String normalizedEnv = environment.trim().toLowerCase();

    // Fail closed if the local-loopback override is requested in release/profile
    // or outside explicit development/test environments.
    if (allowLocalLoopbackHttp &&
        (effectiveReleaseBuild ||
            !_overrideEnvironments.contains(normalizedEnv))) {
      throw const MissingApiConfiguration('API_RELEASE_LOOPBACK_FORBIDDEN');
    }

    final Uri? uri = Uri.tryParse(normalized);
    if (uri == null ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const MissingApiConfiguration('API_URL_INVALID');
    }

    final String scheme = uri.scheme.toLowerCase();
    if (scheme == 'https') {
      return ApiConfig(baseUrl: normalized);
    }

    if (scheme == 'http') {
      final bool overrideActive =
          !effectiveReleaseBuild &&
          allowLocalLoopbackHttp &&
          _overrideEnvironments.contains(normalizedEnv);
      final String host = uri.host.toLowerCase();
      if (overrideActive && approvedLocalLoopbackHosts.contains(host)) {
        return ApiConfig(baseUrl: normalized);
      }
      throw const MissingApiConfiguration('API_HTTPS_REQUIRED');
    }

    throw const MissingApiConfiguration('API_HTTPS_REQUIRED');
  }

  factory ApiConfig.fromDartDefines() {
    const String env = String.fromEnvironment(
      'SAKUVA_ENV',
      defaultValue: 'production',
    );
    const bool allowOverride = bool.fromEnvironment(
      'ALLOW_LOCAL_LOOPBACK_HTTP',
      defaultValue: false,
    );
    return validate(
      baseUrl: const String.fromEnvironment('API_BASE_URL'),
      environment: env,
      allowLocalLoopbackHttp: allowOverride,
      isReleaseBuildOverride: kReleaseMode || !kDebugMode,
    );
  }
}
