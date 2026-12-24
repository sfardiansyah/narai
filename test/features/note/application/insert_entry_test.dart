import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/note/application/insert_entry.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';

import '../../../support/fake_entry_repository.dart';

void main() {
  late FakeEntryRepository entries;
  late InsertEntry insertEntry;
  late Deck deck;
  final now = DateTime.utc(2026, 12, 8, 10);

  setUp(() {
    entries = FakeEntryRepository();
    insertEntry = InsertEntry(entries);
    deck = Deck(
      id: 1,
      name: 'Test deck',
      language: GlossLanguage.en,
      enabledDirections: allCardDirections.toSet(),
      createdAt: now,
    );
  });

  test('a dictionary word with a Reading becomes six Cards', () async {
    final result = await insertEntry(
      deck: deck,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      now: now,
    );

    final saved = (result as EntryInserted).entry;
    expect(saved.kanji, '猫');
    expect(saved.reading, 'ねこ');
    expect(saved.gloss, 'kucing');
    expect(entries.cardsFor(saved.id), hasLength(6));
    expect(
      entries.cardsFor(saved.id),
      contains(const CardDirection(Face.reading, Face.gloss)),
    );
  });

  test(
    'a kana word whose Reading equals its spelling becomes two Cards',
    () async {
      final result = await insertEntry(
        deck: deck,
        kanji: 'ねこ',
        reading: 'ねこ',
        gloss: 'kucing',
        now: now,
      );

      final saved = (result as EntryInserted).entry;
      expect(entries.cardsFor(saved.id), const [
        CardDirection(Face.reading, Face.gloss),
        CardDirection(Face.gloss, Face.reading),
      ]);
    },
  );

  test('spelling, Reading, and Gloss are trimmed before saving', () async {
    final result = await insertEntry(
      deck: deck,
      kanji: '  猫 ',
      reading: ' ねこ ',
      gloss: ' kucing ',
      now: now,
    );

    final saved = (result as EntryInserted).entry;
    expect(saved.kanji, '猫');
    expect(saved.reading, 'ねこ');
    expect(saved.gloss, 'kucing');
  });

  test('an Entry already in the deck is reported as a duplicate', () async {
    await insertEntry(
      deck: deck,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      now: now,
    );

    final result = await insertEntry(
      deck: deck,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      now: now,
    );

    expect(result, isA<DuplicateEntry>());
    expect(entries.entries, hasLength(1));
  });

  test(
    'the same spelling with a different Reading is not a duplicate',
    () async {
      await insertEntry(
        deck: deck,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        now: now,
      );

      final result = await insertEntry(
        deck: deck,
        kanji: '猫',
        reading: 'ねこちゃん',
        gloss: 'kucing',
        now: now,
      );

      expect(result, isA<EntryInserted>());
      expect(entries.entries, hasLength(2));
    },
  );

  test(
    'a usually-kana word gets two Cards until kanji directions are on',
    () async {
      final two = await insertEntry(
        deck: deck,
        kanji: '沢山',
        reading: 'たくさん',
        gloss: 'banyak',
        now: now,
        writingType: WritingType.kana,
      );
      final six = await insertEntry(
        deck: deck,
        kanji: '大丈夫',
        reading: 'だいじょうぶ',
        gloss: 'baik-baik saja',
        now: now,
        writingType: WritingType.kana,
        kanjiEnabled: true,
      );

      expect(entries.cardsFor((two as EntryInserted).entry.id), hasLength(2));
      expect(entries.cardsFor((six as EntryInserted).entry.id), hasLength(6));
    },
  );

  test('the save hook receives the stored Entry and its directions', () async {
    Entry? saved;
    int? savedDeck;
    List<CardDirection>? savedDirections;
    insertEntry = InsertEntry(
      entries,
      onSaved: (entry, deckId, directions, now) async {
        saved = entry;
        savedDeck = deckId;
        savedDirections = directions;
      },
    );

    final result = await insertEntry(
      deck: deck,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      now: now,
    );

    expect(saved?.id, (result as EntryInserted).entry.id);
    expect(savedDeck, deck.id);
    expect(savedDirections, hasLength(6));
    expect(
      savedDirections,
      contains(const CardDirection(Face.reading, Face.gloss)),
    );
  });

  test('part of speech and manual decoys reach the Entry repository', () async {
    final result = await insertEntry(
      deck: deck,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      now: now,
      partOfSpeech: const ['n'],
      manualDecoys: const ['anjing', 'burung', 'ikan'],
    );

    final saved = (result as EntryInserted).entry;
    expect(saved.partOfSpeech, ['n']);
    expect(entries.decoys[saved.id], ['anjing', 'burung', 'ikan']);
  });

  test('a rejected manual decoy stops the save', () async {
    final result = await insertEntry(
      deck: deck,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      now: now,
      manualDecoys: const ['anjing', 'kucingan', 'ikan'],
    );

    expect((result as RejectedDecoys).decoys, ['kucingan']);
    expect(entries.entries, isEmpty);
  });

  test('example sentence and translation reach the Entry trimmed', () async {
    final result = await insertEntry(
      deck: deck,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      now: now,
      exampleJa: ' 猫が寝る ',
      exampleTr: ' kucing tidur ',
    );

    final saved = (result as EntryInserted).entry;
    expect(saved.exampleJa, '猫が寝る');
    expect(saved.exampleTr, 'kucing tidur');
  });

  test('a hand-typed word records its script-guessed writing type', () async {
    final result = await insertEntry(
      deck: deck,
      kanji: 'コーヒー',
      reading: 'こーひー',
      gloss: 'kopi',
      now: now,
    );

    final saved = (result as EntryInserted).entry;
    expect(saved.writingType, WritingType.katakana);
    expect(entries.cardsFor(saved.id), hasLength(2));
  });

  test('the same spelling can be added in another Deck', () async {
    await insertEntry(
      deck: deck,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      now: now,
    );
    final other = Deck(
      id: 2,
      name: 'English deck',
      language: GlossLanguage.en,
      enabledDirections: allCardDirections.toSet(),
      createdAt: now,
    );

    final result = await insertEntry(
      deck: other,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'cat',
      now: now,
    );

    expect(result, isA<EntryInserted>());
    expect(entries.deckIds.values, containsAll([deck.id, other.id]));
  });

  test('only the Deck\'s enabled directions become Cards', () async {
    final limited = Deck(
      id: 3,
      name: 'Limited deck',
      language: GlossLanguage.id,
      enabledDirections: {const CardDirection(Face.kanji, Face.gloss)},
      createdAt: now,
    );

    final result = await insertEntry(
      deck: limited,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      now: now,
    );

    final saved = (result as EntryInserted).entry;
    expect(entries.cardsFor(saved.id), const [
      CardDirection(Face.kanji, Face.gloss),
    ]);
  });

  test('a blank spelling, Reading or Gloss is rejected', () async {
    await expectLater(
      insertEntry(
        deck: deck,
        kanji: ' ',
        reading: 'ねこ',
        gloss: 'kucing',
        now: now,
      ),
      throwsArgumentError,
    );
    await expectLater(
      insertEntry(
        deck: deck,
        kanji: '猫',
        reading: ' ',
        gloss: 'kucing',
        now: now,
      ),
      throwsArgumentError,
    );
    await expectLater(
      insertEntry(deck: deck, kanji: '猫', reading: 'ねこ', gloss: ' ', now: now),
      throwsArgumentError,
    );
    expect(entries.entries, isEmpty);
  });
}
