class MissingSupabaseConfiguration implements Exception {}

class SupabaseConfig {
  const SupabaseConfig({required this.url, required this.publishableKey});

  final String url;
  final String publishableKey;

  static SupabaseConfig validate({
    required String url,
    required String publishableKey,
  }) {
    final normalizedUrl = url.trim();
    final normalizedKey = publishableKey.trim();
    if (normalizedUrl.isEmpty || normalizedKey.isEmpty) {
      throw MissingSupabaseConfiguration();
    }

    final Uri? uri = Uri.tryParse(normalizedUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        !uri.hasScheme ||
        uri.host.isEmpty) {
      throw MissingSupabaseConfiguration();
    }

    return SupabaseConfig(url: normalizedUrl, publishableKey: normalizedKey);
  }

  factory SupabaseConfig.fromDartDefines() {
    return validate(
      url: const String.fromEnvironment('SUPABASE_URL'),
      publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
    );
  }
}
