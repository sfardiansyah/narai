import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/core/di/providers.dart';
import 'package:seikai/core/theme/question_font.dart';
import 'package:seikai/core/router/app.dart';
import 'package:seikai/features/deck/data/deck_repository.dart';
import 'package:seikai/features/note/data/entry_repository.dart';
import 'package:seikai/features/review/data/review_repository.dart';
import 'package:seikai/features/review/data/study_repository.dart';
import 'package:seikai/features/settings/data/settings_repository.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedReviewableEntry(db);
  });

  tearDown(() => db.close());

  testWidgets('Japanese text uses the Japanese locale and scales with text', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
        ],
        child: const SeikaiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Start review'));
    await tester.pumpAndSettle();

    final prompt = tester.widget<Text>(find.text('猫'));
    expect(prompt.locale, const Locale('ja'));
    expect(prompt.style?.locale, const Locale('ja'));
    expect(prompt.style?.fontFamily, isNot(minchoFontFamily));
    expect(tester.takeException(), isNull);
  });
}
