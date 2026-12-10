import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../deck/domain/gloss_language.dart';
import '../domain/card.dart';
import '../domain/entry.dart';
import '../domain/face.dart';
import '../domain/repositories.dart';

class DriftEntryRepository implements EntryRepository {
  const DriftEntryRepository(this.db);

  final AppDatabase db;

  @override
  Future<Entry?> findByKanji(int deckId, String kanji) async {
    final row =
        await (db.select(db.entries)..where(
              (entry) =>
                  entry.deckId.equals(deckId) & entry.kanji.equals(kanji),
            ))
            .getSingleOrNull();
    if (row == null) return null;

    return _toEntry(row, await _languageFor(deckId));
  }

  @override
  Future<Entry> add(
    int deckId,
    Entry entry,
    List<CardDirection> directions,
    DateTime now,
  ) {
    return db.transaction(() async {
      final id = await db
          .into(db.entries)
          .insert(
            EntriesCompanion.insert(
              deckId: Value(deckId),
              writing: writingTypeFor(entry.kanji).name,
              kanji: entry.kanji,
              reading: entry.reading,
              gloss: entry.gloss,
              createdAt: now,
            ),
          );

      for (final direction in directions) {
        await db
            .into(db.cards)
            .insert(
              CardsCompanion.insert(
                entryId: id,
                promptFace: direction.prompt.name,
                answerFace: direction.answer.name,
                due: now,
              ),
            );
      }

      return entry.withId(id);
    });
  }

  @override
  Future<List<EntryWithCards>> all(int deckId) async {
    final language = await _languageFor(deckId);
    final entryRows =
        await (db.select(db.entries)
              ..where((entry) => entry.deckId.equals(deckId))
              ..orderBy([(entry) => OrderingTerm.desc(entry.createdAt)]))
            .get();
    final cardRows = await (db.select(
      db.cards,
    )..orderBy([(card) => OrderingTerm.asc(card.id)])).get();

    final cardsByEntry = <int, List<Card>>{};
    for (final row in cardRows) {
      cardsByEntry
          .putIfAbsent(row.entryId, () => [])
          .add(
            Card(
              id: row.id,
              entryId: row.entryId,
              promptFace: Face.values.byName(row.promptFace),
              answerFace: Face.values.byName(row.answerFace),
            ),
          );
    }

    return [
      for (final row in entryRows)
        EntryWithCards(
          entry: _toEntry(row, language),
          cards: cardsByEntry[row.id] ?? const [],
        ),
    ];
  }

  Future<GlossLanguage> _languageFor(int deckId) async {
    final deck = await (db.select(
      db.decks,
    )..where((deck) => deck.id.equals(deckId))).getSingle();
    return GlossLanguage.values.byName(deck.glossLang);
  }

  Entry _toEntry(EntryRow row, GlossLanguage language) => Entry(
    id: row.id,
    kanji: row.kanji,
    reading: row.reading,
    gloss: row.gloss,
    glossLanguage: language,
  );
}
