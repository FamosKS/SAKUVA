import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/core/config/supabase_config.dart';

void main() {
  test('missing configuration fails before initialization', () {
    expect(
      () => SupabaseConfig.validate(url: '', publishableKey: ''),
      throwsA(isA<MissingSupabaseConfiguration>()),
    );
  });

  test('publishable configuration is accepted', () {
    final config = SupabaseConfig.validate(
      url: 'https://example.supabase.co',
      publishableKey: 'synthetic-publishable-key',
    );

    expect(config.url, 'https://example.supabase.co');
    expect(config.publishableKey, 'synthetic-publishable-key');
  });

  test('insecure HTTP configuration is rejected', () {
    expect(
      () => SupabaseConfig.validate(
        url: 'http://example.supabase.co',
        publishableKey: 'synthetic-publishable-key',
      ),
      throwsA(isA<MissingSupabaseConfiguration>()),
    );
  });
}
