import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/features/note/domain/card.dart';
import 'package:seikai/features/note/domain/face.dart';
import 'package:seikai/features/review/domain/grade.dart';
import 'package:seikai/features/review/domain/grading.dart';

void main() {
  GradingHistory history(List<int> times) => GradingHistory(times);

  Grade grade(
    int responseMs, {
    bool correct = true,
    bool guessed = false,
    Face answerFace = Face.gloss,
    CardState cardState = CardState.fresh,
    GradingHistory? history,
  }) => gradeReview(
    correct: correct,
    guessed: guessed,
    responseMs: responseMs,
    answerFace: answerFace,
    cardState: cardState,
    history: history ?? const GradingHistory([]),
  );

  group('gradeReview before a median exists', () {
    test('a wrong answer is always again, however fast', () {
      expect(grade(100, correct: false), Grade.again);
    });

    test('"I guessed" turns a correct answer into again', () {
      expect(grade(500, guessed: true), Grade.again);
    });

    test('reading and kanji answers use the 3/7/20 second defaults', () {
      for (final face in [Face.kanji, Face.reading]) {
        expect(
          grade(3000, answerFace: face, cardState: CardState.review),
          Grade.easy,
        );
        expect(grade(3001, answerFace: face), Grade.good);
        expect(grade(7000, answerFace: face), Grade.good);
        expect(grade(7001, answerFace: face), Grade.hard);
        expect(grade(20000, answerFace: face), Grade.hard);
        expect(grade(20001, answerFace: face), Grade.again);
      }
    });

    test('meaning answers use the 4/9/25 second defaults', () {
      expect(
        grade(4000, answerFace: Face.gloss, cardState: CardState.review),
        Grade.easy,
      );
      expect(grade(4001, answerFace: Face.gloss), Grade.good);
      expect(grade(9000, answerFace: Face.gloss), Grade.good);
      expect(grade(9001, answerFace: Face.gloss), Grade.hard);
      expect(grade(25000, answerFace: Face.gloss), Grade.hard);
      expect(grade(25001, answerFace: Face.gloss), Grade.again);
    });

    test('a new Card is never graded easy on its first review', () {
      expect(grade(100, cardState: CardState.fresh), Grade.good);
      expect(grade(100, cardState: CardState.learning), Grade.good);
    });

    test('a Card already in the review state can be easy', () {
      expect(grade(100, cardState: CardState.review), Grade.easy);
    });
  });

  group('gradeReview with a rolling median', () {
    final median = history(List.filled(30, 5000));

    test('fewer than 30 correct answers keeps the fixed defaults', () {
      expect(
        grade(
          9001,
          history: history(List.filled(29, 10000)),
          cardState: CardState.review,
        ),
        Grade.hard,
      );
      expect(
        grade(
          9001,
          history: history(List.filled(30, 10000)),
          cardState: CardState.review,
        ),
        Grade.good,
      );
    });

    test('0.6x to 1.5x the median is good', () {
      expect(grade(3000, history: median), Grade.good);
      expect(grade(7500, history: median), Grade.good);
    });

    test('faster than 0.6x the median is easy only in the review state', () {
      expect(grade(2999, history: median), Grade.good);
      expect(
        grade(2999, history: median, cardState: CardState.review),
        Grade.easy,
      );
    });

    test('slower than 1.5x the median is hard', () {
      expect(grade(7501, history: median), Grade.hard);
    });

    test('over 3x the median and over 20 s is again', () {
      expect(grade(15001, history: median), Grade.hard);
      expect(grade(20001, history: median), Grade.again);
    });

    test('an even-sized window uses the mean of the middle two', () {
      final even = history([
        ...List.filled(14, 1000),
        ...List.filled(16, 3000),
      ]);
      expect(even.medianMs, 3000);
      expect(grade(3000, history: even), Grade.good);
    });
  });

  group('the 60 s timer cap', () {
    test('a capped correct answer is hard, not again', () {
      expect(grade(60000), Grade.hard);
      expect(grade(120000), Grade.hard);
    });

    test('the cap wins over the very slow median band', () {
      final median = history(List.filled(30, 1000));
      expect(grade(90000, history: median), Grade.hard);
    });

    test('a wrong capped answer is still again', () {
      expect(grade(90000, correct: false), Grade.again);
    });
  });
}
