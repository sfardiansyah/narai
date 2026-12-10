import '../../decoy/domain/decoy_set.dart';
import '../../note/domain/card.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import 'grading.dart';
import 'review.dart';
import 'scheduler.dart';

abstract interface class StudyRepository {
  /// The earliest Card due at or before [now], optionally in one Deck.
  Future<Card?> nextDueCard(DateTime now, {int? deckId});

  Future<Entry?> entryById(int id);

  Future<DecoySet?> decoySetFor(int entryId, Face answerFace);
}

abstract interface class ReviewRepository {
  /// Persists [review] and applies [schedule] to its Card in one transaction.
  Future<void> record(Review review, ScheduledCard schedule);

  /// The recent correct answer times for [card]'s direction.
  Future<GradingHistory> historyFor(Card card);

  Future<int> count();
}
