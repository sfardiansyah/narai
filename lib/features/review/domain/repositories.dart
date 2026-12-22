import '../../decoy/domain/decoy_set.dart';
import '../../note/domain/card.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import 'grading.dart';
import 'review.dart';
import 'scheduler.dart';

abstract interface class StudyRepository {
  /// A ready Card due at or before [now], picked at random, optionally in one
  /// Deck. Cards in [skip] are ignored; [BuildSession] uses it to pass over
  /// locked directions without re-reading them.
  Future<Card?> nextDueCard(
    DateTime now, {
    int? deckId,
    Set<int> skip = const {},
  });

  /// Every ready Card due at or before [now], optionally in one Deck. The
  /// recap count needs the whole set without one query per Card.
  Future<List<Card>> dueCards(DateTime now, {int? deckId});

  /// Every stored Card of an Entry whose direction its Deck enables, used to
  /// decide whether a production direction has unlocked.
  Future<List<Card>> cardsForEntry(int entryId);

  /// The Card's current state, used to refresh an in-session requeue.
  Future<Card?> cardById(int id);

  /// How many ready Cards are due at or before [now], ignoring [skip].
  Future<int> dueCount(DateTime now, {int? deckId});

  /// Whether any Card of [entryId] has ever been reviewed.
  Future<bool> hasReviews(int entryId);

  Future<Entry?> entryById(int id);

  Future<DecoySet?> decoySetFor(int entryId, Face answerFace);
}

abstract interface class ReviewRepository {
  /// Persists [review] and applies [schedule] to its Card in one transaction.
  /// A Card reaching [leechThreshold] lapses is suspended. [revisitPending]
  /// survives the session so an unfinished later-Round revisit keeps the Card
  /// due until the next session presents it.
  Future<void> record(
    Review review,
    ScheduledCard schedule, {
    int leechThreshold = 8,
    bool revisitPending = false,
  });

  /// The recent correct answer times for [card]'s direction.
  Future<GradingHistory> historyFor(Card card);

  Future<int> count();

  /// Reviews logged at or after [since].
  Future<int> countSince(DateTime since);

  /// Entries whose first Review happened at or after [since].
  Future<int> countNewEntriesSince(DateTime since);

  Future<int> startSession(int roundSize, DateTime now);

  Future<void> endSession(int id, DateTime now);

  /// Removes the Card's latest Review and restores its previous state.
  Future<void> undo(Card previous);

  /// Clears every suspension on an Entry's Cards after the Entry is edited.
  /// Entry editing arrives with #20; this is the seam it calls.
  Future<void> unsuspendForEntry(int entryId);
}
