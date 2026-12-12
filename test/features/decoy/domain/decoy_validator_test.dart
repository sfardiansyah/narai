import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/features/decoy/domain/decoy_validator.dart';
import 'package:seikai/features/note/domain/face.dart';

void main() {
  const validator = DecoyValidator();

  test('keeps three normalized, de-duplicated candidates in order', () {
    final valid = validator.valid(
      face: Face.gloss,
      answer: 'kucing',
      candidates: const ['Anjing', 'anjing', ' Burung ', 'Ikan'],
    );

    expect(valid, ['Anjing', 'Burung', 'Ikan']);
  });

  test('drops the answer and a forbidden homophone', () {
    final valid = validator.valid(
      face: Face.kanji,
      answer: '猫',
      candidates: const ['猫', '描', '苗', '猶'],
      forbidden: const ['苗'],
    );

    expect(valid, ['描', '猶']);
  });

  test('a Reading Decoy must be kana of a comparable length', () {
    final valid = validator.valid(
      face: Face.reading,
      answer: 'ねこ',
      candidates: const ['猫', 'ねこだよ', 'ねご', 'ねか'],
    );

    expect(valid, ['ねご', 'ねか']);
  });

  test('a Gloss Decoy keeps the script and length band', () {
    final valid = validator.valid(
      face: Face.gloss,
      answer: 'kucing',
      candidates: const [
        '猫',
        'anjing',
        'kucing peliharaan',
        ' sangat panjang sekali melebihi batas',
      ],
    );

    expect(valid, ['anjing']);
  });

  test('character-bigram overlap rejects an alternative answer', () {
    final valid = validator.valid(
      face: Face.gloss,
      answer: 'kucing',
      candidates: const ['kucingan', 'kucing rumahan', 'anjing'],
    );

    expect(valid, ['anjing']);
  });

  test('a kanji Decoy keeps okurigana but not Latin script', () {
    final valid = validator.valid(
      face: Face.kanji,
      answer: '食べる',
      candidates: const ['倉べる', 'taberu', '養べる', '飲べる'],
    );

    expect(valid, ['倉べる', '養べる', '飲べる']);
  });
}
