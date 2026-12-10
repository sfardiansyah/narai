import 'dart:math';

import '../../decoy/domain/decoy_set.dart';
import '../../note/domain/card.dart';
import '../../note/domain/entry.dart';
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
}

class BuildSession {
  const BuildSession(this.study);

  final StudyRepository study;

  Future<SessionCard?> call(DateTime now, {int? deckId}) async {
    final card = await study.nextDueCard(now, deckId: deckId);
    if (card == null) return null;

    final entry = await study.entryById(card.entryId);
    final decoySet = await study.decoySetFor(card.entryId, card.answerFace);
    if (entry == null || decoySet == null) {
      throw StateError('Card ${card.id} is missing its Entry or Decoy Set');
    }

    return SessionCard(card: card, entry: entry, decoySet: decoySet);
  }
}
