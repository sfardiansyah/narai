import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/features/deck/data/deck_repository.dart';
import 'package:seikai/features/note/data/entry_repository.dart';
import 'package:seikai/features/note/domain/face.dart';
import 'package:seikai/features/review/data/review_repository.dart';
import 'package:seikai/features/review/data/study_repository.dart';
import 'package:seikai/features/settings/data/settings_repository.dart';
import 'package:seikai/features/settings/domain/settings.dart';
import 'package:seikai/core/router/app.dart';
import 'package:seikai/core/di/providers.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedReviewableEntry(db);
  });

  tearDown(() => db.close());

  Future<int> addReadingDirection({DateTime? buriedUntil}) async {
    final first = (await db.select(db.cards).get()).single;
    return db
        .into(db.cards)
        .insert(
          CardsCompanion.insert(
            entryId: first.entryId,
            promptFace: Face.reading.name,
            answerFace: Face.gloss.name,
            due: first.due.add(const Duration(milliseconds: 1)),
            buriedUntil: Value(buriedUntil),
          ),
        );
  }

  Future<void> pumpApp(WidgetTester tester) async {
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
  }

  testWidgets('reviews a due Card and keeps the Review after restart', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester);

    expect(find.text('猫'), findsOneWidget);
    await tester.tap(find.byTooltip('Mulai ulasan'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih arti yang benar'), findsOneWidget);
    for (final option in ['kucing', 'anjing', 'burung', 'ikan']) {
      expect(find.text(option), findsOneWidget);
    }

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();

    expect(find.text('Benar'), findsOneWidget);
    expect(find.text('Berikutnya'), findsOneWidget);

    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada kartu yang jatuh tempo.'), findsOneWidget);
    expect(find.text('Ulasan tersimpan: 1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Mulai ulasan'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada kartu yang jatuh tempo.'), findsOneWidget);
    expect(find.text('Ulasan tersimpan: 1'), findsOneWidget);
  });

  testWidgets('undo restores the unanswered Card and removes the Review', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester);
    await tester.tap(find.byTooltip('Mulai ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    expect(find.text('Benar'), findsOneWidget);

    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();

    expect(find.text('Benar'), findsNothing);
    expect(await db.select(db.reviewLogs).get(), isEmpty);

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    expect(find.text('Benar'), findsOneWidget);
  });

  testWidgets('a Round recap ends the session with its totals', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await DriftSettingsRepository(db).save(const AppSettings(roundSize: 1));

    await pumpApp(tester);
    await tester.tap(find.byTooltip('Mulai ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Ronde 1'), findsOneWidget);
    expect(find.text('1 dari 1 benar'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);

    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada kartu yang jatuh tempo.'), findsOneWidget);
    expect(find.text('Ulasan tersimpan: 1'), findsOneWidget);
  });

  testWidgets('reopening review does not replay an answered Card', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester);

    await tester.tap(find.byTooltip('Mulai ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    expect(find.text('Benar'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Mulai ulasan'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada kartu yang jatuh tempo.'), findsOneWidget);
    expect(find.text('Ulasan tersimpan: 1'), findsOneWidget);
  });

  testWidgets('background time is excluded from the response time', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester);
    await tester.tap(find.byTooltip('Mulai ulasan'));
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1500)),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();

    final review = (await db.select(db.reviewLogs).get()).single;
    expect(review.correct, isTrue);
    expect(review.responseMs, lessThan(1000));
  });

  testWidgets('two due directions of one Entry are reviewed independently', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await addReadingDirection(
      buriedUntil: DateTime.now().add(const Duration(days: 1)),
    );

    await pumpApp(tester);
    await tester.tap(find.byTooltip('Mulai ulasan'));
    await tester.pumpAndSettle();

    expect(find.text('猫'), findsOneWidget);
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('ねこ'), findsOneWidget);
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada kartu yang jatuh tempo.'), findsOneWidget);
    expect(find.text('Ulasan tersimpan: 2'), findsOneWidget);
  });

  testWidgets('an unanswered direction remains after restarting review', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await addReadingDirection(
      buriedUntil: DateTime.now().add(const Duration(days: 1)),
    );

    await pumpApp(tester);
    await tester.tap(find.byTooltip('Mulai ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('ねこ'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mulai ulasan'));
    await tester.pumpAndSettle();

    expect(find.text('ねこ'), findsOneWidget);
    final cards = await db.select(db.cards).get();
    final first = cards.firstWhere(
      (card) => card.promptFace == Face.kanji.name,
    );
    final second = cards.firstWhere(
      (card) => card.promptFace == Face.reading.name,
    );
    expect(first.due.isAfter(DateTime.now()), isTrue);
    expect(second.buriedUntil!.isAfter(DateTime.now()), isTrue);
  });

  testWidgets('falls back to English when the device is in English', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester);

    expect(find.text('Test deck'), findsOneWidget);
    await tester.tap(find.byTooltip('Start review'));
    await tester.pumpAndSettle();

    expect(find.text('Choose the correct meaning'), findsOneWidget);
  });

  testWidgets('falls back to English for an unsupported device language', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('ja')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester);

    expect(find.text('Test deck'), findsOneWidget);
    await tester.tap(find.byTooltip('Start review'));
    await tester.pumpAndSettle();

    expect(find.text('Choose the correct meaning'), findsOneWidget);
  });
}
