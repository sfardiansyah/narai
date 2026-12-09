import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/features/note/domain/entry.dart';

void main() {
  test('the writing type is guessed from the spelling script', () {
    expect(writingTypeFor('猫'), WritingType.kanji);
    expect(writingTypeFor('ねこ'), WritingType.kana);
    expect(writingTypeFor('コーヒー'), WritingType.katakana);
  });
}
