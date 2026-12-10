import '../../note/domain/card.dart';
import 'deck.dart';

abstract interface class DeckRepository {
  /// Persists a named Deck with [language] and every direction enabled.
  Future<Deck> create({
    required String name,
    required GlossLanguage language,
    required DateTime now,
  });

  /// Every Deck with its entry count and the Cards due at [now].
  Future<List<DeckWithCounts>> all(DateTime now);

  Future<Deck?> byId(int id);

  Future<void> saveEnabledDirections(int deckId, Set<CardDirection> directions);
}
