import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/core/config/api_config.dart';

void main() {
  group('ApiConfig P11-D05 baseline HTTPS validation', () {
    test('accepts valid HTTPS base URL and strips trailing slashes', () {
      final config = ApiConfig.validate(
        baseUrl: '  https://api.sakuva.id///  ',
      );
      expect(config.baseUrl, 'https://api.sakuva.id');
    });

    test('rejects empty, HTTP, missing-host, query, and fragment URLs', () {
      for (final invalid in <String>[
        '',
        '   ',
        'http://localhost:8000',
        'http://127.0.0.1:8000',
        'http://[::1]:8000',
        'http://api.sakuva.id',
        'https://',
        'https://api.sakuva.id?foo=bar',
        'https://api.sakuva.id#frag',
        'not-a-url',
      ]) {
        expect(
          () => ApiConfig.validate(baseUrl: invalid),
          throwsA(isA<MissingApiConfiguration>()),
          reason: 'Expected $invalid to be rejected',
        );
      }
    });

    test('rejects loopback HTTP when override is explicitly disabled', () {
      for (final url in <String>[
        'http://127.0.0.1:8000',
        'http://localhost:8000',
        'http://[::1]:8000',
      ]) {
        expect(
          () => ApiConfig.validate(
            baseUrl: url,
            environment: 'development',
            allowLocalLoopbackHttp: false,
          ),
          throwsA(isA<MissingApiConfiguration>()),
          reason: 'Override disabled must reject $url',
        );
      }
    });
  });

  group('ApiConfig P11-D05 local-loopback dev/test override — Positive', () {
    test(
      'accepts approved loopback HTTP endpoints in explicit development build',
      () {
        for (final entry in <String, String>{
          'http://127.0.0.1:8000': 'http://127.0.0.1:8000',
          'http://localhost:8000///': 'http://localhost:8000',
          'http://[::1]:8000': 'http://[::1]:8000',
        }.entries) {
          final config = ApiConfig.validate(
            baseUrl: entry.key,
            environment: 'development',
            allowLocalLoopbackHttp: true,
            isReleaseBuildOverride: false,
          );
          expect(config.baseUrl, entry.value);
        }
      },
    );

    test('accepts approved loopback HTTP endpoints in explicit test build', () {
      final config = ApiConfig.validate(
        baseUrl: 'http://127.0.0.1:8000/',
        environment: 'test',
        allowLocalLoopbackHttp: true,
        isReleaseBuildOverride: false,
      );
      expect(config.baseUrl, 'http://127.0.0.1:8000');
    });

    test('preserves HTTPS acceptance when dev/test override is enabled', () {
      final config = ApiConfig.validate(
        baseUrl: 'https://api.sakuva.id/',
        environment: 'development',
        allowLocalLoopbackHttp: true,
        isReleaseBuildOverride: false,
      );
      expect(config.baseUrl, 'https://api.sakuva.id');
    });
  });

  group('ApiConfig P11-D05 local-loopback override — Negative & Security', () {
    test('rejects loopback HTTP and override activation in release/profile builds even with development flag', () {
      expect(
        () => ApiConfig.validate(
          baseUrl: 'http://127.0.0.1:8000',
          environment: 'development',
          allowLocalLoopbackHttp: true,
          isReleaseBuildOverride: true,
        ),
        throwsA(isA<MissingApiConfiguration>()),
      );

      // Even with HTTPS URL, attempting to enable override in release/profile fails closed.
      expect(
        () => ApiConfig.validate(
          baseUrl: 'https://api.sakuva.id',
          environment: 'development',
          allowLocalLoopbackHttp: true,
          isReleaseBuildOverride: true,
        ),
        throwsA(isA<MissingApiConfiguration>()),
      );
    });

    test('rejects loopback HTTP and override activation in production or unknown environments', () {
      for (final env in <String>['production', 'staging', 'prod', '']) {
        expect(
          () => ApiConfig.validate(
            baseUrl: 'http://127.0.0.1:8000',
            environment: env,
            allowLocalLoopbackHttp: true,
            isReleaseBuildOverride: false,
          ),
          throwsA(isA<MissingApiConfiguration>()),
          reason: 'Environment "$env" must reject local-loopback override',
        );
      }
    });

    test('rejects arbitrary LAN IPs, private IPs, and wildcard addresses over HTTP', () {
      for (final lanUrl in <String>[
        'http://192.168.1.10:8000',
        'http://10.0.2.2:8000',
        'http://10.0.0.5:8000',
        'http://172.16.0.12:8000',
        'http://0.0.0.0:8000',
        'http://127.0.0.2:8000',
      ]) {
        expect(
          () => ApiConfig.validate(
            baseUrl: lanUrl,
            environment: 'development',
            allowLocalLoopbackHttp: true,
            isReleaseBuildOverride: false,
          ),
          throwsA(isA<MissingApiConfiguration>()),
          reason: 'LAN/non-approved HTTP host $lanUrl must be rejected',
        );
      }
    });

    test('rejects public hostnames over HTTP even when development/test override is enabled', () {
      for (final publicHttp in <String>[
        'http://api.sakuva.id',
        'http://example.com:8000',
        'http://localhost.evil.com:8000',
        'http://127.0.0.1.evil.com:8000',
      ]) {
        expect(
          () => ApiConfig.validate(
            baseUrl: publicHttp,
            environment: 'test',
            allowLocalLoopbackHttp: true,
            isReleaseBuildOverride: false,
          ),
          throwsA(isA<MissingApiConfiguration>()),
          reason: 'Public HTTP host $publicHttp must be rejected',
        );
      }
    });

    test('rejects malformed URLs, unsupported schemes, embedded credentials, queries, and fragments', () {
      for (final invalid in <String>[
        'ftp://127.0.0.1:8000',
        'file:///127.0.0.1',
        'ws://127.0.0.1:8000',
        'http://',
        'https://',
        'not-a-url',
        'http://user:pass@127.0.0.1:8000',
        'http://127.0.0.1:8000?token=leak',
        'http://127.0.0.1:8000#frag',
      ]) {
        expect(
          () => ApiConfig.validate(
            baseUrl: invalid,
            environment: 'development',
            allowLocalLoopbackHttp: true,
            isReleaseBuildOverride: false,
          ),
          throwsA(isA<MissingApiConfiguration>()),
          reason: 'Invalid URL $invalid must be rejected',
        );
      }
    });

    test('emits non-secret diagnostic codes without exposing URLs', () {
      expect(
        () => ApiConfig.validate(baseUrl: ''),
        throwsA(
          isA<MissingApiConfiguration>()
              .having((e) => e.code, 'code', 'API_DEFINE_MISSING')
              .having(
                (e) => e.toString(),
                'toString',
                'MissingApiConfiguration(API_DEFINE_MISSING)',
              ),
        ),
      );

      expect(
        () => ApiConfig.validate(
          baseUrl: 'http://127.0.0.1:8000',
          environment: 'development',
          allowLocalLoopbackHttp: true,
          isReleaseBuildOverride: true,
        ),
        throwsA(
          isA<MissingApiConfiguration>()
              .having((e) => e.code, 'code', 'API_RELEASE_LOOPBACK_FORBIDDEN')
              .having(
                (e) => e.toString(),
                'toString',
                isNot(contains('127.0.0.1')),
              ),
        ),
      );

      expect(
        () => ApiConfig.validate(
          baseUrl: 'http://127.0.0.1:8000',
          isReleaseBuildOverride: true,
        ),
        throwsA(
          isA<MissingApiConfiguration>().having(
            (e) => e.code,
            'code',
            'API_HTTPS_REQUIRED',
          ),
        ),
      );

      expect(
        () => ApiConfig.validate(
          baseUrl: 'https://api.sakuva.id?token=leak',
          isReleaseBuildOverride: true,
        ),
        throwsA(
          isA<MissingApiConfiguration>()
              .having((e) => e.code, 'code', 'API_URL_INVALID')
              .having((e) => e.toString(), 'toString', isNot(contains('leak'))),
        ),
      );
    });
  });
}
