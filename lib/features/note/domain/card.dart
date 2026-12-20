import 'entry.dart';
import 'face.dart';

/// The prompt and answer Faces of one Card, before it is persisted with an id.
class CardDirection {
  const CardDirection(this.prompt, this.answer);

  final Face prompt;
  final Face answer;

  @override
  bool operator ==(Object other) =>
      other is CardDirection &&
      other.prompt == prompt &&
      other.answer == answer;

  @override
  int get hashCode => Object.hash(prompt, answer);

  @override
  String toString() => 'CardDirection($prompt, $answer)';
}

/// Every direction between distinct Faces: six Cards, or two when the Entry
/// is normally written in kana, so no Card asks about a Face that does not
/// exist. A usually-kana Entry studies its stored kanji only when asked to.
List<CardDirection> materialiseCards(Entry entry) {
  final faces = switch (entry.writingType) {
    WritingType.kanji =>
      entry.hasReading ? Face.values : const [Face.kanji, Face.gloss],
    // A kana word studies its Reading, even when the stored spelling is the
    // same text: only the Reading pool can fill with kana Decoys.
    WritingType.kana || WritingType.katakana =>
      entry.kanjiEnabled && containsKanji(entry.kanji)
          ? Face.values
          : const [Face.reading, Face.gloss],
  };
  return [
    for (final prompt in faces)
      for (final answer in faces)
        if (prompt != answer) CardDirection(prompt, answer),
  ];
}

/// The FSRS phase of a Card. A never-reviewed Card is [fresh]; the other three
/// mirror the states FSRS schedules from.
enum CardState {
  fresh('new'),
  learning('learning'),
  review('review'),
  relearning('relearning');

  const CardState(this.stored);

  /// The value written to the `cards.state` column.
  final String stored;

  static CardState fromStored(String value) =>
      values.firstWhere((state) => state.stored == value, orElse: () => fresh);
}

/// One review direction over an Entry, pairing a Prompt Face with an Answer
/// Face.
class Card {
  const Card({
    required this.id,
    required this.entryId,
    required this.promptFace,
    required this.answerFace,
    this.due,
    this.stability,
    this.difficulty,
    this.state = CardState.fresh,
    this.lastReviewedAt,
    this.reps = 0,
    this.lapses = 0,
    this.buriedUntil,
    this.suspended = false,
    this.revisitPending = false,
  });

  final int id;
  final int entryId;
  final Face promptFace;
  final Face answerFace;

  /// When the Card is next due; null on a Card built without storage.
  final DateTime? due;

  /// FSRS memory state; null until the Card has been reviewed.
  final double? stability;
  final double? difficulty;
  final CardState state;
  final DateTime? lastReviewedAt;
  final int reps;
  final int lapses;
  final DateTime? buriedUntil;
  final bool suspended;

  /// A wrong answer has a later-Round revisit still owed, keeping it due until
  /// that revisit happens across Round and session boundaries.
  final bool revisitPending;
}
