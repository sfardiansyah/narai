import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/decoy/data/ruri/embedding_math.dart';

void main() {
  group('meanPoolAndNormalise', () {
    test('averages unmasked tokens and unit-normalises', () {
      final pooled = meanPoolAndNormalise([3, 0, 0, 4, 9, 9], [1, 1, 0], 2);

      expect(pooled, isA<Float32List>());
      expect(pooled[0], closeTo(0.6, 1e-6));
      expect(pooled[1], closeTo(0.8, 1e-6));
    });

    test('rejects a mask that hides every token', () {
      expect(() => meanPoolAndNormalise([1, 2], [0], 2), throwsArgumentError);
    });

    test('rejects hidden state that does not fit the mask and dimension', () {
      expect(
        () => meanPoolAndNormalise([1, 2, 3], [1, 1], 2),
        throwsArgumentError,
      );
    });
  });

  group('cosineSimilarity', () {
    test('is 1 for identical directions and 0 for orthogonal ones', () {
      expect(cosineSimilarity([1, 2, 3], [1, 2, 3]), closeTo(1, 1e-9));
      expect(cosineSimilarity([1, 0], [0, 2]), closeTo(0, 1e-9));
    });

    test('is 0 when either vector is zero', () {
      expect(cosineSimilarity([0, 0], [1, 2]), 0);
    });
  });

  test('rankCandidates sorts by similarity and excludes the query word', () {
    final ranked = rankCandidates(
      [1, 0],
      {
        'same': [1, 0],
        'dog': [1, 1],
        'cat': [0, 1],
        'self': [1, 0],
      },
      exclude: 'self',
      limit: 2,
    );

    expect(ranked.map((candidate) => candidate.word), ['same', 'dog']);
    expect(ranked.first.score, closeTo(1, 1e-9));
  });
}
