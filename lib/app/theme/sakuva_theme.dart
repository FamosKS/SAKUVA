import 'package:flutter/material.dart';

abstract final class SakuvaTheme {
  static const Color deepForest = Color(0xFF143D35);
  static const Color freshMint = Color(0xFF64D8A3);
  static const Color warmAmber = Color(0xFFF2B95E);
  static const Color darkNeutral = Color(0xFF172B27);
  static const Color background = Color(0xFFF7F9F7);

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: deepForest,
        onPrimary: Colors.white,
        secondary: freshMint,
        onSecondary: darkNeutral,
        tertiary: warmAmber,
        onTertiary: darkNeutral,
        surface: Colors.white,
        onSurface: darkNeutral,
        error: Color(0xFFB3261E),
        onError: Colors.white,
      ),
      scaffoldBackgroundColor: background,
    );
  }
}
