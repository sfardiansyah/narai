import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/features/note/application/insert_entry.dart';
import 'package:seikai/features/note/domain/card.dart';
import 'package:seikai/features/note/domain/face.dart';

import '../../../support/fake_entry_repository.dart';

void main() {
  late FakeEntryRepository entries;
  late InsertEntry insertEntry;
  final now = DateTime.utc(2026, 12, 8, 10);

  setUp(() {
    entries = FakeEntryRepository();
    insertEntry = InsertEntry(entries);
  });

  test('a dictionary word with a Reading becomes six Cards', () async {
    final result = await insertEntry(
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
        kanji: 'ねこ',
        reading: 'ねこ',
        gloss: 'kucing',
        now: now,
      );

      final saved = (result as EntryInserted).entry;
      expect(entries.cardsFor(saved.id), const [
        CardDirection(Face.kanji, Face.gloss),
        CardDirection(Face.gloss, Face.kanji),
      ]);
    },
  );

  test('spelling, Reading, and Gloss are trimmed before saving', () async {
    final result = await insertEntry(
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
    await insertEntry(kanji: '猫', reading: 'ねこ', gloss: 'kucing', now: now);

    final result = await insertEntry(
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      now: now,
    );

    expect(result, isA<DuplicateEntry>());
    expect(entries.entries, hasLength(1));
  });

  test('a blank spelling, Reading or Gloss is rejected', () async {
    await expectLater(
      insertEntry(kanji: ' ', reading: 'ねこ', gloss: 'kucing', now: now),
      throwsArgumentError,
    );
    await expectLater(
      insertEntry(kanji: '猫', reading: ' ', gloss: 'kucing', now: now),
      throwsArgumentError,
    );
    await expectLater(
      insertEntry(kanji: '猫', reading: 'ねこ', gloss: ' ', now: now),
      throwsArgumentError,
    );
    expect(entries.entries, isEmpty);
  });
}
