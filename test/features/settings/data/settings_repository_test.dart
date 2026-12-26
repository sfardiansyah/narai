import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/settings.dart';

void main() {
  late AppDatabase db;
  late DriftSettingsRepository settings;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = DriftSettingsRepository(db);
  });

  tearDown(() => db.close());

  test('a fresh database supplies the review defaults', () async {
    final stored = await settings.load();

    expect(stored.roundSize, 7);
    expect(stored.dayBoundaryHour, 4);
    expect(stored.dailyNewEntries, 20);
    expect(stored.dailyReviews, 200);
    expect(stored.leechThreshold, 8);
    expect(stored.unlockStability, 1);
    expect(stored.reminderEnabled, isFalse);
    expect(stored.reminderTime, '08:00');
    expect(stored.theme, ThemeSetting.system);
    expect(stored.questionFont, QuestionFont.mincho);
    expect(stored.autoAdvance, isFalse);
  });

  test('saved settings survive a new repository', () async {
    await settings.save(
      const AppSettings(
        roundSize: 9,
        dayBoundaryHour: 3,
        dailyNewEntries: 12,
        dailyReviews: 150,
        leechThreshold: 5,
        unlockStability: 2.5,
        reminderEnabled: true,
        reminderTime: '19:30',
        theme: ThemeSetting.dark,
        questionFont: QuestionFont.textbook,
        autoAdvance: true,
      ),
    );

    final stored = await DriftSettingsRepository(db).load();
    expect(stored.roundSize, 9);
    expect(stored.dayBoundaryHour, 3);
    expect(stored.dailyNewEntries, 12);
    expect(stored.dailyReviews, 150);
    expect(stored.leechThreshold, 5);
    expect(stored.unlockStability, 2.5);
    expect(stored.reminderEnabled, isTrue);
    expect(stored.reminderTime, '19:30');
    expect(stored.theme, ThemeSetting.dark);
    expect(stored.questionFont, QuestionFont.textbook);
    expect(stored.autoAdvance, isTrue);
  });

  test('an unreadable number falls back to its default', () async {
    await db
        .into(db.settings)
        .insert(
          SettingsCompanion.insert(key: SettingsKeys.roundSize, value: 'x'),
        );

    expect((await settings.load()).roundSize, 7);
  });

  test('an unreadable appearance setting falls back to its default', () async {
    await db
        .into(db.settings)
        .insert(
          SettingsCompanion.insert(key: SettingsKeys.theme, value: 'sepia'),
        );
    await db
        .into(db.settings)
        .insert(
          SettingsCompanion.insert(
            key: SettingsKeys.questionFont,
            value: 'comic',
          ),
        );

    final stored = await settings.load();
    expect(stored.theme, ThemeSetting.system);
    expect(stored.questionFont, QuestionFont.mincho);
  });
}
