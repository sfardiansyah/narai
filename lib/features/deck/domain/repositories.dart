import '../../note/domain/card.dart';
import '../../settings/domain/settings.dart';
import 'deck.dart';

abstract interface class DeckRepository {
  /// Persists a named Deck with [language] and every direction enabled.
  Future<Deck> create({
    required String name,
    required GlossLanguage language,
    required DateTime now,
  });

  /// Every Deck with its entry count and the Cards review can present at [now].
  Future<List<DeckWithCounts>> all(
    DateTime now, {
    AppSettings settings = const AppSettings(),
  });

  Future<Deck?> byId(int id);

  /// Permanently removes the Deck with everything its Entries hold.
  Future<void> delete(int deckId);

  /// Saves the enabled [directions], adds the Cards existing Entries lack for
  /// them, and queues their missing Decoy Pools. Returns how many Cards were
  /// added.
  Future<int> saveEnabledDirections(
    int deckId,
    Set<CardDirection> directions,
    DateTime now,
  );
}
