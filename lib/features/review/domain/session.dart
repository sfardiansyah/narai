import 'dart:math';

import '../../note/domain/card.dart';
import '../../settings/domain/settings.dart';
import 'build_session.dart';
import 'grade.dart';
import 'repositories.dart';
import 'review.dart';
import 'submit_answer.dart';

enum ReviewPhase { card, recap, finished }

enum ReviewEndReason { noCards, dailyLimit, ended }

/// One answered Card on a Round.
class SessionAnswer {
  const SessionAnswer({
    required this.card,
    required this.review,
    required this.introducedNewEntry,
  });

  final SessionCard card;
  final Review review;
  final bool introducedNewEntry;
}

/// The summary shown when a Round ends.
class RoundRecap {
  const RoundRecap({
    required this.roundNo,
    required this.answers,
    required this.remaining,
    required this.last,
  });

  final int roundNo;
  final List<SessionAnswer> answers;

  /// Cards still waiting after this Round: due Cards plus requeues.
  final int remaining;

  /// The last Round, so the recap also shows Session totals.
  final bool last;

  int get size => answers.length;
  int get correct => answers.where((answer) => answer.review.correct).length;
  int get averageMs => answers.isEmpty
      ? 0
      : answers.fold(0, (sum, answer) => sum + answer.review.responseMs) ~/
            answers.length;
}

class SessionTotals {
  const SessionTotals({
    required this.answers,
    required this.correct,
    required this.averageMs,
  });

  final int answers;
  final int correct;
  final int averageMs;
}

/// A sitting of Rounds over due Cards. It owns the in-session requeue so an
/// "again" Card comes back later without waiting for its one-minute step.
class ReviewSession {
  ReviewSession({
    required this.deckId,
    required this.settings,
    required this.build,
    required this.study,
    required this.reviews,
    required this.submitAnswer,
    DateTime Function()? clock,
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random();

  final int deckId;
  final AppSettings settings;
  final BuildSession build;
  final StudyRepository study;
  final ReviewRepository reviews;
  final SubmitAnswer submitAnswer;
  final DateTime Function() _clock;
  final Random _random;

  int? _sessionId;
  int _roundNo = 1;
  ReviewPhase _phase = ReviewPhase.finished;
  ReviewEndReason _endReason = ReviewEndReason.ended;
  final List<SessionAnswer> _roundAnswers = [];
  final List<SessionAnswer> _allAnswers = [];
  final List<SessionCard> _carry = [];
  final Set<int> _answeredCardIds = {};
  final Set<int> _newEntryIds = {};
  DateTime? _dayStart;
  int _reviewsToday = 0;
  int _newToday = 0;
  SessionCard? _current;
  Review? _lastReview;
  RoundRecap? _recap;
  bool _started = false;
  bool _submitting = false;
  bool _undoing = false;

  ReviewPhase get phase => _phase;
  ReviewEndReason get endReason => _endReason;
  int get answeredInRound => _roundAnswers.length;
  SessionCard? get current => _current;
  Review? get lastReview => _lastReview;
  RoundRecap? get recap => _recap;
  int get roundNo => _roundNo;
  bool get canUndo => _lastReview != null && _current != null;

  SessionTotals get totals {
    final average = _allAnswers.isEmpty
        ? 0
        : _allAnswers.fold(
                0,
                (sum, answer) => sum + answer.review.responseMs,
              ) ~/
              _allAnswers.length;
    return SessionTotals(
      answers: _allAnswers.length,
      correct: _allAnswers.where((answer) => answer.review.correct).length,
      averageMs: average,
    );
  }

  Future<void> start() async {
    if (_started) return;
    _started = true;

    final now = _clock();
    final dayStart = studyDayStart(now, settings.dayBoundaryHour);
    _dayStart = dayStart;
    _reviewsToday = await reviews.countSince(dayStart);
    _newToday = await reviews.countNewEntriesSince(dayStart);
    _sessionId = await reviews.startSession(settings.roundSize, now);

    if (_reviewsToday >= settings.dailyReviews) {
      _endReason = ReviewEndReason.dailyLimit;
      _phase = ReviewPhase.finished;
      await _endSession();
      return;
    }
    await _advance(now);
  }

  Future<Review> submit(
    String chosen,
    int responseMs, {
    bool guessed = false,
  }) async {
    final card = _current;
    if (_phase != ReviewPhase.card || card == null || _lastReview != null) {
      throw StateError('No unanswered Card is showing');
    }
    if (_submitting) throw StateError('An answer is already being saved');
    _submitting = true;

    try {
      final now = _clock();
      await _syncDay(now);
      final isNewEntry =
          card.card.state == CardState.fresh &&
          !_newEntryIds.contains(card.card.entryId) &&
          !await study.hasReviews(card.card.entryId);
      final review = await submitAnswer(
        sessionCard: card,
        chosen: chosen,
        responseMs: responseMs,
        now: now,
        guessed: guessed,
        sessionId: _sessionId,
        roundNo: _roundNo,
        leechThreshold: settings.leechThreshold,
      );

      _reviewsToday++;
      if (isNewEntry) _newEntryIds.add(card.card.entryId);
      _lastReview = review;
      final answer = SessionAnswer(
        card: card,
        review: review,
        introducedNewEntry: isNewEntry,
      );
      _roundAnswers.add(answer);
      _allAnswers.add(answer);
      final lapses = card.card.lapses + (review.grade == Grade.again ? 1 : 0);
      if (review.grade == Grade.again && lapses < settings.leechThreshold) {
        _carry.add(card.reshuffled(random: _random));
      }
      return review;
    } finally {
      _submitting = false;
    }
  }

  /// Leaves the answered Card. A full Round, the daily Review cap or an empty
  /// queue ends in the Round recap; otherwise the next Card is shown.
  Future<void> next() async {
    if (_lastReview == null) return;
    _lastReview = null;

    final now = _clock();
    await _syncDay(now);
    if (_roundAnswers.length >= settings.roundSize ||
        _reviewsToday >= settings.dailyReviews) {
      await _enterRecap();
      return;
    }
    await _advance(now);
  }

  /// Starts the next Round from the recap; a no-op outside a recap.
  Future<void> startNextRound() async {
    if (_phase != ReviewPhase.recap) return;
    final now = _clock();
    await _syncDay(now);
    _roundNo++;
    _roundAnswers.clear();
    _recap = null;
    _phase = ReviewPhase.card;
    await _advance(now, preferCarry: true);
  }

  Future<void> finish() async {
    _endReason = ReviewEndReason.ended;
    _phase = ReviewPhase.finished;
    _current = null;
    _recap = null;
    _lastReview = null;
    await _endSession();
  }

  Future<void> _endSession() async {
    final sessionId = _sessionId;
    if (sessionId == null) return;
    _sessionId = null;
    await reviews.endSession(sessionId, _clock());
  }

  /// Moves the daily counters to the study day containing [now]. A session
  /// left open across the day boundary must not keep yesterday's allowance.
  Future<void> _syncDay(DateTime now) async {
    final start = studyDayStart(now, settings.dayBoundaryHour);
    final current = _dayStart;
    if (current != null && !start.isAfter(current)) return;
    _dayStart = start;
    _reviewsToday = await reviews.countSince(start);
    _newToday = await reviews.countNewEntriesSince(start);
    _newEntryIds.clear();
  }

  /// Shows the current Card again with fresh options after a bad-Decoy report.
  Future<void> reshow() async {
    final card = _current;
    if (card == null || _lastReview != null) return;
    final decoySet = await study.decoySetFor(
      card.card.entryId,
      card.card.answerFace,
    );
    if (decoySet == null) return;
    _current = SessionCard(
      card: card.card,
      entry: card.entry,
      decoySet: decoySet,
      random: _random,
    );
  }

  /// Restores the Card's previous SRS state and removes the answer from the
  /// current Round. Only the answer just given can be undone.
  Future<void> undo() async {
    if (_undoing) return;
    final card = _current;
    final review = _lastReview;
    if (card == null || review == null) return;

    _undoing = true;
    try {
      await reviews.undo(card.card);
      _roundAnswers.removeLast();
      final answer = _allAnswers.removeLast();
      if (answer.introducedNewEntry) {
        _newEntryIds.remove(card.card.entryId);
      }
      if (review.grade == Grade.again &&
          _carry.isNotEmpty &&
          _carry.last.card.id == card.card.id) {
        _carry.removeLast();
      }
      _reviewsToday--;
      _lastReview = null;

      // A bad-Decoy report may have changed the pool while the answer showed;
      // rebuild the options (or skip the Card) before it is answerable again.
      final decoySet = await study.decoySetFor(
        card.card.entryId,
        card.card.answerFace,
      );
      if (decoySet == null) {
        await _advance(_clock());
      } else {
        _current = SessionCard(
          card: card.card,
          entry: card.entry,
          decoySet: decoySet,
          random: _random,
        );
      }
    } finally {
      _undoing = false;
    }
  }

  Future<void> _advance(DateTime now, {bool preferCarry = false}) async {
    await _syncDay(now);
    final next = await _nextPresentable(now, preferCarry: preferCarry);
    if (next == null) {
      await _enterRecap();
      return;
    }
    _current = next;
    _phase = ReviewPhase.card;
  }

  Future<SessionCard?> _nextPresentable(
    DateTime now, {
    bool preferCarry = false,
  }) async {
    if (_reviewsToday >= settings.dailyReviews) return null;
    if (preferCarry) {
      final carried = await _takeCarry();
      if (carried != null) return carried;
    }

    final allowNew = _newToday + _newEntryIds.length < settings.dailyNewEntries;
    final card = await build(
      now,
      deckId: deckId,
      settings: settings,
      skip: _answeredCardIds,
      allowNew: allowNew,
    );
    if (card != null) {
      _answeredCardIds.add(card.card.id);
      return card;
    }
    return _takeCarry();
  }

  /// Rebuilds a requeued Card from its current stored state so a second
  /// attempt schedules from the first attempt's FSRS result, not a stale one.
  Future<SessionCard?> _takeCarry() async {
    while (_carry.isNotEmpty) {
      final queued = _carry.removeAt(0);
      final fresh = await study.cardById(queued.card.id);
      if (fresh == null || fresh.suspended) continue;
      final decoySet = await study.decoySetFor(fresh.entryId, fresh.answerFace);
      if (decoySet == null) continue;
      _answeredCardIds.add(fresh.id);
      return SessionCard(
        card: fresh,
        entry: queued.entry,
        decoySet: decoySet,
        random: _random,
      );
    }
    return null;
  }

  Future<void> _enterRecap() async {
    if (_roundAnswers.isEmpty) {
      _endReason = _reviewsToday >= settings.dailyReviews
          ? ReviewEndReason.dailyLimit
          : ReviewEndReason.noCards;
      _phase = ReviewPhase.finished;
      _current = null;
      _recap = null;
      await _endSession();
      return;
    }

    _current = null;
    _lastReview = null;
    final remaining = await _remaining();
    _recap = RoundRecap(
      roundNo: _roundNo,
      answers: List.unmodifiable(_roundAnswers),
      remaining: remaining,
      last: remaining == 0,
    );
    _phase = ReviewPhase.recap;
  }

  /// What the session could still present: the cap and new-note limit apply,
  /// locked directions and suspended Cards are excluded.
  Future<int> _remaining() async {
    if (_reviewsToday >= settings.dailyReviews) return 0;
    final allowNew = _newToday + _newEntryIds.length < settings.dailyNewEntries;
    var remaining = await build.count(
      _clock(),
      deckId: deckId,
      settings: settings,
      skip: _answeredCardIds,
      allowNew: allowNew,
    );
    for (final queued in _carry) {
      final card = await study.cardById(queued.card.id);
      if (card != null && !card.suspended) remaining++;
    }
    return remaining;
  }
}

/// The local start of the study day that contains [now]. The 4 AM default
/// keeps a late-night sitting on the same day.
DateTime studyDayStart(DateTime now, int boundaryHour) {
  final local = now.isUtc ? now.toLocal() : now;
  var start = DateTime(local.year, local.month, local.day, boundaryHour);
  if (local.isBefore(start)) {
    start = DateTime(local.year, local.month, local.day - 1, boundaryHour);
  }
  return start;
}

DateTime studyDayEnd(DateTime now, int boundaryHour) {
  final start = studyDayStart(now, boundaryHour);
  return DateTime(start.year, start.month, start.day + 1, boundaryHour);
}
