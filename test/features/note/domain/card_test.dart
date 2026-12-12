import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/features/note/domain/card.dart';
import 'package:seikai/features/note/domain/entry.dart';
import 'package:seikai/features/note/domain/face.dart';
import 'package:seikai/features/deck/domain/gloss_language.dart';

void main() {
  test('an Entry with a Reading materialises six Cards in both directions', () {
    const entry = Entry(
      id: 1,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );

    expect(materialiseCards(entry), const [
      CardDirection(Face.kanji, Face.reading),
      CardDirection(Face.kanji, Face.gloss),
      CardDirection(Face.reading, Face.kanji),
      CardDirection(Face.reading, Face.gloss),
      CardDirection(Face.gloss, Face.kanji),
      CardDirection(Face.gloss, Face.reading),
    ]);
  });

  test(
    'an Entry without a Reading materialises only the two Cards it can answer',
    () {
      const entry = Entry(
        id: 1,
        kanji: 'ねこ',
        reading: '',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );

      expect(materialiseCards(entry), const [
        CardDirection(Face.kanji, Face.gloss),
        CardDirection(Face.gloss, Face.kanji),
      ]);
    },
  );

  test('a kana-only word whose Reading equals its spelling has two Cards', () {
    const entry = Entry(
      id: 1,
      kanji: 'する',
      reading: 'する',
      gloss: 'melakukan',
      glossLanguage: GlossLanguage.id,
      writingType: WritingType.kana,
    );

    expect(materialiseCards(entry), const [
      CardDirection(Face.reading, Face.gloss),
      CardDirection(Face.gloss, Face.reading),
    ]);
  });

  test('a usually-kana word with a kanji form gets two Cards by default', () {
    const entry = Entry(
      id: 1,
      kanji: '沢山',
      reading: 'たくさん',
      gloss: 'banyak',
      glossLanguage: GlossLanguage.id,
      writingType: WritingType.kana,
    );

    expect(materialiseCards(entry), const [
      CardDirection(Face.reading, Face.gloss),
      CardDirection(Face.gloss, Face.reading),
    ]);
  });

  test('a usually-kana word can turn on its kanji directions', () {
    const entry = Entry(
      id: 1,
      kanji: '沢山',
      reading: 'たくさん',
      gloss: 'banyak',
      glossLanguage: GlossLanguage.id,
      writingType: WritingType.kana,
      kanjiEnabled: true,
    );

    expect(materialiseCards(entry), hasLength(6));
  });

  test('a katakana word studies its Reading, not a kanji face', () {
    const entry = Entry(
      id: 1,
      kanji: 'コーヒー',
      reading: 'こーひー',
      gloss: 'kopi',
      glossLanguage: GlossLanguage.id,
      writingType: WritingType.katakana,
    );

    expect(materialiseCards(entry), const [
      CardDirection(Face.reading, Face.gloss),
      CardDirection(Face.gloss, Face.reading),
    ]);
  });
}
