import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/core/di/providers.dart';
import 'package:seikai/core/router/app.dart';
import 'package:seikai/features/deck/data/deck_repository.dart';
import 'package:seikai/features/deck/domain/deck.dart';
import 'package:seikai/features/dictionary/domain/dictionary.dart';
import 'package:seikai/features/note/data/entry_repository.dart';
import 'package:seikai/features/note/domain/card.dart';
import 'package:seikai/features/note/domain/entry.dart';
import 'package:seikai/features/note/domain/face.dart';
import 'package:seikai/features/review/data/review_repository.dart';
import 'package:seikai/features/review/data/study_repository.dart';
import 'package:seikai/features/settings/data/settings_repository.dart';
import 'package:seikai/features/settings/domain/settings.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await _seedReview(db);
    await DriftSettingsRepository(db).save(const AppSettings(roundSize: 1));
  });

  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          readingSourceProvider.overrideWithValue(const _EmptyReadingSource()),
        ],
        child: const SeikaiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();
  }

  testWidgets('runs a review Round and keeps the answer', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('猫'), findsOneWidget);
    expect(find.text('Choose the correct meaning'), findsOneWidget);

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Round 1'), findsOneWidget);
    expect(find.text('1 of 1 correct'), findsOneWidget);
    expect(find.text('Reviews saved: 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('review.done')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('deck.startReview')), findsOneWidget);

    final log = (await db.select(db.reviewLogs).get()).single;
    expect(log.correct, isTrue);
    expect(log.sessionId, isNotNull);
    expect(log.roundNo, 1);
  });

  testWidgets('undo removes the saved Review', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('Correct'), findsNothing);
    expect(await db.select(db.reviewLogs).get(), isEmpty);
  });
}

/// One due kanji→gloss Card with a ready gloss pool; the other directions are
/// scheduled for later so the UI test always sees 猫 and kucing.
Future<void> _seedReview(AppDatabase db) async {
  final now = DateTime.now();
  final deck = await DriftDeckRepository(db)
      .create(name: 'Test deck', language: GlossLanguage.id, now: now);
  const entry = Entry(
    id: 0,
    kanji: '猫',
    reading: 'ねこ',
    gloss: 'kucing',
    glossLanguage: GlossLanguage.id,
  );
  final saved = await DriftEntryRepository(db)
      .add(deck.id, entry, materialiseCards(entry), now);

  for (final face in Face.values) {
    await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: saved.id,
            face: face.name,
            lang: Value(face == Face.gloss ? GlossLanguage.id.name : ''),
            items: jsonEncode(_decoys(face)),
            status: const Value('ready'),
            source: const Value('test'),
            updatedAt: now,
          ),
        );
  }

  final cards = await (db.select(
    db.cards,
  )..where((card) => card.entryId.equals(saved.id))).get();
  for (final card in cards) {
    final isTarget =
        card.promptFace == Face.kanji.name &&
        card.answerFace == Face.gloss.name;
    await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
      CardsCompanion(
        due: Value(
          isTarget
              ? now.subtract(const Duration(hours: 1))
              : now.add(const Duration(days: 1)),
        ),
      ),
    );
  }
}

List<String> _decoys(Face face) => switch (face) {
  Face.kanji => const ['犬', '鳥', '魚'],
  Face.reading => const ['いぬ', 'とり', 'さかな'],
  Face.gloss => const ['anjing', 'burung', 'ikan'],
};

class _EmptyReadingSource implements ReadingSource {
  const _EmptyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}
