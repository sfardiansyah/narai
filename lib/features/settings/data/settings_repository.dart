import '../../../core/database/database.dart';
import '../domain/settings.dart';

class DriftSettingsRepository implements SettingsRepository {
  const DriftSettingsRepository(this.db);

  final AppDatabase db;

  @override
  Future<AppSettings> load() async {
    final rows = await db.select(db.settings).get();
    final values = {for (final row in rows) row.key: row.value};
    const defaults = AppSettings();

    return AppSettings(
      roundSize: _int(values, SettingsKeys.roundSize, defaults.roundSize),
      dayBoundaryHour: _int(
        values,
        SettingsKeys.dayBoundary,
        defaults.dayBoundaryHour,
      ),
      dailyNewEntries: _int(
        values,
        SettingsKeys.dailyNewEntries,
        defaults.dailyNewEntries,
      ),
      dailyReviews: _int(
        values,
        SettingsKeys.dailyReviews,
        defaults.dailyReviews,
      ),
      leechThreshold: _int(
        values,
        SettingsKeys.leechThreshold,
        defaults.leechThreshold,
      ),
      unlockStability: _double(
        values,
        SettingsKeys.unlockStability,
        defaults.unlockStability,
      ),
      reminderEnabled:
          values[SettingsKeys.reminderEnabled] == 'true' ||
          (values[SettingsKeys.reminderEnabled] == null &&
              defaults.reminderEnabled),
      reminderTime: values[SettingsKeys.reminderTime] ?? defaults.reminderTime,
      theme:
          ThemeSetting.values.asNameMap()[values[SettingsKeys.theme]] ??
          defaults.theme,
      questionFont:
          QuestionFont.values.asNameMap()[values[SettingsKeys.questionFont]] ??
          defaults.questionFont,
      autoAdvance: values[SettingsKeys.autoAdvance] == 'true',
    );
  }

  @override
  Future<void> save(AppSettings settings) {
    return db.transaction(() async {
      await _put(SettingsKeys.roundSize, '${settings.roundSize}');
      await _put(SettingsKeys.dayBoundary, '${settings.dayBoundaryHour}');
      await _put(SettingsKeys.dailyNewEntries, '${settings.dailyNewEntries}');
      await _put(SettingsKeys.dailyReviews, '${settings.dailyReviews}');
      await _put(SettingsKeys.leechThreshold, '${settings.leechThreshold}');
      await _put(SettingsKeys.unlockStability, '${settings.unlockStability}');
      await _put(SettingsKeys.reminderEnabled, '${settings.reminderEnabled}');
      await _put(SettingsKeys.reminderTime, settings.reminderTime);
      await _put(SettingsKeys.theme, settings.theme.name);
      await _put(SettingsKeys.questionFont, settings.questionFont.name);
      await _put(SettingsKeys.autoAdvance, '${settings.autoAdvance}');
    });
  }

  Future<void> _put(String key, String value) => db
      .into(db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  int _int(Map<String, String> values, String key, int fallback) {
    final value = int.tryParse(values[key] ?? '');
    return value == null || value < 0 ? fallback : value;
  }

  double _double(Map<String, String> values, String key, double fallback) {
    final value = double.tryParse(values[key] ?? '');
    return value == null || value < 0 ? fallback : value;
  }
}
