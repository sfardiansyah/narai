import 'dart:math';

import '../../decoy/domain/decoy_set.dart';
import '../../note/domain/card.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import '../../settings/domain/settings.dart';
import 'repositories.dart';

/// A Card ready to present, with its one correct option and three Decoys.
class SessionCard {
  SessionCard({
    required this.card,
    required this.entry,
    required this.decoySet,
    Random? random,
  }) : options = ([entry.valueFor(card.answerFace), ...decoySet.decoys])
         ..shuffle(random);

  final Card card;
  final Entry entry;
  final DecoySet decoySet;
  final List<String> options;

  String get prompt => entry.valueFor(card.promptFace);
  String get answer => entry.valueFor(card.answerFace);

  /// The same Card with freshly shuffled options for a requeue.
  SessionCard reshuffled({Random? random}) =>
      SessionCard(card: card, entry: entry, decoySet: decoySet, random: random);
}

class BuildSession {
  const BuildSession(this.study);

  final StudyRepository study;

  /// The next presentable Card, passing over suspended, buried, locked and
  /// (when [allowNew] is false) fresh Cards. [skip] holds Cards already
  /// presented in the current session.
  Future<SessionCard?> call(
    DateTime now, {
    int? deckId,
    AppSettings settings = const AppSettings(),
    Set<int> skip = const {},
    bool allowNew = true,
  }) async {
    final passed = {...skip};

    while (true) {
      final card = await study.nextDueCard(now, deckId: deckId, skip: passed);
      if (card == null) return null;
      passed.add(card.id);

      if (!await _presentable(card, settings, allowNew)) continue;

      final entry = await study.entryById(card.entryId);
      final decoySet = await study.decoySetFor(card.entryId, card.answerFace);
      if (entry == null || decoySet == null) {
        throw StateError('Card ${card.id} is missing its Entry or Decoy Set');
      }

      return SessionCard(card: card, entry: entry, decoySet: decoySet);
    }
  }

  /// How many Cards [call] could still present, without building them.
  Future<int> count(
    DateTime now, {
    int? deckId,
    AppSettings settings = const AppSettings(),
    Set<int> skip = const {},
    bool allowNew = true,
  }) async {
    final passed = {...skip};
    var count = 0;
    while (true) {
      final card = await study.nextDueCard(now, deckId: deckId, skip: passed);
      if (card == null) return count;
      passed.add(card.id);
      if (await _presentable(card, settings, allowNew)) count++;
    }
  }

  Future<bool> _presentable(
    Card card,
    AppSettings settings,
    bool allowNew,
  ) async {
    if (!allowNew &&
        card.state == CardState.fresh &&
        !await study.hasReviews(card.entryId)) {
      return false;
    }
    return _unlocked(card, settings.unlockStability);
  }

  /// Gloss→kanji and Gloss→reading stay hidden until every existing
  /// recognition direction (prompt Face → Gloss) has reached the threshold.
  Future<bool> _unlocked(Card card, double threshold) async {
    if (card.promptFace != Face.gloss || card.answerFace == Face.gloss) {
      return true;
    }
    final cards = await study.cardsForEntry(card.entryId);
    final recognition = cards.where(
      (other) =>
          other.promptFace != Face.gloss && other.answerFace == Face.gloss,
    );
    return recognition.isNotEmpty &&
        recognition.every((other) => (other.stability ?? 0) >= threshold);
  }
}
