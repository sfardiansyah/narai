import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/decoy/domain/decoy_pool.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;
  late DriftEntryRepository entries;
  late DriftDeckRepository decks;
  late DriftDecoyRepository decoys;
  final now = DateTime.utc(2026, 12, 8, 10);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    entries = DriftEntryRepository(db);
    decks = DriftDeckRepository(db);
    decoys = DriftDecoyRepository(db);
  });

  tearDown(() => db.close());

  /// An Entry with a row in every table that belongs to it.
  Future<Entry> addFull(Deck deck, String kanji) async {
    final entry = Entry(
      id: 0,
      kanji: kanji,
      reading: 'よみ',
      gloss: 'arti',
      glossLanguage: deck.language,
    );
    final saved = await entries.add(
      deck.id,
      entry,
      materialiseCards(entry),
      now,
      manualDecoys: const ['anjing', 'burung', 'ikan'],
    );
    final pool = (await decoys.poolFor(saved.id, Face.gloss))!;
    await decoys.report(pool.id, 'anjing', now);
    final card = (await (db.select(
      db.cards,
    )..where((card) => card.entryId.equals(saved.id))).get()).first;
    await db
        .into(db.reviewLogs)
        .insert(
          ReviewLogsCompanion.insert(
            cardId: card.id,
            grade: 'good',
            correct: true,
            chosenOption: 'arti',
            responseMs: 900,
            reviewedAt: now,
          ),
        );
    return saved;
  }

  Future<List<int>> counts() async => [
    for (final table in const [
      'decks',
      'entries',
      'cards',
      'decoy_pools',
      'decoy_reports',
      'generation_jobs',
      'review_logs',
    ])
      (await db.customSelect('SELECT count(*) AS n FROM $table').getSingle())
          .read<int>('n'),
  ];

  test('deleting an Entry removes its rows and no other', () async {
    final deck = await seedDeck(db);
    final kept = await addFull(deck, '犬');
    final before = await counts();
    final gone = await addFull(deck, '猫');
    await db
        .into(db.decoyCache)
        .insert(
          DecoyCacheCompanion.insert(
            word: '猫',
            reading: 'よみ',
            lang: 'id',
            payload: '{}',
          ),
        );

    await entries.delete(gone.id);

    expect(await counts(), before);
    expect((await entries.all(deck.id)).single.entry.id, kept.id);
    expect(await db.select(db.decoyCache).get(), hasLength(1));
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('deleting a Deck removes its Entries and keeps other Decks', () async {
    final kept = await seedDeck(db, name: 'Kept');
    await addFull(kept, '犬');
    final before = await counts();
    final gone = await seedDeck(db, name: 'Gone');
    await addFull(gone, '猫');
    await addFull(gone, '鳥');

    await decks.delete(gone.id);

    expect(await counts(), before);
    expect((await decks.all(now)).single.deck.name, 'Kept');
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('a failed delete removes nothing', () async {
    final deck = await seedDeck(db);
    await addFull(deck, '猫');
    final before = await counts();
    await db.customStatement(
      'CREATE TRIGGER block BEFORE DELETE ON decks '
      "BEGIN SELECT RAISE(ABORT, 'blocked'); END",
    );

    await expectLater(decks.delete(deck.id), throwsA(anything));
    expect(await counts(), before);
  });

  test('late background work saves nothing for a deleted Entry', () async {
    final deck = await seedDeck(db);
    final entry = await addFull(deck, '猫');
    await decks.delete(deck.id);

    final saved = await decoys.savePool(
      entryId: entry.id,
      answerFace: Face.reading,
      lang: '',
      decoys: const [],
      status: DecoyPoolStatus.failed,
      source: DecoySources.deterministic,
      promptVersion: '',
      now: now,
    );
    await decoys.enqueueJob(entry.id, const [Face.reading]);

    expect(saved, isFalse);
    expect(await decoys.entriesInDeck(deck.id), isEmpty);
    expect(await counts(), everyElement(0));
  });
}
