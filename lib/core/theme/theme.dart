import 'package:material_ui/material_ui.dart';

/// Narai icon palette: indigo #1E2A5A, card cream #F4F2EC, hanko #D9452B.
const naraiSeedColor = Color(0xFF1E2A5A);

/// Named colours for correctness and Grades, contrast-checked against their
/// paired surface or foreground in both themes (WCAG AA, at least 4.5:1).
@immutable
class NaraiColors extends ThemeExtension<NaraiColors> {
  const NaraiColors({
    required this.correct,
    required this.onCorrect,
    required this.incorrect,
    required this.onIncorrect,
    required this.gradeAgain,
    required this.gradeHard,
    required this.gradeGood,
    required this.gradeEasy,
    required this.hanko,
    required this.onHanko,
  });

  final Color correct;
  final Color onCorrect;
  final Color incorrect;
  final Color onIncorrect;
  final Color gradeAgain;
  final Color gradeHard;
  final Color gradeGood;
  final Color gradeEasy;

  /// The icon's stamp red. Never shown while answering, where red means wrong.
  final Color hanko;
  final Color onHanko;

  static const light = NaraiColors(
    correct: Color(0xFF1B6E3A),
    onCorrect: Color(0xFFFFFFFF),
    incorrect: Color(0xFFB3261E),
    onIncorrect: Color(0xFFFFFFFF),
    gradeAgain: Color(0xFFB3261E),
    gradeHard: Color(0xFF7A4F00),
    gradeGood: Color(0xFF1B6E3A),
    gradeEasy: Color(0xFF005A8C),
    // Darker than the icon's #D9452B, which is too faint for small text.
    hanko: Color(0xFFC23A22),
    onHanko: Color(0xFFFFFFFF),
  );

  static const dark = NaraiColors(
    correct: Color(0xFF7FD99B),
    onCorrect: Color(0xFF00391A),
    incorrect: Color(0xFFFFB4AB),
    onIncorrect: Color(0xFF690005),
    gradeAgain: Color(0xFFFFB4AB),
    gradeHard: Color(0xFFF2C46B),
    gradeGood: Color(0xFF7FD99B),
    gradeEasy: Color(0xFF8FD3FF),
    hanko: Color(0xFFF08A72),
    onHanko: Color(0xFF3B0A00),
  );

  @override
  NaraiColors copyWith({
    Color? correct,
    Color? onCorrect,
    Color? incorrect,
    Color? onIncorrect,
    Color? gradeAgain,
    Color? gradeHard,
    Color? gradeGood,
    Color? gradeEasy,
    Color? hanko,
    Color? onHanko,
  }) => NaraiColors(
    correct: correct ?? this.correct,
    onCorrect: onCorrect ?? this.onCorrect,
    incorrect: incorrect ?? this.incorrect,
    onIncorrect: onIncorrect ?? this.onIncorrect,
    gradeAgain: gradeAgain ?? this.gradeAgain,
    gradeHard: gradeHard ?? this.gradeHard,
    gradeGood: gradeGood ?? this.gradeGood,
    gradeEasy: gradeEasy ?? this.gradeEasy,
    hanko: hanko ?? this.hanko,
    onHanko: onHanko ?? this.onHanko,
  );

  @override
  NaraiColors lerp(ThemeExtension<NaraiColors>? other, double t) {
    if (other is! NaraiColors) return this;
    return NaraiColors(
      correct: Color.lerp(correct, other.correct, t)!,
      onCorrect: Color.lerp(onCorrect, other.onCorrect, t)!,
      incorrect: Color.lerp(incorrect, other.incorrect, t)!,
      onIncorrect: Color.lerp(onIncorrect, other.onIncorrect, t)!,
      gradeAgain: Color.lerp(gradeAgain, other.gradeAgain, t)!,
      gradeHard: Color.lerp(gradeHard, other.gradeHard, t)!,
      gradeGood: Color.lerp(gradeGood, other.gradeGood, t)!,
      gradeEasy: Color.lerp(gradeEasy, other.gradeEasy, t)!,
      hanko: Color.lerp(hanko, other.hanko, t)!,
      onHanko: Color.lerp(onHanko, other.onHanko, t)!,
    );
  }
}

extension NaraiThemeX on BuildContext {
  NaraiColors get semanticColors =>
      Theme.of(this).extension<NaraiColors>() ?? NaraiColors.light;
}

/// Material 3 light theme from the shared seed.
ThemeData naraiLightTheme() => _theme(Brightness.light);

/// Material 3 dark theme from the same seed, with off-white on dark grey so
/// thin Mincho strokes stay readable.
ThemeData naraiDarkTheme() => _theme(Brightness.dark);

ThemeData naraiTheme({Brightness brightness = Brightness.light}) =>
    _theme(brightness);

ColorScheme _colorScheme(Brightness brightness) {
  final base = ColorScheme.fromSeed(
    seedColor: naraiSeedColor,
    brightness: brightness,
  );
  if (brightness == Brightness.light) {
    return base.copyWith(
      // The generated primary is paler than the icon's indigo.
      primary: naraiSeedColor,
      surface: const Color(0xFFEFECE4),
      onSurface: const Color(0xFF1B253B),
      onSurfaceVariant: const Color(0xFF4A5165),
      surfaceContainerLowest: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFFCFBF8),
      // Menus and dialogs are paper like the cards, not a darker beige.
      surfaceContainer: const Color(0xFFFCFBF8),
      surfaceContainerHigh: const Color(0xFFFCFBF8),
      surfaceContainerHighest: const Color(0xFFDDD9CC),
      outline: const Color(0xFF77756E),
      outlineVariant: const Color(0xFFC9C6BC),
    );
  }
  return base.copyWith(
    surface: const Color(0xFF141A2E),
    onSurface: const Color(0xFFECE9E2),
    onSurfaceVariant: const Color(0xFFC5C8D6),
    surfaceContainerLowest: const Color(0xFF0E1425),
    surfaceContainerLow: const Color(0xFF212A45),
    surfaceContainer: const Color(0xFF25304E),
    surfaceContainerHigh: const Color(0xFF2A3556),
    surfaceContainerHighest: const Color(0xFF313D60),
    outline: const Color(0xFF8F93A3),
    outlineVariant: const Color(0xFF3D4560),
  );
}

TextTheme _textTheme(TextTheme base) => base.copyWith(
  displayLarge: base.displayLarge?.copyWith(
    fontSize: 58,
    fontWeight: FontWeight.w500,
    height: 1.15,
    letterSpacing: -0.5,
  ),
  headlineSmall: base.headlineSmall?.copyWith(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.25,
  ),
  titleLarge: base.titleLarge?.copyWith(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.25,
  ),
  titleMedium: base.titleMedium?.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.35,
  ),
  titleSmall: base.titleSmall?.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.35,
  ),
  bodyLarge: base.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
  bodyMedium: base.bodyMedium?.copyWith(fontSize: 14, height: 1.45),
  bodySmall: base.bodySmall?.copyWith(fontSize: 12, height: 1.4),
  labelLarge: base.labelLarge?.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  ),
  labelMedium: base.labelMedium?.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w600,
  ),
);

ThemeData _theme(Brightness brightness) {
  final scheme = _colorScheme(brightness);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final textTheme = _textTheme(base.textTheme);
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: scheme.outlineVariant),
  );
  final focusedBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: scheme.primary, width: 1.5),
  );
  final errorBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: scheme.error),
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );

  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: textTheme,
    extensions: [
      brightness == Brightness.dark ? NaraiColors.dark : NaraiColors.light,
    ],
    appBarTheme: AppBarThemeData(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        fontSize: 20,
        color: scheme.onSurface,
      ),
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: focusedBorder,
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder.copyWith(
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
      disabledBorder: inputBorder.copyWith(
        borderSide: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      labelStyle: textTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      floatingLabelStyle: textTheme.bodyMedium?.copyWith(color: scheme.primary),
      helperStyle: textTheme.bodySmall?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      hintStyle: textTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: buttonShape,
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: buttonShape,
        textStyle: textTheme.labelLarge,
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: textTheme.labelLarge,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 1,
      focusElevation: 2,
      hoverElevation: 2,
      highlightElevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      extendedTextStyle: textTheme.labelLarge,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: scheme.onInverseSurface,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 24,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.surfaceContainerHighest,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      textColor: scheme.onSurface,
    ),
  );
}
