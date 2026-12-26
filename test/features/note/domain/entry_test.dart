import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/note/domain/entry.dart';

void main() {
  test('the writing type is guessed from the spelling script', () {
    expect(writingTypeFor('猫'), WritingType.kanji);
    expect(writingTypeFor('ねこ'), WritingType.kana);
    expect(writingTypeFor('コーヒー'), WritingType.katakana);
  });

  test('a search matches part of any Face, ignoring case and kana script', () {
    const entry = Entry(
      id: 1,
      kanji: '子猫',
      reading: 'こねこ',
      gloss: 'Anak kucing',
      glossLanguage: GlossLanguage.id,
    );

    for (final query in ['猫', 'ねこ', 'ネコ', ' KUCING ', '', '  ']) {
      expect(entry.matches(query), isTrue, reason: '"$query"');
    }
    expect(entry.matches('犬'), isFalse);

    const loanword = Entry(
      id: 2,
      kanji: 'コーヒー',
      reading: '',
      gloss: 'kopi',
      glossLanguage: GlossLanguage.id,
    );
    expect(loanword.matches('こーひ'), isTrue);
  });
}
