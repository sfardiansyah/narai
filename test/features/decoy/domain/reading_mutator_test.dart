import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/decoy/domain/reading_mutator.dart';

void main() {
  const mutator = ReadingMutator();

  test('mutations are deterministic and never include the correct Reading', () {
    final first = mutator.mutate('ねこ');
    final second = mutator.mutate('ねこ');

    expect(first, second);
    expect(first, isNotEmpty);
    expect(first, isNot(contains('ねこ')));
    expect(first, contains('ねご'));
  });

  test('long and short vowels, small っ and katakana look-alikes mutate', () {
    expect(mutator.mutate('がっこう'), contains('がこう'));
    expect(mutator.mutate('コーヒー'), contains('コーヒ'));
    expect(mutator.mutate('シソ'), containsAll(['ツソ', 'シン']));
  });

  test('katakana readings insert ッ and never mix in hiragana', () {
    expect(mutator.mutate('パン'), contains('ッパン'));
    expect(mutator.mutate('シソ'), contains('ッシソ'));
    expect(mutator.mutate('アニメ'), containsAll(['アッニメ', 'アニッメ']));
    for (final word in ['パン', 'シソ', 'アニメ']) {
      expect(
        mutator
            .mutate(word)
            .where((value) => RegExp(r'[\u3040-\u309f]').hasMatch(value)),
        isEmpty,
        reason: word,
      );
    }
  });

  test('wrong on-yomi changes the vowel of a kana', () {
    expect(mutator.mutate('いぬ'), contains('あぬ'));
    expect(mutator.mutate('カタカナ'), contains('キタカナ'));
  });

  test('わ mutates to look-alikes and never to を', () {
    expect(mutator.mutate('わん'), containsAll(['れん', 'ねん']));
    expect(mutator.mutate('ワイン'), containsAll(['ウイン', 'クイン']));
    for (final word in ['わん', 'わかる', 'ほん', 'ワイン']) {
      expect(
        mutator.mutate(word).where((value) => value.contains(RegExp('[をヲ]'))),
        isEmpty,
        reason: word,
      );
    }
  });
}
