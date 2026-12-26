import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/theme/theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final bright = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (bright + 0.05) / (dark + 0.05);
}

void main() {
  test('light and dark themes both ship as Material 3 from one seed', () {
    final light = naraiLightTheme();
    final dark = naraiDarkTheme();

    expect(light.useMaterial3, isTrue);
    expect(dark.useMaterial3, isTrue);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.colorScheme.primary, isNot(dark.colorScheme.primary));
    expect(naraiTheme().brightness, Brightness.light);
    expect(naraiTheme(brightness: Brightness.dark).brightness, Brightness.dark);
  });

  test('dark Mincho uses off-white on dark grey, not white on black', () {
    final dark = naraiDarkTheme();
    expect(dark.colorScheme.surface, isNot(Colors.black));
    expect(dark.colorScheme.onSurface.computeLuminance(), greaterThan(0.7));
    expect(
      _contrast(dark.colorScheme.onSurface, dark.colorScheme.surface),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('semantic colours meet WCAG AA in both themes', () {
    for (final theme in [naraiLightTheme(), naraiDarkTheme()]) {
      final colors = theme.extension<NaraiColors>()!;
      final surface = theme.colorScheme.surface;
      expect(
        _contrast(colors.onCorrect, colors.correct),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(colors.onIncorrect, colors.incorrect),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(colors.onHanko, colors.hanko),
        greaterThanOrEqualTo(4.5),
      );
      for (final background in [
        surface,
        theme.colorScheme.surfaceContainerLow,
      ]) {
        expect(_contrast(colors.hanko, background), greaterThanOrEqualTo(4.5));
        expect(
          _contrast(theme.colorScheme.primary, background),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(
        _contrast(theme.colorScheme.onPrimary, theme.colorScheme.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(_contrast(colors.gradeAgain, surface), greaterThanOrEqualTo(4.5));
      expect(_contrast(colors.gradeHard, surface), greaterThanOrEqualTo(4.5));
      expect(_contrast(colors.gradeGood, surface), greaterThanOrEqualTo(4.5));
      expect(_contrast(colors.gradeEasy, surface), greaterThanOrEqualTo(4.5));
    }
  });

  test('surface containers and feedback tints keep readable contrast', () {
    for (final theme in [naraiLightTheme(), naraiDarkTheme()]) {
      final scheme = theme.colorScheme;
      final colors = theme.extension<NaraiColors>()!;
      final surfaces = [
        scheme.surface,
        scheme.surfaceContainerLowest,
        scheme.surfaceContainerLow,
        scheme.surfaceContainerHigh,
      ];
      for (final surface in surfaces) {
        expect(_contrast(scheme.onSurface, surface), greaterThanOrEqualTo(4.5));
      }
      expect(
        _contrast(scheme.onSurfaceVariant, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(scheme.onSurfaceVariant, scheme.surfaceContainerLow),
        greaterThanOrEqualTo(4.5),
      );
      for (final feedback in [colors.correct, colors.incorrect]) {
        final tint = Color.alphaBlend(
          feedback.withValues(alpha: 0.12),
          scheme.surface,
        );
        expect(_contrast(feedback, tint), greaterThanOrEqualTo(4.5));
      }
      expect(theme.cardTheme.elevation, 0);
      expect(theme.inputDecorationTheme.filled, isTrue);
      expect(theme.inputDecorationTheme.border, isA<OutlineInputBorder>());
    }
  });
}
