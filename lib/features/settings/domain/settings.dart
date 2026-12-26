/// The app's appearance mode, saved as a setting.
enum ThemeSetting { system, light, dark }

/// Which typeface the review question area uses.
enum QuestionFont { mincho, gothic, textbook }

abstract final class SettingsKeys {
  static const roundSize = 'round_size';
  static const dayBoundary = 'day_boundary';
  static const dailyNewEntries = 'daily_new_notes';
  static const dailyReviews = 'daily_reviews';
  static const leechThreshold = 'leech_threshold';
  static const unlockStability = 'unlock_stability';
  static const theme = 'theme';
  static const questionFont = 'question_font';
  static const autoAdvance = 'auto_advance';
  static const reminderEnabled = 'reminder_enabled';
  static const reminderTime = 'reminder_time';
}

/// The review settings shared by every Deck.
class AppSettings {
  const AppSettings({
    this.roundSize = 7,
    this.dayBoundaryHour = 4,
    this.dailyNewEntries = 20,
    this.dailyReviews = 200,
    this.leechThreshold = 8,
    this.unlockStability = 1,
    this.reminderEnabled = false,
    this.reminderTime = '08:00',
    this.theme = ThemeSetting.system,
    this.questionFont = QuestionFont.mincho,
    this.autoAdvance = false,
  });

  final int roundSize;
  final int dayBoundaryHour;
  final int dailyNewEntries;
  final int dailyReviews;

  /// Lapses that suspend a Card until its Entry is edited.
  final int leechThreshold;

  /// FSRS stability, in days, an Entry's recognition directions need before
  /// its Gloss→kanji and Gloss→reading Cards unlock.
  final double unlockStability;

  final bool reminderEnabled;

  /// `HH:mm`, 24-hour local time.
  final String reminderTime;

  final ThemeSetting theme;
  final QuestionFont questionFont;

  /// Whether a correct answer moves to the next Card by itself.
  final bool autoAdvance;

  AppSettings copyWith({
    int? roundSize,
    int? dayBoundaryHour,
    int? dailyNewEntries,
    int? dailyReviews,
    int? leechThreshold,
    double? unlockStability,
    bool? reminderEnabled,
    String? reminderTime,
    ThemeSetting? theme,
    QuestionFont? questionFont,
    bool? autoAdvance,
  }) => AppSettings(
    roundSize: roundSize ?? this.roundSize,
    dayBoundaryHour: dayBoundaryHour ?? this.dayBoundaryHour,
    dailyNewEntries: dailyNewEntries ?? this.dailyNewEntries,
    dailyReviews: dailyReviews ?? this.dailyReviews,
    leechThreshold: leechThreshold ?? this.leechThreshold,
    unlockStability: unlockStability ?? this.unlockStability,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderTime: reminderTime ?? this.reminderTime,
    theme: theme ?? this.theme,
    questionFont: questionFont ?? this.questionFont,
    autoAdvance: autoAdvance ?? this.autoAdvance,
  );
}

abstract interface class SettingsRepository {
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}
