import 'dart:math';

import '../../note/domain/card.dart';
import '../../settings/domain/settings.dart';
import 'build_session.dart';
import 'grade.dart';
import 'repositories.dart';
import 'review.dart';
import 'study_day.dart';
import 'submit_answer.dart';

enum ReviewPhase { card, recap, finished }

enum ReviewEndReason { noCards, dailyLimit, ended }

/// One answered Card on a Round.
class SessionAnswer {
  const SessionAnswer({required this.card, required this.review});

  final SessionCard card;
  final Review review;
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

  /// Cards still waiting after this Round: due Cards plus requeues, within the
  /// daily limits.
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

/// A sitting of Rounds over due Cards. It owns the in-session requeue: a wrong
/// Card comes back at the end of its Round, then once more in a later Round.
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
  final List<SessionCard> _retry = [];
  final List<SessionCard> _later = [];
  final Set<int> _answeredCardIds = {};

  /// The Cards of this session, fixed at the start. Cards that unlock or get
  /// their Decoys meanwhile wait for the next session.
  Set<int> _sessionCardIds = const {};
  DateTime? _dayStart;
  int _reviewsToday = 0;
  int _normalInRound = 0;
  int _dueTotal = 0;
  SessionCard? _current;
  Review? _lastReview;
  RoundRecap? _recap;
  bool _started = false;
  bool _busy = false;

  ReviewPhase get phase => _phase;
  ReviewEndReason get endReason => _endReason;

  /// Distinct Cards answered correctly this session, on any attempt.
  int get correctCards => {
    for (final answer in _allAnswers)
      if (answer.review.correct) answer.card.card.id,
  }.length;

  /// The session's Cards within the daily limits. Only a new study day's
  /// Review allowance can raise it.
  int get dueTotal => max(_dueTotal, _answeredCardIds.length);

  SessionCard? get current => _current;
  Review? get lastReview => _lastReview;
  RoundRecap? get recap => _recap;
  int get roundNo => _roundNo;

  /// Whether an answer or the move to the next Card is still running.
  bool get busy => _busy;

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
    _sessionId = await reviews.startSession(settings.roundSize, now);

    if (_reviewsToday >= settings.dailyReviews) {
      _endReason = ReviewEndReason.dailyLimit;
      _phase = ReviewPhase.finished;
      await _endSession();
      return;
    }
    final newToday = await reviews.countNewEntriesSince(dayStart);
    _sessionCardIds = await build.available(
      now,
      deckId: deckId,
      settings: settings,
      newEntryLimit: max(0, settings.dailyNewEntries - newToday),
      shuffled: true,
    );
    _dueTotal = min(
      _sessionCardIds.length,
      settings.dailyReviews - _reviewsToday,
    );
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
    if (_busy) throw StateError('The previous action is still running');
    _busy = true;

    try {
      final now = _clock();
      await _syncDay(now);
      final review = await submitAnswer(
        sessionCard: card,
        chosen: chosen,
        responseMs: responseMs,
        now: now,
        guessed: guessed,
        sessionId: _sessionId,
        roundNo: _roundNo,
        leechThreshold: settings.leechThreshold,
        dayBoundaryHour: settings.dayBoundaryHour,
      );

      _reviewsToday++;
      _lastReview = review;
      final answer = SessionAnswer(card: card, review: review);
      _roundAnswers.add(answer);
      _allAnswers.add(answer);
      if (_requeues(card.card, review)) {
        if (review.correct && card.retry == SessionRetry.none) {
          _later.add(
            card.reshuffled(retry: SessionRetry.none, random: _random),
          );
        } else {
          _retry.add(
            card.reshuffled(retry: SessionRetry.sameRound, random: _random),
          );
          if (!review.correct && card.retry == SessionRetry.none) {
            _later.add(
              card.reshuffled(retry: SessionRetry.laterRound, random: _random),
            );
          }
        }
      }
      return review;
    } finally {
      _busy = false;
    }
  }

  bool _requeues(Card card, Review review) {
    final lapses = card.lapses + (review.grade == Grade.again ? 1 : 0);
    return review.grade == Grade.again && lapses < settings.leechThreshold;
  }

  /// Leaves the answered Card for the next due Card or this Round's retry; when
  /// neither remains, the Round recap is shown.
  Future<void> next() async {
    if (_lastReview == null || _busy) return;

    _busy = true;
    try {
      final now = _clock();
      await _syncDay(now);
      await _advance(now);
      // Cleared last, so the answered Card never looks unanswered meanwhile.
      _lastReview = null;
    } finally {
      _busy = false;
    }
  }

  /// Starts the next Round from the recap; a no-op outside a recap.
  Future<void> startNextRound() async {
    if (_phase != ReviewPhase.recap || _busy) return;

    _busy = true;
    try {
      final now = _clock();
      await _syncDay(now);
      _roundNo++;
      _roundAnswers.clear();
      _recap = null;
      _phase = ReviewPhase.card;
      _normalInRound = 0;
      _retry.addAll(_later);
      _later.clear();
      await _advance(now);
    } finally {
      _busy = false;
    }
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

  /// Moves the daily Review count to the study day containing [now]. A session
  /// left open across the day boundary must not keep yesterday's allowance.
  Future<void> _syncDay(DateTime now) async {
    final start = studyDayStart(now, settings.dayBoundaryHour);
    final current = _dayStart;
    if (current != null && !start.isAfter(current)) return;
    _dayStart = start;
    _reviewsToday = await reviews.countSince(start);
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
      retry: card.retry,
      random: _random,
    );
  }

  Future<void> _advance(DateTime now) async {
    await _syncDay(now);
    final next = await _nextPresentable(now);
    if (next == null) {
      await _enterRecap();
      return;
    }
    _current = next;
    _phase = ReviewPhase.card;
  }

  Future<SessionCard?> _nextPresentable(DateTime now) async {
    if (_reviewsToday >= settings.dailyReviews) return null;
    if (_normalInRound < settings.roundSize) {
      final card = await build(
        now,
        deckId: deckId,
        settings: settings,
        skip: _answeredCardIds,
        only: _sessionCardIds,
      );
      if (card != null) {
        _answeredCardIds.add(card.card.id);
        if (card.card.revisitPending) {
          return card.reshuffled(
            retry: SessionRetry.laterRound,
            random: _random,
          );
        }
        _normalInRound++;
        return card;
      }
    }
    return _takeRetry();
  }

  /// Rebuilds a retry from its current stored state so a second attempt
  /// schedules from the previous attempt's FSRS result, not a stale one.
  Future<SessionCard?> _takeRetry() async {
    while (_retry.isNotEmpty) {
      final queued = _retry.removeAt(0);
      final fresh = await study.cardById(queued.card.id);
      if (fresh == null || fresh.suspended) continue;
      final decoySet = await study.decoySetFor(fresh.entryId, fresh.answerFace);
      if (decoySet == null) continue;
      _answeredCardIds.add(fresh.id);
      return SessionCard(
        card: fresh,
        entry: queued.entry,
        decoySet: decoySet,
        retry: queued.retry,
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

    final remaining = await _remaining();
    _current = null;
    _lastReview = null;
    _recap = RoundRecap(
      roundNo: _roundNo,
      answers: List.unmodifiable(_roundAnswers),
      remaining: remaining,
      last: remaining == 0,
    );
    _phase = ReviewPhase.recap;
  }

  /// What the session could still present: the daily Review cap applies, locked
  /// directions and suspended Cards are excluded.
  Future<int> _remaining() async {
    final reviewsLeft = settings.dailyReviews - _reviewsToday;
    if (reviewsLeft <= 0) return 0;
    final unseen = await build.available(
      _clock(),
      deckId: deckId,
      settings: settings,
      skip: _answeredCardIds,
      only: _sessionCardIds,
    );
    var remaining = unseen.length;
    for (final queued in [..._retry, ..._later]) {
      final card = await study.cardById(queued.card.id);
      if (card != null && !card.suspended) remaining++;
    }
    return min(remaining, reviewsLeft);
  }
}

/// How many Cards a Review could present at [now], applying the daily limits
/// when [reviews] is available, enabled directions and unlock stability.
Future<int> eligibleDueCount({
  required StudyRepository study,
  required DateTime now,
  required AppSettings settings,
  ReviewRepository? reviews,
  int? deckId,
}) async {
  if (reviews != null) {
    final dayStart = studyDayStart(now, settings.dayBoundaryHour);
    final reviewsLeft =
        settings.dailyReviews - await reviews.countSince(dayStart);
    if (reviewsLeft <= 0) return 0;
    final newLeft =
        settings.dailyNewEntries - await reviews.countNewEntriesSince(dayStart);
    final due = await BuildSession(study).available(
      now,
      deckId: deckId,
      settings: settings,
      newEntryLimit: max(0, newLeft),
    );
    return min(due.length, reviewsLeft);
  }
  final due = await BuildSession(study)
      .available(now, deckId: deckId, settings: settings);
  return due.length;
}
