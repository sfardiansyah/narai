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
    'findByKanji finds the stored spelling in its Deck and ignores others',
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

      expect((await entries.findByKanji(deckId, '猫'))?.gloss, 'kucing');
      expect(await entries.findByKanji(deckId, '犬'), isNull);
      expect(await entries.findByKanji(otherDeck, '猫'), isNull);
    },
  );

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
