import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../note/domain/card.dart';
import '../domain/deck.dart';
import '../domain/repositories.dart';

class DriftDeckRepository implements DeckRepository {
  const DriftDeckRepository(this.db);

  final AppDatabase db;

  @override
  Future<Deck> create({
    required String name,
    required GlossLanguage language,
    required DateTime now,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be blank');
    }

    final id = await db
        .into(db.decks)
        .insert(
          DecksCompanion.insert(
            name: trimmed,
            glossLang: language.name,
            enabledDirections: Value(encodeCardDirections(allCardDirections)),
            createdAt: now,
          ),
        );
    return Deck(
      id: id,
      name: trimmed,
      language: language,
      enabledDirections: allCardDirections.toSet(),
      createdAt: now,
    );
  }

  @override
  Future<List<DeckWithCounts>> all(DateTime now) async {
    final deckRows = await db.select(db.decks).get();
    final entryRows = await db.select(db.entries).get();
    final dueRows = await (db.select(
      db.cards,
    )..where((card) => card.due.isSmallerOrEqualValue(now))).get();

    final deckOfEntry = <int, int>{};
    final entriesPerDeck = <int, int>{};
    for (final entry in entryRows) {
      final deckId = entry.deckId;
      if (deckId == null) continue;
      deckOfEntry[entry.id] = deckId;
      entriesPerDeck.update(deckId, (count) => count + 1, ifAbsent: () => 1);
    }

    final duePerDeck = <int, int>{};
    for (final card in dueRows) {
      final deckId = deckOfEntry[card.entryId];
      if (deckId == null) continue;
      duePerDeck.update(deckId, (count) => count + 1, ifAbsent: () => 1);
    }

    return [
      for (final row in deckRows)
        DeckWithCounts(
          deck: _toDeck(row),
          entryCount: entriesPerDeck[row.id] ?? 0,
          dueCount: duePerDeck[row.id] ?? 0,
        ),
    ];
  }

  @override
  Future<Deck?> byId(int id) async {
    final row = await (db.select(
      db.decks,
    )..where((deck) => deck.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDeck(row);
  }

  @override
  Future<void> saveEnabledDirections(
    int deckId,
    Set<CardDirection> directions,
  ) {
    return (db.update(db.decks)..where((deck) => deck.id.equals(deckId))).write(
      DecksCompanion(
        enabledDirections: Value(encodeCardDirections(directions)),
      ),
    );
  }

  Deck _toDeck(DeckRow row) => Deck(
    id: row.id,
    name: row.name,
    language: GlossLanguage.values.byName(row.glossLang),
    enabledDirections: decodeCardDirections(row.enabledDirections).toSet(),
    createdAt: row.createdAt,
  );
}
