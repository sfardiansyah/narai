import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/note/application/edit_entry.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';

import '../../../support/fake_entry_repository.dart';

void main() {
  late FakeEntryRepository entries;
  late Deck deck;
  final now = DateTime.utc(2026, 12, 13, 10);

  setUp(() async {
    entries = FakeEntryRepository();
    deck = Deck(
      id: 1,
      name: 'Test deck',
      language: GlossLanguage.id,
      enabledDirections: allCardDirections.toSet(),
      createdAt: now,
    );
  });

  Future<Entry> addCat() => entries.add(
    deck.id,
    const Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
      partOfSpeech: ['n'],
    ),
    const [],
    now,
  );

  test(
    'editing every field keeps the Entry id and updates the repository',
    () async {
      final original = await addCat();
      Entry? changedEntry;

      final result =
          await EditEntry(
            entries,
            onEdited: (original, updated, deckId, changedFaces, at) async {
              changedEntry = updated;
            },
          )(
            deck: deck,
            original: original,
            kanji: ' 犬 ',
            reading: ' いぬ ',
            gloss: ' anjing ',
            now: now,
            writingType: WritingType.kana,
            kanjiEnabled: true,
            partOfSpeech: const ['n', 'adj-na'],
            exampleJa: ' 犬が走る ',
            exampleTr: ' anjing berlari ',
          );

      final saved = (result as EntryEdited).entry;
      expect(saved.id, original.id);
      expect(saved.kanji, '犬');
      expect(saved.reading, 'いぬ');
      expect(saved.gloss, 'anjing');
      expect(saved.writingType, WritingType.kana);
      expect(saved.kanjiEnabled, isTrue);
      expect(saved.partOfSpeech, ['n', 'adj-na']);
      expect(saved.exampleJa, '犬が走る');
      expect(saved.exampleTr, 'anjing berlari');
      expect(changedEntry?.kanji, '犬');
    },
  );

  test('a Gloss-only edit reports only the meaning face as changed', () async {
    final original = await addCat();
    Set<Face>? changed;

    await EditEntry(
      entries,
      onEdited: (original, updated, deckId, changedFaces, at) async {
        changed = changedFaces;
      },
    )(
      deck: deck,
      original: original,
      kanji: original.kanji,
      reading: original.reading,
      gloss: 'kucing rumahan',
      now: now,
    );

    expect(changed, {Face.gloss});
  });

  test('a Reading edit marks every affected answer face as changed', () async {
    final original = await addCat();
    Set<Face>? changed;

    await EditEntry(
      entries,
      onEdited: (original, updated, deckId, changedFaces, at) async {
        changed = changedFaces;
      },
    )(
      deck: deck,
      original: original,
      kanji: original.kanji,
      reading: 'ねこちゃん',
      gloss: original.gloss,
      now: now,
    );

    expect(changed, {Face.kanji, Face.reading, Face.gloss});
  });

  test('a kanji edit marks every affected answer face as changed', () async {
    final original = await addCat();
    Set<Face>? changed;

    await EditEntry(
      entries,
      onEdited: (original, updated, deckId, changedFaces, at) async {
        changed = changedFaces;
      },
    )(
      deck: deck,
      original: original,
      kanji: '犬',
      reading: original.reading,
      gloss: original.gloss,
      now: now,
    );

    expect(changed, {Face.kanji, Face.reading, Face.gloss});
  });

  test('an edit that collides with another Entry is rejected', () async {
    final original = await addCat();
    await entries.add(
      deck.id,
      const Entry(
        id: 0,
        kanji: '犬',
        reading: 'いぬ',
        gloss: 'anjing',
        glossLanguage: GlossLanguage.id,
      ),
      const [],
      now,
    );

    final result = await EditEntry(entries)(
      deck: deck,
      original: original,
      kanji: '犬',
      reading: 'いぬ',
      gloss: 'anjing',
      now: now,
    );

    expect(result, isA<DuplicateEditedEntry>());
    expect(entries.entries, hasLength(2));
  });
}
