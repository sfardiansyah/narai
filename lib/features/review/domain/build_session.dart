import 'dart:math';

import '../../decoy/domain/decoy_set.dart';
import '../../note/domain/card.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import '../../settings/domain/settings.dart';
import 'repositories.dart';
import 'study_day.dart';

/// Where a Card's presentation sits in the wrong-answer requeue sequence.
enum SessionRetry { none, sameRound, laterRound }

/// A Card ready to present, with its one correct option and three Decoys.
class SessionCard {
  SessionCard({
    required this.card,
    required this.entry,
    required this.decoySet,
    this.retry = SessionRetry.none,
    Random? random,
  }) : options = ([entry.valueFor(card.answerFace), ...decoySet.decoys])
         ..shuffle(random);

  final Card card;
  final Entry entry;
  final DecoySet decoySet;
  final SessionRetry retry;
  final List<String> options;

  String get prompt => entry.valueFor(card.promptFace);
  String get answer => entry.valueFor(card.answerFace);

  /// The same Card with freshly shuffled options for a requeue.
  SessionCard reshuffled({required SessionRetry retry, Random? random}) =>
      SessionCard(
        card: card,
        entry: entry,
        decoySet: decoySet,
        retry: retry,
        random: random,
      );
}

class BuildSession {
  const BuildSession(this.study);

  final StudyRepository study;

  /// A random presentable Card due in the study day of [now], passing over suspended, locked and
  /// (when [allowNew] is false) fresh Cards. [skip] holds Cards already
  /// presented in the current session.
  Future<SessionCard?> call(
    DateTime now, {
    int? deckId,
    AppSettings settings = const AppSettings(),
    Set<int> skip = const {},
    bool allowNew = true,
  }) async {
    final cardsByEntry = <int, List<Card>>{};
    final reviewedByEntry = <int, bool>{};
    final cards = await study.dueCards(
      studyDayEnd(now, settings.dayBoundaryHour),
      deckId: deckId,
      shuffled: true,
    );

    for (final card in cards) {
      if (skip.contains(card.id)) continue;
      if (!await _presentable(
        card,
        settings,
        allowNew,
        cardsByEntry: cardsByEntry,
        reviewedByEntry: reviewedByEntry,
      )) {
        continue;
      }

      final entry = await study.entryById(card.entryId);
      final decoySet = await study.decoySetFor(card.entryId, card.answerFace);
      if (entry == null || decoySet == null) {
        throw StateError('Card ${card.id} is missing its Entry or Decoy Set');
      }

      return SessionCard(card: card, entry: entry, decoySet: decoySet);
    }
    return null;
  }

  /// How many Cards [call] could still present, without building them.
  /// [newEntryLimit] caps how many never-reviewed Entries are counted.
  Future<int> count(
    DateTime now, {
    int? deckId,
    AppSettings settings = const AppSettings(),
    Set<int> skip = const {},
    bool allowNew = true,
    int? newEntryLimit,
  }) async {
    final cards = await study.dueCards(
      studyDayEnd(now, settings.dayBoundaryHour),
      deckId: deckId,
    );
    final cardsByEntry = <int, List<Card>>{};
    final reviewedByEntry = <int, bool>{};
    final newEntries = <int>{};
    var count = 0;
    for (final card in cards) {
      if (skip.contains(card.id)) continue;
      if (await _presentable(
        card,
        settings,
        allowNew,
        cardsByEntry: cardsByEntry,
        reviewedByEntry: reviewedByEntry,
      )) {
        if (newEntryLimit != null &&
            card.state == CardState.fresh &&
            !await _cachedReview(reviewedByEntry, card.entryId)) {
          if (!newEntries.contains(card.entryId) &&
              newEntries.length >= newEntryLimit) {
            continue;
          }
          newEntries.add(card.entryId);
        }
        count++;
      }
    }
    return count;
  }

  Future<bool> _presentable(
    Card card,
    AppSettings settings,
    bool allowNew, {
    required Map<int, List<Card>> cardsByEntry,
    required Map<int, bool> reviewedByEntry,
  }) async {
    if (!allowNew &&
        card.state == CardState.fresh &&
        !await _cachedReview(reviewedByEntry, card.entryId)) {
      return false;
    }
    return _unlocked(
      card,
      settings.unlockStability,
      cardsByEntry: cardsByEntry,
    );
  }

  /// Unreviewed Gloss→kanji and Gloss→reading Cards stay hidden until every existing
  /// recognition direction (prompt Face → Gloss) has reached the threshold.
  /// A Deck that enables no recognition direction has no prerequisite to wait
  /// for.
  Future<bool> _unlocked(
    Card card,
    double threshold, {
    required Map<int, List<Card>> cardsByEntry,
  }) async {
    if (card.promptFace != Face.gloss ||
        card.answerFace == Face.gloss ||
        card.state != CardState.fresh) {
      return true;
    }
    final cards = await _cachedCards(cardsByEntry, card.entryId);
    final recognition = cards.where(
      (other) =>
          other.promptFace != Face.gloss && other.answerFace == Face.gloss,
    );
    return recognition.every((other) => (other.stability ?? 0) >= threshold);
  }

  Future<bool> _cachedReview(Map<int, bool> cache, int entryId) async =>
      cache[entryId] ??= await study.hasReviews(entryId);

  Future<List<Card>> _cachedCards(
    Map<int, List<Card>> cache,
    int entryId,
  ) async => cache[entryId] ??= await study.cardsForEntry(entryId);
}
