import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/features/decoy/domain/reading_mutator.dart';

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

  test('wrong on-yomi changes the vowel of a kana', () {
    expect(mutator.mutate('いぬ'), contains('あぬ'));
    expect(mutator.mutate('カタカナ'), contains('キタカナ'));
  });
}
