import 'package:material_ui/material_ui.dart';

const seikaiSeedColor = Color(0xFF3F6B4F);

/// Named colours for correctness and Grades, contrast-checked against their
/// paired surface or foreground in both themes (WCAG AA, at least 4.5:1).
@immutable
class SeikaiColors extends ThemeExtension<SeikaiColors> {
  const SeikaiColors({
    required this.correct,
    required this.onCorrect,
    required this.incorrect,
    required this.onIncorrect,
    required this.gradeAgain,
    required this.gradeHard,
    required this.gradeGood,
    required this.gradeEasy,
  });

  final Color correct;
  final Color onCorrect;
  final Color incorrect;
  final Color onIncorrect;
  final Color gradeAgain;
  final Color gradeHard;
  final Color gradeGood;
  final Color gradeEasy;

  static const light = SeikaiColors(
    correct: Color(0xFF1B6E3A),
    onCorrect: Color(0xFFFFFFFF),
    incorrect: Color(0xFFB3261E),
    onIncorrect: Color(0xFFFFFFFF),
    gradeAgain: Color(0xFFB3261E),
    gradeHard: Color(0xFF7A4F00),
    gradeGood: Color(0xFF1B6E3A),
    gradeEasy: Color(0xFF005A8C),
  );

  static const dark = SeikaiColors(
    correct: Color(0xFF7FD99B),
    onCorrect: Color(0xFF00391A),
    incorrect: Color(0xFFFFB4AB),
    onIncorrect: Color(0xFF690005),
    gradeAgain: Color(0xFFFFB4AB),
    gradeHard: Color(0xFFF2C46B),
    gradeGood: Color(0xFF7FD99B),
    gradeEasy: Color(0xFF8FD3FF),
  );

  @override
  SeikaiColors copyWith({
    Color? correct,
    Color? onCorrect,
    Color? incorrect,
    Color? onIncorrect,
    Color? gradeAgain,
    Color? gradeHard,
    Color? gradeGood,
    Color? gradeEasy,
  }) => SeikaiColors(
    correct: correct ?? this.correct,
    onCorrect: onCorrect ?? this.onCorrect,
    incorrect: incorrect ?? this.incorrect,
    onIncorrect: onIncorrect ?? this.onIncorrect,
    gradeAgain: gradeAgain ?? this.gradeAgain,
    gradeHard: gradeHard ?? this.gradeHard,
    gradeGood: gradeGood ?? this.gradeGood,
    gradeEasy: gradeEasy ?? this.gradeEasy,
  );

  @override
  SeikaiColors lerp(ThemeExtension<SeikaiColors>? other, double t) {
    if (other is! SeikaiColors) return this;
    return SeikaiColors(
      correct: Color.lerp(correct, other.correct, t)!,
      onCorrect: Color.lerp(onCorrect, other.onCorrect, t)!,
      incorrect: Color.lerp(incorrect, other.incorrect, t)!,
      onIncorrect: Color.lerp(onIncorrect, other.onIncorrect, t)!,
      gradeAgain: Color.lerp(gradeAgain, other.gradeAgain, t)!,
      gradeHard: Color.lerp(gradeHard, other.gradeHard, t)!,
      gradeGood: Color.lerp(gradeGood, other.gradeGood, t)!,
      gradeEasy: Color.lerp(gradeEasy, other.gradeEasy, t)!,
    );
  }
}

extension SeikaiThemeX on BuildContext {
  SeikaiColors get semanticColors =>
      Theme.of(this).extension<SeikaiColors>() ?? SeikaiColors.light;
}

/// Material 3 light theme from the shared seed.
ThemeData seikaiLightTheme() => _theme(Brightness.light);

/// Material 3 dark theme from the same seed, with off-white on dark grey so
/// thin Mincho strokes stay readable.
ThemeData seikaiDarkTheme() => _theme(Brightness.dark);

ThemeData seikaiTheme({Brightness brightness = Brightness.light}) =>
    _theme(brightness);

ThemeData _theme(Brightness brightness) {
  var scheme = ColorScheme.fromSeed(
    seedColor: seikaiSeedColor,
    brightness: brightness,
  );
  if (brightness == Brightness.dark) {
    scheme = scheme.copyWith(
      surface: const Color(0xFF1C1F1D),
      onSurface: const Color(0xFFE8E6E0),
    );
  }
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    extensions: [
      brightness == Brightness.dark ? SeikaiColors.dark : SeikaiColors.light,
    ],
  );
}
