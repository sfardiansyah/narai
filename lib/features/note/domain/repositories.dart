import 'card.dart';
import 'entry.dart';
import 'face.dart';

/// An Entry together with the Cards it was materialised into.
class EntryWithCards {
  const EntryWithCards({
    required this.entry,
    required this.cards,
    this.failedPools = const {},
  });

  final Entry entry;
  final List<Card> cards;

  /// Answer Faces whose pool or Generation Job `failed` and needs a retry.
  final Set<Face> failedPools;
}

abstract interface class EntryRepository {
  /// The Entry with this spelling and Reading in [deckId], the duplicate key.
  Future<Entry?> findByWord(int deckId, String kanji, String reading);

  /// Persists [entry] in [deckId] with its Cards, due immediately, stores the
  /// manual meaning Decoys, enqueues generation, and returns the stored Entry
  /// with its id.
  Future<Entry> add(
    int deckId,
    Entry entry,
    List<CardDirection> directions,
    DateTime now, {
    List<String> manualDecoys = const [],
  });

  /// Updates the Entry in [deckId] while keeping reviewed Cards' scheduling
  /// state and Review history. New directions become due at [now]; stale
  /// unreviewed Cards are removed.
  Future<void> update(
    int deckId,
    Entry entry,
    List<CardDirection> directions,
    DateTime now,
  );

  Future<List<EntryWithCards>> all(int deckId);

  /// Permanently removes the Entry with its Cards, Review history and Decoys.
  Future<void> delete(int entryId);
}
