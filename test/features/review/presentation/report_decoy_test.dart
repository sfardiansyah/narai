import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/core/di/providers.dart';
import 'package:seikai/core/router/app.dart';
import 'package:seikai/features/decoy/data/decoy_repository.dart';
import 'package:seikai/features/decoy/domain/decoy_pool.dart';
import 'package:seikai/features/deck/data/deck_repository.dart';
import 'package:seikai/features/deck/domain/gloss_language.dart';
import 'package:seikai/features/dictionary/domain/dictionary.dart';
import 'package:seikai/features/note/data/entry_repository.dart';
import 'package:seikai/features/note/domain/card.dart';
import 'package:seikai/features/note/domain/entry.dart';
import 'package:seikai/features/note/domain/face.dart';
import 'package:seikai/features/review/data/review_repository.dart';
import 'package:seikai/features/review/data/study_repository.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;
  late DriftDecoyRepository decoys;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    decoys = DriftDecoyRepository(db);
  });

  tearDown(() => db.close());

  testWidgets('reporting a bad Decoy removes it and refills the pool', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final deck = await seedReviewableEntry(db);
    final entries = DriftEntryRepository(db);
    await entries.add(
      deck.id,
      const Entry(
        id: 0,
        kanji: '馬',
        reading: 'うま',
        gloss: 'kuda',
        glossLanguage: GlossLanguage.id,
      ),
      materialiseCards(
        const Entry(
          id: 0,
          kanji: '馬',
          reading: 'うま',
          gloss: 'kuda',
          glossLanguage: GlossLanguage.id,
        ),
      ),
      DateTime.now(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(entries),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          decoyRepositoryProvider.overrideWithValue(decoys),
          readingSourceProvider.overrideWithValue(const _EmptyReadingSource()),
        ],
        child: const SeikaiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    // Unanswered options must look identical, or the missing report button
    // gives the correct answer away.
    expect(find.byTooltip('Laporkan pengecoh yang buruk'), findsNothing);

    await tester.tap(find.text('anjing'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Laporkan pengecoh yang buruk'), findsWidgets);

    await tester.tap(find.byTooltip('Laporkan pengecoh yang buruk').first);
    await tester.pumpAndSettle();

    final report = (await db.select(db.decoyReports).get()).single;
    final cat = await (db.select(
      db.entries,
    )..where((entry) => entry.kanji.equals('猫'))).getSingle();
    final pool = (await decoys.poolFor(cat.id, Face.gloss))!;
    expect(pool.status, DecoyPoolStatus.ready);
    expect(pool.decoys, hasLength(3));
    expect(pool.decoys, isNot(contains(report.item)));
    expect(
      find.text('Pengecoh dihapus dan kumpulan diisi ulang.'),
      findsOneWidget,
    );
  });
}

class _EmptyReadingSource implements ReadingSource {
  const _EmptyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}
