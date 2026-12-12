import 'grade.dart';

/// One presentation of a Card, ending in a Grade.
class Review {
  const Review({
    required this.cardId,
    required this.grade,
    required this.responseMs,
    required this.chosen,
    required this.correct,
    required this.reviewedAt,
    this.guessed = false,
    this.sessionId,
    this.roundNo = 0,
  });

  final int cardId;
  final Grade grade;
  final int responseMs;
  final String chosen;
  final bool correct;
  final DateTime reviewedAt;
  final bool guessed;
  final int? sessionId;
  final int roundNo;
}
