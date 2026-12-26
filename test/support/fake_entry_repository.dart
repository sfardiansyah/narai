import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/repositories.dart';

class FakeEntryRepository implements EntryRepository {
  final List<Entry> entries = [];
  final Map<int, int> deckIds = {};
  final Map<int, List<String>> decoys = {};
  final Map<int, List<CardDirection>> _cards = {};
  int _nextId = 1;

  List<CardDirection> cardsFor(int entryId) => _cards[entryId] ?? const [];

  @override
  Future<Entry?> findByWord(int deckId, String kanji, String reading) async =>
      entries
          .where(
            (entry) =>
                deckIds[entry.id] == deckId &&
                entry.kanji == kanji &&
                entry.reading == reading,
          )
          .firstOrNull;

  @override
  Future<Entry> add(
    int deckId,
    Entry entry,
    List<CardDirection> directions,
    DateTime now, {
    List<String> manualDecoys = const [],
  }) async {
    final saved = entry.withId(_nextId++);
    entries.add(saved);
    deckIds[saved.id] = deckId;
    _cards[saved.id] = directions;
    decoys[saved.id] = manualDecoys;
    return saved;
  }

  @override
  Future<void> update(
    int deckId,
    Entry entry,
    List<CardDirection> directions,
    DateTime now,
  ) async {
    final index = entries.indexWhere((stored) => stored.id == entry.id);
    if (index >= 0) entries[index] = entry;
    _cards[entry.id] = directions;
  }

  @override
  Future<void> delete(int entryId) async =>
      entries.removeWhere((entry) => entry.id == entryId);

  @override
  Future<List<EntryWithCards>> all(int deckId) async => [
    for (final entry in entries)
      if (deckIds[entry.id] == deckId)
        EntryWithCards(entry: entry, cards: const []),
  ];
}
