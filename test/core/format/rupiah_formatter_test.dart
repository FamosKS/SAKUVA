import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/core/format/rupiah_formatter.dart';

void main() {
  test('formats zero, positive, negative, and plus-prefixed Rupiah values', () {
    expect(RupiahFormatter.format(0), 'Rp0');
    expect(RupiahFormatter.format(25000), 'Rp25.000');
    expect(RupiahFormatter.format(1500000), 'Rp1.500.000');
    expect(RupiahFormatter.format(-7500), '-Rp7.500');
    expect(RupiahFormatter.format(10000, showPlus: true), '+Rp10.000');
    expect(RupiahFormatter.format(0, showPlus: true), 'Rp0');
  });

  test('parses valid Indonesian integer Rupiah strings', () {
    expect(RupiahFormatter.parse('25000'), 25000);
    expect(RupiahFormatter.parse('25.000'), 25000);
    expect(RupiahFormatter.parse('Rp 1.500.000'), 1500000);
    expect(RupiahFormatter.parse('rp500'), 500);
    expect(RupiahFormatter.parse('0', allowZero: true), 0);
    expect(RupiahFormatter.parse('-Rp 5.000', allowNegative: true), -5000);
  });

  test('rejects zero/negative by default, decimals, and malformed inputs', () {
    for (final invalid in <String>[
      '',
      '   ',
      '0',
      '-5000',
      '10000.50',
      '10,000',
      '1.00',
      'abc',
      'Rp',
      '--5000',
    ]) {
      expect(
        RupiahFormatter.parse(invalid),
        isNull,
        reason: 'Expected $invalid to return null',
      );
    }
  });
}
