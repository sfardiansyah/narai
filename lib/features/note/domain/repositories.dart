import 'card.dart';
import 'entry.dart';

/// An Entry together with the Cards it was materialised into.
class EntryWithCards {
  const EntryWithCards({required this.entry, required this.cards});

  final Entry entry;
  final List<Card> cards;
}

abstract interface class EntryRepository {
  Future<Entry?> findByKanji(int deckId, String kanji);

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

  Future<List<EntryWithCards>> all(int deckId);
}
