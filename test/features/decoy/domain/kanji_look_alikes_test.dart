import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/decoy/domain/decoy_validator.dart';
import 'package:narai/features/decoy/domain/kanji_look_alikes.dart';
import 'package:narai/features/note/domain/face.dart';

void main() {
  const validator = DecoyValidator();

  test('the table has no self-mappings, duplicates, or invalid variants', () {
    for (final entry in kanjiLookAlikes.entries) {
      final key = entry.key;
      expect(key.length, 1, reason: '$key must be one character');
      expect(entry.value, isNot(contains(key)), reason: '$key maps to itself');
      expect(
        entry.value.toSet().length,
        entry.value.length,
        reason: '$key has duplicate variants',
      );
      final valid = validator.valid(
        face: Face.kanji,
        answer: key,
        candidates: entry.value,
        limit: entry.value.length,
      );
      expect(valid, entry.value, reason: '$key has a non-kanji variant');
    }
  });

  test('every supported single-kanji key produces three valid candidates', () {
    final short = <String>[];
    for (final entry in kanjiLookAlikes.entries) {
      final count = validator
          .valid(
            face: Face.kanji,
            answer: entry.key,
            candidates: entry.value,
            limit: entry.value.length,
          )
          .length;
      if (count < 3) short.add('${entry.key}: $count');
    }

    expect(short, isEmpty, reason: 'keys with fewer than three candidates');
  });
}
