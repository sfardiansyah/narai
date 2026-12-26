import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/note/data/entry_repository.dart';

import 'package:narai/features/deck/domain/gloss_language.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;
  late DriftEntryRepository entries;
  late int deckId;
  final now = DateTime.utc(2026, 12, 8, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    entries = DriftEntryRepository(db);
    deckId = (await seedDeck(db)).id;
  });

  tearDown(() => db.close());

  test(
    'add stores the Entry in its Deck with every Card it was given',
    () async {
      const entry = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );

      final saved = await entries.add(
        deckId,
        entry,
        materialiseCards(entry),
        now,
      );

      expect(saved.id, greaterThan(0));
      final stored = await entries.all(deckId);
      expect(stored, hasLength(1));
      expect(stored.single.entry.kanji, '猫');
      expect(stored.single.entry.gloss, 'kucing');
      expect(stored.single.entry.glossLanguage, GlossLanguage.id);
      expect(stored.single.cards, hasLength(6));
      expect(
        stored.single.cards.map((card) => (card.promptFace, card.answerFace)),
        contains((Face.reading, Face.gloss)),
      );

      final row = await (db.select(
        db.entries,
      )..where((entry) => entry.id.equals(saved.id))).getSingle();
      expect(row.writing, 'kanji');
      expect(row.deckId, deckId);
    },
  );

  test(
    'add stores the writing type, part of speech and kanji switch',
    () async {
      const entry = Entry(
        id: 0,
        kanji: '沢山',
        reading: 'たくさん',
        gloss: 'banyak',
        glossLanguage: GlossLanguage.id,
        writingType: WritingType.kana,
        kanjiEnabled: true,
        partOfSpeech: ['n', 'adj-na'],
      );

      await entries.add(deckId, entry, materialiseCards(entry), now);

      final stored = (await entries.all(deckId)).single.entry;
      expect(stored.writingType, WritingType.kana);
      expect(stored.kanjiEnabled, isTrue);
      expect(stored.partOfSpeech, ['n', 'adj-na']);
    },
  );

  test('three manual decoys make a ready Gloss pool', () async {
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );

    final saved = await entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
      manualDecoys: const ['anjing', 'burung', 'ikan'],
    );

    final pool = await (db.select(
      db.decoyPools,
    )..where((pool) => pool.entryId.equals(saved.id))).getSingle();
    expect(pool.face, Face.gloss.name);
    expect(pool.lang, GlossLanguage.id.name);
    expect(pool.status, 'ready');
    expect(pool.source, 'manual');
    expect(jsonDecode(pool.items), ['anjing', 'burung', 'ikan']);

    final job = await (db.select(
      db.generationJobs,
    )..where((job) => job.entryId.equals(saved.id))).getSingle();
    expect(job.status, 'pending');
    expect(job.faces.split(','), containsAll(['kanji', 'reading']));
    expect(job.faces.split(','), isNot(contains('gloss')));
  });

  test('fewer than three manual decoys leave the Gloss pool pending', () async {
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );

    final saved = await entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
      manualDecoys: const ['anjing', 'anjing', 'kucing'],
    );

    final pool = await (db.select(
      db.decoyPools,
    )..where((pool) => pool.entryId.equals(saved.id))).getSingle();
    expect(pool.status, 'pending');
    expect(jsonDecode(pool.items), ['anjing']);
    final job = await (db.select(
      db.generationJobs,
    )..where((job) => job.entryId.equals(saved.id))).getSingle();
    expect(job.faces.split(','), contains('gloss'));
  });

  test(
    'findByWord compares the spelling and the Reading in its Deck',
    () async {
      const entry = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      await entries.add(deckId, entry, materialiseCards(entry), now);
      final otherDeck = (await seedDeck(db, name: 'Other')).id;

      expect((await entries.findByWord(deckId, '猫', 'ねこ'))?.gloss, 'kucing');
      expect(await entries.findByWord(deckId, '猫', 'ねこちゃん'), isNull);
      expect(await entries.findByWord(deckId, '犬', 'ねこ'), isNull);
      expect(await entries.findByWord(otherDeck, '猫', 'ねこ'), isNull);
    },
  );

  test(
    'updating a reviewed Entry keeps its Reviews and FSRS schedule',
    () async {
      const entry = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await entries.add(
        deckId,
        entry,
        materialiseCards(entry),
        now,
      );
      final card = (await (db.select(
        db.cards,
      )..where((row) => row.entryId.equals(saved.id))).get()).first;
      final due = DateTime.utc(2026, 12, 20);
      await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
        CardsCompanion(
          due: Value(due),
          stability: const Value(4.5),
          difficulty: const Value(6.5),
          reps: const Value(3),
          lapses: const Value(1),
          state: const Value('review'),
          lastReview: Value(now),
        ),
      );
      await db
          .into(db.reviewLogs)
          .insert(
            ReviewLogsCompanion.insert(
              cardId: card.id,
              grade: 'good',
              correct: true,
              chosenOption: 'kucing',
              responseMs: 800,
              reviewedAt: now,
            ),
          );

      final edited = Entry(
        id: saved.id,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing rumahan',
        glossLanguage: GlossLanguage.id,
        writingType: WritingType.kana,
        partOfSpeech: const ['n', 'adj-na'],
        exampleJa: '猫が寝る',
        exampleTr: 'kucing tidur',
      );
      final later = DateTime.utc(2026, 12, 14);
      await entries.update(deckId, edited, const [], later);

      final stored = (await entries.all(deckId)).single.entry;
      expect(stored.gloss, 'kucing rumahan');
      expect(stored.partOfSpeech, ['n', 'adj-na']);
      expect(stored.exampleJa, '猫が寝る');
      expect(stored.exampleTr, 'kucing tidur');

      final kept = await (db.select(
        db.cards,
      )..where((row) => row.id.equals(card.id))).getSingle();
      expect(kept.due.toUtc(), due);
      expect(kept.stability, 4.5);
      expect(kept.difficulty, 6.5);
      expect(kept.reps, 3);
      expect(kept.lapses, 1);
      expect(kept.state, 'review');
      expect(await db.select(db.reviewLogs).get(), hasLength(1));
    },
  );

  test('removing a direction drops only its unreviewed Cards', () async {
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
    );
    final edited = Entry(
      id: saved.id,
      kanji: entry.kanji,
      reading: entry.reading,
      gloss: entry.gloss,
      glossLanguage: GlossLanguage.id,
      writingType: WritingType.kana,
    );
    await entries.update(deckId, edited, materialiseCards(edited), now);

    expect((await entries.all(deckId)).single.cards, hasLength(2));
  });

  test('only an unusable pool surfaces a failed upgrade job', () async {
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
    );
    await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: saved.id,
            face: Face.gloss.name,
            lang: const Value('id'),
            items: jsonEncode(['anjing', 'burung', 'ikan']),
            status: const Value('ready'),
            source: const Value('fallback'),
            updatedAt: now,
          ),
        );
    final job = await (db.select(
      db.generationJobs,
    )..where((job) => job.entryId.equals(saved.id))).getSingle();
    await (db.update(
      db.generationJobs,
    )..where((row) => row.id.equals(job.id))).write(
      const GenerationJobsCompanion(
        faces: Value('gloss'),
        status: Value('failed'),
      ),
    );

    expect((await entries.all(deckId)).single.failedPools, isEmpty);

    await db
        .update(db.decoyPools)
        .write(const DecoyPoolsCompanion(status: Value('pending')));
    expect((await entries.all(deckId)).single.failedPools, {Face.gloss});
  });

  test('all only lists Entries of the requested Deck', () async {
    const cat = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    const dog = Entry(
      id: 0,
      kanji: '犬',
      reading: 'いぬ',
      gloss: 'dog',
      glossLanguage: GlossLanguage.en,
    );
    final otherDeck = (await seedDeck(
      db,
      name: 'Other',
      language: GlossLanguage.en,
    )).id;
    await entries.add(deckId, cat, materialiseCards(cat), now);
    await entries.add(otherDeck, dog, materialiseCards(dog), now);

    final stored = await entries.all(deckId);
    final other = await entries.all(otherDeck);

    expect(stored, hasLength(1));
    expect(stored.single.entry.kanji, '猫');
    expect(stored.single.entry.glossLanguage, GlossLanguage.id);
    expect(other.single.entry.glossLanguage, GlossLanguage.en);
  });
}
