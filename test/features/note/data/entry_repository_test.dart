import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/features/note/domain/card.dart';
import 'package:seikai/features/note/domain/entry.dart';
import 'package:seikai/features/note/domain/face.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/features/note/data/entry_repository.dart';

import 'package:seikai/features/deck/domain/gloss_language.dart';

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

  test('a failed upgrade job surfaces a ready fallback pool', () async {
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

    final stored = (await entries.all(deckId)).single;
    expect(stored.failedPools, {Face.gloss});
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
