import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';

/// Where a Decoy Pool's current items came from.
abstract final class DecoySources {
  static const manual = 'manual';
  static const fallback = 'fallback';
  static const dictionary = 'dictionary';
  static const deterministic = 'deterministic';
  static const llm = 'llm';

  /// Whether the LLM may replace a [face] pool that came from [source].
  static bool isUpgradeable(String source, Face face) =>
      face != Face.reading && source == fallback ||
      face == Face.kanji && source == dictionary;
}

/// The lifecycle of a Decoy Pool. Only [ready] pools may enter a Review.
enum DecoyPoolStatus {
  pending('pending'),
  ready('ready'),
  failed('failed');

  const DecoyPoolStatus(this.stored);

  final String stored;

  static DecoyPoolStatus fromStored(String value) => values.firstWhere(
    (status) => status.stored == value,
    orElse: () => pending,
  );
}

/// A Decoy Set plus its status, source and prompt version, as stored for one
/// Answer Face.
class DecoyPool {
  const DecoyPool({
    required this.id,
    required this.entryId,
    required this.answerFace,
    required this.lang,
    required this.decoys,
    required this.status,
    required this.source,
    this.promptVersion = '',
  });

  final int id;
  final int entryId;
  final Face answerFace;
  final String lang;
  final List<String> decoys;
  final DecoyPoolStatus status;
  final String source;
  final String promptVersion;

  bool get isReady => status == DecoyPoolStatus.ready && decoys.length == 3;
}

/// An Entry together with the Deck it belongs to, for regeneration by id.
class EntryWithDeck {
  const EntryWithDeck({required this.entry, required this.deckId});

  final Entry entry;
  final int deckId;
}

/// A `fallback` pool the LLM may upgrade, with the Entry it belongs to.
class DecoyUpgradeTarget {
  const DecoyUpgradeTarget({
    required this.entry,
    required this.deckId,
    required this.pool,
  });

  final Entry entry;
  final int deckId;
  final DecoyPool pool;
}
