import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/decoy/domain/kanji_decoy_composer.dart';

void main() {
  test('finds kanji positions and leaves kana and iteration marks alone', () {
    expect(kanjiPositions('取り戻す'), [0, 2]);
    expect(kanjiPositions('時々'), [0]);
    expect(kanjiPositions('人人'), [0, 1]);
    expect(kanjiPositions('T字'), [1]);
    expect(kanjiPositions('コーヒー'), isEmpty);
  });

  test(
    'merges per-position alternatives from the LLM then local spellings',
    () {
      final leading = const [
        ['太', '太', '大'],
        ['字'],
      ];
      final merged = mergeKanjiAlternatives(
        '大学',
        leading: leading,
        spellings: const ['太覚', '犬学', 'コーヒー'],
      );

      expect(merged, [
        ['太', '犬'],
        ['字', '覚'],
      ]);
      expect(kanjiLlmCounts('大学', merged, leading), [1, 1]);
    },
  );

  test('keeps repeated kanji alternatives in their own positions', () {
    expect(
      mergeKanjiAlternatives(
        '人人',
        leading: const [
          ['入'],
          ['八'],
        ],
      ),
      [
        ['入'],
        ['八'],
      ],
    );
  });

  test('composes full spellings without changing kana', () {
    final candidates = composeKanjiCandidates('取り戻す', const [
      ['耳', '最'],
      ['戾'],
    ]);

    expect(candidates, containsAll(['耳り戻す', '最り戻す', '取り戾す', '耳り戾す']));
    expect(candidates, everyElement(hasLength(4)));
  });

  test('selects balanced decoys that cover every kanji position', () {
    final selected = selectKanjiDecoys('大学生活', const [
      '太学生活',
      '大宇生活',
      '大学性活',
      '大学生舌',
      '太学性活',
    ]);

    expect(selected, ['大宇生活', '大学生舌', '太学性活']);
  });

  test('prefers LLM alternatives over local supplements on a score tie', () {
    final selected = selectKanjiDecoys(
      '大学',
      const ['太学', '犬学', '大宇', '大字', '大覚'],
      alternatives: const [
        ['太', '犬'],
        ['宇', '字', '覚'],
      ],
      llmCounts: const [1, 2],
    );

    expect(selected, ['太学', '大宇', '大字']);
  });

  test('cross-slot pair candidates can rescue coverage', () {
    final candidates = composeKanjiCandidates('大学生活', const [
      ['太'],
      ['宇'],
      ['性'],
      ['括'],
    ]);
    expect(candidates, contains('太宇生活'));

    final withoutSlotPair = [
      for (final candidate in candidates)
        if (candidate != '太学生括') candidate,
    ];
    final selected = selectKanjiDecoys('大学生活', withoutSlotPair);
    expect(selected, hasLength(3));
    final changed = {
      for (final decoy in selected)
        for (var index = 0; index < 4; index++)
          if (decoy[index] != '大学生活'[index]) index,
    };
    expect(changed, {0, 1, 2, 3});
  });

  test('rejects a selection that cannot cover every kanji position', () {
    expect(selectKanjiDecoys('大学生活', const ['太学生活', '大宇生活', '大学性活']), isEmpty);
    expect(selectKanjiDecoys('大学生活', const ['太学生活', '大宇生活']), isEmpty);
  });
}
