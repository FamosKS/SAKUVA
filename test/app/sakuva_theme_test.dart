import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakuva/app/theme/sakuva_theme.dart';

void main() {
  group('SakuvaTheme Design System v1.0 alignment', () {
    test('defines authoritative light semantic color tokens and extension', () {
      final theme = SakuvaTheme.light();
      final cs = theme.colorScheme;
      final semantic = theme.extension<SakuvaSemanticColors>();

      expect(theme.useMaterial3, isTrue);
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF7F9F7));
      expect(cs.primary, const Color(0xFF143D35));
      expect(cs.onPrimary, Colors.white);
      expect(cs.secondaryContainer, const Color(0xFFE2F6EB));
      expect(cs.onSecondaryContainer, const Color(0xFF143D35));
      expect(cs.tertiaryContainer, const Color(0xFFFFF2D8));
      expect(cs.surface, Colors.white);
      expect(cs.onSurface, const Color(0xFF172B27));
      expect(cs.onSurfaceVariant, const Color(0xFF52665F));
      expect(cs.outline, const Color(0xFF71877B));
      expect(cs.outlineVariant, const Color(0xFFDFE8E2));
      expect(cs.error, const Color(0xFFB42318));

      expect(semantic, isNotNull);
      expect(semantic!.border, const Color(0xFFDFE8E2));
      expect(semantic.borderStrong, const Color(0xFFB7C7BD));
      expect(semantic.inputBorder, const Color(0xFF71877B));
      expect(semantic.focusRing, const Color(0xFF237A5D));
      expect(semantic.chartActual, const Color(0xFF143D35));
      expect(semantic.chartProjection, const Color(0xFFA16207));
    });

    test('enforces shadowless 16px cards, 12px high-contrast inputs, and clean nav bar', () {
      final theme = SakuvaTheme.light();

      expect(theme.cardTheme.elevation, 0);
      expect(theme.cardTheme.color, Colors.white);
      final cardShape = theme.cardTheme.shape as RoundedRectangleBorder;
      expect(cardShape.borderRadius, BorderRadius.circular(16));
      expect(cardShape.side.color, const Color(0xFFDFE8E2));

      final enabledBorder =
          theme.inputDecorationTheme.enabledBorder as OutlineInputBorder;
      expect(enabledBorder.borderRadius, BorderRadius.circular(12));
      expect(enabledBorder.borderSide.color, const Color(0xFF71877B));

      final focusedBorder =
          theme.inputDecorationTheme.focusedBorder as OutlineInputBorder;
      expect(focusedBorder.borderSide.color, const Color(0xFF237A5D));
      expect(focusedBorder.borderSide.width, 2);

      expect(theme.navigationBarTheme.backgroundColor, Colors.white);
      expect(theme.navigationBarTheme.indicatorColor, const Color(0xFFE2F6EB));
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Plus Jakarta Sans');
      expect(theme.appBarTheme.titleTextStyle?.fontFamily, 'Plus Jakarta Sans');
      expect(
        theme.filledButtonTheme.style?.textStyle
            ?.resolve(<WidgetState>{})
            ?.fontFamily,
        'Plus Jakarta Sans',
      );
      expect(
        theme.outlinedButtonTheme.style?.textStyle
            ?.resolve(<WidgetState>{})
            ?.fontFamily,
        'Plus Jakarta Sans',
      );
      expect(theme.chipTheme.labelStyle?.fontFamily, 'Plus Jakarta Sans');
    });

    test('tabularNumStyle attaches tabular and lining font features', () {
      final style = SakuvaTheme.tabularNumStyle(
        const TextStyle(fontSize: 20),
        color: SakuvaTheme.deepForest,
      );
      expect(style.color, SakuvaTheme.deepForest);
      expect(
        style.fontFeatures,
        containsAll(<FontFeature>[
          const FontFeature.tabularFigures(),
          const FontFeature.liningFigures(),
        ]),
      );
    });
  });
}
