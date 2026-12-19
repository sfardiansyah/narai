import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/theme/question_font.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';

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
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    final prompt = tester.widget<Text>(find.text('猫'));
    expect(prompt.locale, const Locale('ja'));
    expect(prompt.style?.locale, const Locale('ja'));
    expect(prompt.style?.fontFamily, isNot(minchoFontFamily));
    expect(tester.takeException(), isNull);
  });

  testWidgets('answered controls and decoy reports stay reachable at 2x text', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('anjing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('anjing'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Wrong.'), findsOneWidget);
    expect(find.text('Next').hitTestable(), findsOneWidget);
    expect(find.text('Undo').hitTestable(), findsOneWidget);
    final flag = find.byTooltip('Report bad decoy');
    expect(flag, findsWidgets);
    await tester.ensureVisible(flag.first);
    await tester.pumpAndSettle();
    expect(flag.first.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
