import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';

void main() {
  test('SAKUVA theme uses the documented semantic tokens', () {
    final ThemeData theme = SakuvaTheme.light();

    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.primary, const Color(0xFF143D35));
    expect(theme.colorScheme.secondary, const Color(0xFF64D8A3));
    expect(theme.colorScheme.tertiary, const Color(0xFFF2B95E));
    expect(theme.colorScheme.onSurface, const Color(0xFF172B27));
  });
}
