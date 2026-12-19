import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/features/deck/data/deck_repository.dart';
import 'package:seikai/features/note/data/entry_repository.dart';
import 'package:seikai/features/review/data/review_repository.dart';
import 'package:seikai/features/review/data/study_repository.dart';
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

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
        ],
        child: const SeikaiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();
  }

  testWidgets('reviews the due Card and keeps the Review after restart', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('猫'), findsOneWidget);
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

    expect(find.text('Sesi: 1 dari 1 benar'), findsOneWidget);
    expect(find.text('Ulasan tersimpan: 1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada kartu yang jatuh tempo.'), findsOneWidget);
    expect(find.text('Ulasan tersimpan: 1'), findsOneWidget);
  });

  testWidgets('falls back to English when the device is in English', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await pumpApp(tester);

    expect(find.text('Test deck'), findsOneWidget);
    await tester.tap(find.byKey(const Key('deck.startReview')));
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
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('Choose the correct meaning'), findsOneWidget);
  });
}
