import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/core/config/api_config.dart';

void main() {
  test('accepts valid HTTPS base URL and strips trailing slashes', () {
    final config = ApiConfig.validate(baseUrl: '  https://api.sakuva.id///  ');
    expect(config.baseUrl, 'https://api.sakuva.id');
  });

  test('rejects empty, HTTP, missing-host, query, and fragment URLs', () {
    for (final invalid in <String>[
      '',
      '   ',
      'http://localhost:8000',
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
}
