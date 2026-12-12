import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/core/config/supabase_config.dart';

void main() {
  group('SupabaseConfig D-03 baseline HTTPS validation', () {
    test('missing configuration fails before initialization', () {
      expect(
        () => SupabaseConfig.validate(url: '', publishableKey: ''),
        throwsA(isA<MissingSupabaseConfiguration>()),
      );
    });

    test('publishable HTTPS configuration is accepted', () {
      final config = SupabaseConfig.validate(
        url: 'https://example.supabase.co',
        publishableKey: 'synthetic-publishable-key',
      );

      expect(config.url, 'https://example.supabase.co');
      expect(config.publishableKey, 'synthetic-publishable-key');
    });

    test('insecure public HTTP configuration is rejected by default', () {
      expect(
        () => SupabaseConfig.validate(
          url: 'http://example.supabase.co',
          publishableKey: 'synthetic-publishable-key',
        ),
        throwsA(isA<MissingSupabaseConfiguration>()),
      );
    });

    test('loopback HTTP is rejected when override is disabled (default)', () {
      for (final url in <String>[
        'http://127.0.0.1:55421',
        'http://localhost:55421',
        'http://[::1]:55421',
      ]) {
        expect(
          () => SupabaseConfig.validate(
            url: url,
            publishableKey: 'synthetic-publishable-key',
            environment: 'development',
            allowLocalLoopbackHttp: false,
          ),
          throwsA(isA<MissingSupabaseConfiguration>()),
          reason: 'Override disabled must reject $url',
        );
      }
    });
  });

  group('SupabaseConfig D-03 local-loopback dev/test override — Positive', () {
    test(
      'accepts approved loopback HTTP endpoints in explicit development build',
      () {
        for (final entry in <String, String>{
          'http://127.0.0.1:55421': 'http://127.0.0.1:55421',
          'http://localhost:55421/': 'http://localhost:55421',
          'http://[::1]:55421': 'http://[::1]:55421',
        }.entries) {
          final config = SupabaseConfig.validate(
            url: entry.key,
            publishableKey: 'synthetic-local-anon-key',
            environment: 'development',
            allowLocalLoopbackHttp: true,
            isReleaseBuildOverride: false,
          );
          expect(config.url, entry.value);
          expect(config.publishableKey, 'synthetic-local-anon-key');
        }
      },
    );

    test('accepts approved loopback HTTP endpoints in explicit test build', () {
      final config = SupabaseConfig.validate(
        url: 'http://127.0.0.1:55421',
        publishableKey: 'synthetic-local-anon-key',
        environment: 'test',
        allowLocalLoopbackHttp: true,
        isReleaseBuildOverride: false,
      );

      expect(config.url, 'http://127.0.0.1:55421');
    });

    test('preserves HTTPS acceptance when dev/test override is enabled', () {
      final config = SupabaseConfig.validate(
        url: 'https://zustwhsvmpxkqkzwmhva.supabase.co',
        publishableKey: 'synthetic-publishable-key',
        environment: 'development',
        allowLocalLoopbackHttp: true,
        isReleaseBuildOverride: false,
      );

      expect(config.url, 'https://zustwhsvmpxkqkzwmhva.supabase.co');
    });
  });

  group(
    'SupabaseConfig D-03 local-loopback override — Negative & Security',
    () {
      test('rejects loopback HTTP and override activation in release builds even with development flag', () {
        expect(
          () => SupabaseConfig.validate(
            url: 'http://127.0.0.1:55421',
            publishableKey: 'synthetic-local-anon-key',
            environment: 'development',
            allowLocalLoopbackHttp: true,
            isReleaseBuildOverride: true,
          ),
          throwsA(isA<MissingSupabaseConfiguration>()),
        );

        // Even with an HTTPS URL, attempting to activate the override in release fails closed.
        expect(
          () => SupabaseConfig.validate(
            url: 'https://zustwhsvmpxkqkzwmhva.supabase.co',
            publishableKey: 'synthetic-publishable-key',
            environment: 'development',
            allowLocalLoopbackHttp: true,
            isReleaseBuildOverride: true,
          ),
          throwsA(isA<MissingSupabaseConfiguration>()),
        );
      });

      test('rejects loopback HTTP and override activation in production or unknown environments', () {
        for (final env in <String>['production', 'staging', 'prod', '']) {
          expect(
            () => SupabaseConfig.validate(
              url: 'http://127.0.0.1:55421',
              publishableKey: 'synthetic-local-anon-key',
              environment: env,
              allowLocalLoopbackHttp: true,
              isReleaseBuildOverride: false,
            ),
            throwsA(isA<MissingSupabaseConfiguration>()),
            reason: 'Environment "$env" must reject local-loopback override',
          );
        }
      });

      test('rejects arbitrary LAN IPs and non-loopback private/wildcard IPs over HTTP in development/test', () {
        for (final lanUrl in <String>[
          'http://192.168.1.10:55421',
          'http://10.0.2.2:55421',
          'http://10.0.0.5:55421',
          'http://172.16.0.12:55421',
          'http://0.0.0.0:55421',
          'http://127.0.0.2:55421',
        ]) {
          expect(
            () => SupabaseConfig.validate(
              url: lanUrl,
              publishableKey: 'synthetic-local-anon-key',
              environment: 'development',
              allowLocalLoopbackHttp: true,
              isReleaseBuildOverride: false,
            ),
            throwsA(isA<MissingSupabaseConfiguration>()),
            reason: 'LAN/non-approved HTTP host $lanUrl must be rejected',
          );
        }
      });

      test('rejects public hostnames over HTTP even when development/test override is enabled', () {
        for (final publicHttp in <String>[
          'http://zustwhsvmpxkqkzwmhva.supabase.co',
          'http://example.supabase.co',
          'http://localhost.evil.com:55421',
          'http://127.0.0.1.evil.com:55421',
        ]) {
          expect(
            () => SupabaseConfig.validate(
              url: publicHttp,
              publishableKey: 'synthetic-local-anon-key',
              environment: 'test',
              allowLocalLoopbackHttp: true,
              isReleaseBuildOverride: false,
            ),
            throwsA(isA<MissingSupabaseConfiguration>()),
            reason: 'Public HTTP host $publicHttp must be rejected',
          );
        }
      });

      test('rejects malformed URLs, unsupported schemes, embedded credentials, queries, and fragments', () {
        for (final invalid in <String>[
          'ftp://127.0.0.1:55421',
          'file:///127.0.0.1',
          'ws://127.0.0.1:55421',
          'http://',
          'https://',
          'not-a-url',
          'http://user:pass@127.0.0.1:55421',
          'http://127.0.0.1:55421?apikey=leak',
          'http://127.0.0.1:55421#frag',
        ]) {
          expect(
            () => SupabaseConfig.validate(
              url: invalid,
              publishableKey: 'synthetic-local-anon-key',
              environment: 'development',
              allowLocalLoopbackHttp: true,
              isReleaseBuildOverride: false,
            ),
            throwsA(isA<MissingSupabaseConfiguration>()),
            reason: 'Invalid URL $invalid must be rejected',
          );
        }
      });

      test(
        'emits non-secret diagnostic codes without exposing keys or URLs',
        () {
          expect(
            () => SupabaseConfig.validate(url: '', publishableKey: ''),
            throwsA(
              isA<MissingSupabaseConfiguration>()
                  .having((e) => e.code, 'code', 'SUPABASE_DEFINE_MISSING')
                  .having(
                    (e) => e.toString(),
                    'toString',
                    'MissingSupabaseConfiguration(SUPABASE_DEFINE_MISSING)',
                  ),
            ),
          );

          expect(
            () => SupabaseConfig.validate(
              url: 'http://127.0.0.1:55421',
              publishableKey: 'sensitive-placeholder-key',
              environment: 'development',
              allowLocalLoopbackHttp: true,
              isReleaseBuildOverride: true,
            ),
            throwsA(
              isA<MissingSupabaseConfiguration>()
                  .having(
                    (e) => e.code,
                    'code',
                    'SUPABASE_RELEASE_LOOPBACK_FORBIDDEN',
                  )
                  .having(
                    (e) => e.toString(),
                    'toString',
                    isNot(contains('sensitive-placeholder-key')),
                  )
                  .having(
                    (e) => e.toString(),
                    'toString',
                    isNot(contains('127.0.0.1')),
                  ),
            ),
          );

          expect(
            () => SupabaseConfig.validate(
              url: 'http://127.0.0.1:55421',
              publishableKey: 'sensitive-placeholder-key',
              isReleaseBuildOverride: true,
            ),
            throwsA(
              isA<MissingSupabaseConfiguration>().having(
                (e) => e.code,
                'code',
                'SUPABASE_HTTPS_REQUIRED',
              ),
            ),
          );

          expect(
            () => SupabaseConfig.validate(
              url: 'https://example.supabase.co?apikey=leak',
              publishableKey: 'sensitive-placeholder-key',
              isReleaseBuildOverride: true,
            ),
            throwsA(
              isA<MissingSupabaseConfiguration>()
                  .having((e) => e.code, 'code', 'SUPABASE_URL_INVALID')
                  .having(
                    (e) => e.toString(),
                    'toString',
                    isNot(contains('leak')),
                  ),
            ),
          );
        },
      );
    },
  );
}
