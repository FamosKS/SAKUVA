import 'package:flutter/material.dart';

/// Semantic color extension implementing SAKUVA Design System v1.0 light roles.
@immutable
class SakuvaSemanticColors extends ThemeExtension<SakuvaSemanticColors> {
  const SakuvaSemanticColors({
    required this.surfaceMuted,
    required this.surfaceInverse,
    required this.surfaceInverseForeground,
    required this.border,
    required this.borderStrong,
    required this.inputBorder,
    required this.focusRing,
    required this.success,
    required this.successSoft,
    required this.successSoftForeground,
    required this.warning,
    required this.warningSoft,
    required this.warningSoftForeground,
    required this.danger,
    required this.dangerSoft,
    required this.dangerSoftForeground,
    required this.info,
    required this.infoSoft,
    required this.infoSoftForeground,
    required this.chartActual,
    required this.chartProjection,
    required this.chartIncome,
    required this.chartExpense,
    required this.chartSavings,
    required this.chartBudget,
  });

  final Color surfaceMuted;
  final Color surfaceInverse;
  final Color surfaceInverseForeground;
  final Color border;
  final Color borderStrong;
  final Color inputBorder;
  final Color focusRing;
  final Color success;
  final Color successSoft;
  final Color successSoftForeground;
  final Color warning;
  final Color warningSoft;
  final Color warningSoftForeground;
  final Color danger;
  final Color dangerSoft;
  final Color dangerSoftForeground;
  final Color info;
  final Color infoSoft;
  final Color infoSoftForeground;
  final Color chartActual;
  final Color chartProjection;
  final Color chartIncome;
  final Color chartExpense;
  final Color chartSavings;
  final Color chartBudget;

  static const SakuvaSemanticColors light = SakuvaSemanticColors(
    surfaceMuted: Color(0xFFEEF3F0),
    surfaceInverse: Color(0xFF143D35),
    surfaceInverseForeground: Color(0xFFFFFFFF),
    border: Color(0xFFDFE8E2),
    borderStrong: Color(0xFFB7C7BD),
    inputBorder: Color(0xFF71877B),
    focusRing: Color(0xFF237A5D),
    success: Color(0xFF16794A),
    successSoft: Color(0xFFEAF7EF),
    successSoftForeground: Color(0xFF14532D),
    warning: Color(0xFFA16207),
    warningSoft: Color(0xFFFFF6E5),
    warningSoftForeground: Color(0xFF7C3E00),
    danger: Color(0xFFB42318),
    dangerSoft: Color(0xFFFEECEB),
    dangerSoftForeground: Color(0xFF8A1C13),
    info: Color(0xFF175CD3),
    infoSoft: Color(0xFFEFF6FF),
    infoSoftForeground: Color(0xFF1849A9),
    chartActual: Color(0xFF143D35),
    chartProjection: Color(0xFFA16207),
    chartIncome: Color(0xFF2874A6),
    chartExpense: Color(0xFFB42318),
    chartSavings: Color(0xFF654DA8),
    chartBudget: Color(0xFF71877B),
  );

  @override
  SakuvaSemanticColors copyWith({
    Color? surfaceMuted,
    Color? surfaceInverse,
    Color? surfaceInverseForeground,
    Color? border,
    Color? borderStrong,
    Color? inputBorder,
    Color? focusRing,
    Color? success,
    Color? successSoft,
    Color? successSoftForeground,
    Color? warning,
    Color? warningSoft,
    Color? warningSoftForeground,
    Color? danger,
    Color? dangerSoft,
    Color? dangerSoftForeground,
    Color? info,
    Color? infoSoft,
    Color? infoSoftForeground,
    Color? chartActual,
    Color? chartProjection,
    Color? chartIncome,
    Color? chartExpense,
    Color? chartSavings,
    Color? chartBudget,
  }) {
    return SakuvaSemanticColors(
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfaceInverse: surfaceInverse ?? this.surfaceInverse,
      surfaceInverseForeground:
          surfaceInverseForeground ?? this.surfaceInverseForeground,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      inputBorder: inputBorder ?? this.inputBorder,
      focusRing: focusRing ?? this.focusRing,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      successSoftForeground:
          successSoftForeground ?? this.successSoftForeground,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      warningSoftForeground:
          warningSoftForeground ?? this.warningSoftForeground,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      dangerSoftForeground: dangerSoftForeground ?? this.dangerSoftForeground,
      info: info ?? this.info,
      infoSoft: infoSoft ?? this.infoSoft,
      infoSoftForeground: infoSoftForeground ?? this.infoSoftForeground,
      chartActual: chartActual ?? this.chartActual,
      chartProjection: chartProjection ?? this.chartProjection,
      chartIncome: chartIncome ?? this.chartIncome,
      chartExpense: chartExpense ?? this.chartExpense,
      chartSavings: chartSavings ?? this.chartSavings,
      chartBudget: chartBudget ?? this.chartBudget,
    );
  }

  @override
  SakuvaSemanticColors lerp(
    covariant ThemeExtension<SakuvaSemanticColors>? other,
    double t,
  ) {
    if (other is! SakuvaSemanticColors) {
      return this;
    }
    return SakuvaSemanticColors(
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      surfaceInverse: Color.lerp(surfaceInverse, other.surfaceInverse, t)!,
      surfaceInverseForeground: Color.lerp(
        surfaceInverseForeground,
        other.surfaceInverseForeground,
        t,
      )!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      successSoftForeground: Color.lerp(
        successSoftForeground,
        other.successSoftForeground,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      warningSoftForeground: Color.lerp(
        warningSoftForeground,
        other.warningSoftForeground,
        t,
      )!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      dangerSoftForeground: Color.lerp(
        dangerSoftForeground,
        other.dangerSoftForeground,
        t,
      )!,
      info: Color.lerp(info, other.info, t)!,
      infoSoft: Color.lerp(infoSoft, other.infoSoft, t)!,
      infoSoftForeground: Color.lerp(
        infoSoftForeground,
        other.infoSoftForeground,
        t,
      )!,
      chartActual: Color.lerp(chartActual, other.chartActual, t)!,
      chartProjection: Color.lerp(chartProjection, other.chartProjection, t)!,
      chartIncome: Color.lerp(chartIncome, other.chartIncome, t)!,
      chartExpense: Color.lerp(chartExpense, other.chartExpense, t)!,
      chartSavings: Color.lerp(chartSavings, other.chartSavings, t)!,
      chartBudget: Color.lerp(chartBudget, other.chartBudget, t)!,
    );
  }
}

/// Authoritative Material 3 theme implementing SAKUVA Design System v1.0.
///
/// Bundles SIL OFL `Plus Jakarta Sans` static TrueType weights (400–800)
/// offline in `assets/fonts/` (registered in `pubspec.yaml`) so no runtime
/// network font fetching is required.
abstract final class SakuvaTheme {
  static const String fontFamily = 'Plus Jakarta Sans';
  // Brand anchor primitives
  static const Color deepForest = Color(0xFF143D35);
  static const Color freshMint = Color(0xFF64D8A3);
  static const Color warmAmber = Color(0xFFF2B95E);
  static const Color darkNeutral = Color(0xFF172B27);

  // Light theme semantic tokens
  static const Color background = Color(0xFFF7F9F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEEF3F0);
  static const Color secondary = Color(0xFFE2F6EB);
  static const Color accent = Color(0xFFFFF2D8);
  static const Color accentForeground = Color(0xFF4A3510);
  static const Color mutedForeground = Color(0xFF52665F);
  static const Color border = Color(0xFFDFE8E2);
  static const Color borderStrong = Color(0xFFB7C7BD);
  static const Color inputBorder = Color(0xFF71877B);
  static const Color focusRing = Color(0xFF237A5D);
  static const Color danger = Color(0xFFB42318);
  static const Color dangerSoft = Color(0xFFFEECEB);
  static const Color dangerSoftForeground = Color(0xFF8A1C13);

  // Shared radii (Design System §1.8)
  static const double radiusControl = 12;
  static const double radiusCard = 16;
  static const double radiusDialog = 20;

  static SakuvaSemanticColors semanticOf(BuildContext context) {
    return Theme.of(context).extension<SakuvaSemanticColors>() ??
        SakuvaSemanticColors.light;
  }

  /// Applies tabular lining numerals for Rupiah, percentages, and dates.
  static TextStyle tabularNumStyle(TextStyle? base, {Color? color}) {
    return (base ?? const TextStyle()).copyWith(
      color: color,
      fontFeatures: const <FontFeature>[
        FontFeature.tabularFigures(),
        FontFeature.liningFigures(),
      ],
    );
  }

  static ThemeData light() {
    const ColorScheme colorScheme = ColorScheme.light(
      primary: deepForest,
      onPrimary: Colors.white,
      primaryContainer: secondary,
      onPrimaryContainer: deepForest,
      secondary: freshMint,
      onSecondary: darkNeutral,
      secondaryContainer: secondary,
      onSecondaryContainer: deepForest,
      tertiary: warmAmber,
      onTertiary: darkNeutral,
      tertiaryContainer: accent,
      onTertiaryContainer: accentForeground,
      surface: surface,
      onSurface: darkNeutral,
      surfaceContainerLowest: surface,
      surfaceContainerLow: background,
      surfaceContainer: surfaceMuted,
      surfaceContainerHigh: Color(0xFFE5ECE8),
      surfaceContainerHighest: Color(0xFFDFE8E2),
      onSurfaceVariant: mutedForeground,
      outline: inputBorder,
      outlineVariant: border,
      error: danger,
      onError: Colors.white,
      errorContainer: dangerSoft,
      onErrorContainer: dangerSoftForeground,
    );

    const TextTheme textTheme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 32,
        height: 40 / 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: darkNeutral,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
        color: darkNeutral,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        height: 30 / 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: darkNeutral,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w700,
        color: darkNeutral,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        color: darkNeutral,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: darkNeutral,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: darkNeutral,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 21 / 14,
        fontWeight: FontWeight.w400,
        color: darkNeutral,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 18 / 12,
        fontWeight: FontWeight.w400,
        color: mutedForeground,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: darkNeutral,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: mutedForeground,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        height: 16 / 11,
        fontWeight: FontWeight.w600,
        color: mutedForeground,
      ),
    );

    final OutlineInputBorder enabledInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusControl),
      borderSide: const BorderSide(color: inputBorder, width: 1),
    );
    final OutlineInputBorder focusedInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusControl),
      borderSide: const BorderSide(color: focusRing, width: 2),
    );
    final OutlineInputBorder errorInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusControl),
      borderSide: const BorderSide(color: danger, width: 1.5),
    );
    final OutlineInputBorder disabledInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusControl),
      borderSide: const BorderSide(color: border, width: 1),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme.apply(fontFamily: fontFamily),
      extensions: const <ThemeExtension<dynamic>>[SakuvaSemanticColors.light],
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: darkNeutral,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          height: 26 / 18,
          fontWeight: FontWeight.w700,
          color: darkNeutral,
        ),
        shape: Border(bottom: BorderSide(color: border, width: 1)),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        labelStyle: const TextStyle(
          color: mutedForeground,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: const TextStyle(
          color: deepForest,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: const TextStyle(color: mutedForeground),
        border: enabledInputBorder,
        enabledBorder: enabledInputBorder,
        focusedBorder: focusedInputBorder,
        errorBorder: errorInputBorder,
        focusedErrorBorder: errorInputBorder,
        disabledBorder: disabledInputBorder,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: deepForest,
          foregroundColor: Colors.white,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: darkNeutral,
          backgroundColor: surface,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: const BorderSide(color: inputBorder, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: deepForest,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        height: 70,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: secondary,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? deepForest : mutedForeground,
            size: 22,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            height: 16 / 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? deepForest : mutedForeground,
            overflow: TextOverflow.ellipsis,
          );
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.selected)) {
              return deepForest;
            }
            return surfaceMuted;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.selected)) {
              return Colors.white;
            }
            return darkNeutral;
          }),
          side: WidgetStateProperty.all(
            const BorderSide(color: border, width: 1),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusControl),
            ),
          ),
          textStyle: WidgetStateProperty.all(
            const TextStyle(
              fontFamily: fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusDialog),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusDialog),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceMuted,
        selectedColor: secondary,
        side: const BorderSide(color: border, width: 1),
        shape: const StadiumBorder(),
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: darkNeutral,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: deepForest,
        linearTrackColor: surfaceMuted,
        linearMinHeight: 6,
      ),
    );
  }
}
