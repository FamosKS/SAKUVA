import 'package:flutter/foundation.dart';

class MissingSupabaseConfiguration implements Exception {}

/// Validates and holds SAKUVA's Supabase client configuration (`D-03`).
///
/// Enforces HTTPS for all non-loopback endpoints and for every release/non-debug
/// build. A narrowly scoped local-loopback HTTP override is available strictly
/// in debug/test builds (`kDebugMode && !kReleaseMode`) when explicitly opted
/// in via `ALLOW_LOCAL_LOOPBACK_HTTP=true` and `SAKUVA_ENV=development|test`,
/// and only for approved loopback hosts (`127.0.0.1`, `localhost`, `::1`).
class SupabaseConfig {
  const SupabaseConfig({required this.url, required this.publishableKey});

  final String url;
  final String publishableKey;

  static const Set<String> approvedLocalLoopbackHosts = <String>{
    '127.0.0.1',
    'localhost',
    '::1',
  };

  static const Set<String> _overrideEnvironments = <String>{
    'development',
    'test',
  };

  static SupabaseConfig validate({
    required String url,
    required String publishableKey,
    String environment = 'production',
    bool allowLocalLoopbackHttp = false,
    @visibleForTesting bool? isReleaseBuildOverride,
  }) {
    final normalizedUrl = url.trim().replaceFirst(RegExp(r'/+$'), '');
    final normalizedKey = publishableKey.trim();
    if (normalizedUrl.isEmpty || normalizedKey.isEmpty) {
      throw MissingSupabaseConfiguration();
    }

    // Compile-time release/non-debug guard: in release/profile builds,
    // `kReleaseMode || !kDebugMode` is compile-time true and cannot be bypassed
    // by any runtime configuration, build flag, or caller parameter.
    final bool effectiveReleaseBuild =
        kReleaseMode || !kDebugMode || (isReleaseBuildOverride ?? false);
    final String normalizedEnv = environment.trim().toLowerCase();

    // Fail closed if the local-loopback override is requested in release or
    // outside explicit development/test environments.
    if (allowLocalLoopbackHttp &&
        (effectiveReleaseBuild ||
            !_overrideEnvironments.contains(normalizedEnv))) {
      throw MissingSupabaseConfiguration();
    }

    final Uri? uri = Uri.tryParse(normalizedUrl);
    if (uri == null ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw MissingSupabaseConfiguration();
    }

    final String scheme = uri.scheme.toLowerCase();
    if (scheme == 'https') {
      return SupabaseConfig(url: normalizedUrl, publishableKey: normalizedKey);
    }

    if (scheme == 'http') {
      final bool overrideActive =
          !effectiveReleaseBuild &&
          allowLocalLoopbackHttp &&
          _overrideEnvironments.contains(normalizedEnv);
      final String host = uri.host.toLowerCase();
      if (overrideActive && approvedLocalLoopbackHosts.contains(host)) {
        return SupabaseConfig(
          url: normalizedUrl,
          publishableKey: normalizedKey,
        );
      }
      throw MissingSupabaseConfiguration();
    }

    throw MissingSupabaseConfiguration();
  }

  factory SupabaseConfig.fromDartDefines() {
    const String env = String.fromEnvironment(
      'SAKUVA_ENV',
      defaultValue: 'production',
    );
    const bool allowOverride = bool.fromEnvironment(
      'ALLOW_LOCAL_LOOPBACK_HTTP',
      defaultValue: false,
    );
    return validate(
      url: const String.fromEnvironment('SUPABASE_URL'),
      publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
      environment: env,
      allowLocalLoopbackHttp: allowOverride,
      isReleaseBuildOverride: kReleaseMode || !kDebugMode,
    );
  }
}
