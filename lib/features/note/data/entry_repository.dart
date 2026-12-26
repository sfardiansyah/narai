import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../deck/domain/gloss_language.dart';
import '../../decoy/domain/decoy_pool.dart';
import '../../decoy/domain/decoy_validator.dart';
import '../domain/card.dart';
import '../domain/entry.dart';
import '../domain/face.dart';
import '../domain/repositories.dart';
import 'entry_row.dart';

/// Removes the Entries matching [filter] and every row that belongs to them.
/// The LLM cache stays: it is kept per word, so adding one again is free.
Future<void> deleteEntries(
  AppDatabase db,
  Expression<bool> Function($EntriesTable entry) filter,
) => db.transaction(() async {
  final entries = db.selectOnly(db.entries)
    ..addColumns([db.entries.id])
    ..where(filter(db.entries));
  final pools = db.selectOnly(db.decoyPools)
    ..addColumns([db.decoyPools.id])
    ..where(db.decoyPools.entryId.isInQuery(entries));
  final cards = db.selectOnly(db.cards)
    ..addColumns([db.cards.id])
    ..where(db.cards.entryId.isInQuery(entries));

  await (db.delete(
    db.decoyReports,
  )..where((report) => report.poolId.isInQuery(pools))).go();
  await (db.delete(
    db.decoyPools,
  )..where((pool) => pool.entryId.isInQuery(entries))).go();
  await (db.delete(
    db.reviewLogs,
  )..where((log) => log.cardId.isInQuery(cards))).go();
  await (db.delete(
    db.cards,
  )..where((card) => card.entryId.isInQuery(entries))).go();
  await (db.delete(
    db.generationJobs,
  )..where((job) => job.entryId.isInQuery(entries))).go();
  await (db.delete(db.entries)..where(filter)).go();
});

class DriftEntryRepository implements EntryRepository {
  const DriftEntryRepository(this.db);

  final AppDatabase db;

  @override
  Future<Entry?> findByWord(int deckId, String kanji, String reading) async {
    final row =
        await (db.select(db.entries)..where(
              (entry) =>
                  entry.deckId.equals(deckId) &
                  entry.kanji.equals(kanji) &
                  entry.reading.equals(reading),
            ))
            .getSingleOrNull();
    if (row == null) return null;

    return entryFromRow(row, await _languageFor(deckId));
  }

  @override
  Future<Entry> add(
    int deckId,
    Entry entry,
    List<CardDirection> directions,
    DateTime now, {
    List<String> manualDecoys = const [],
  }) {
    return db.transaction(() async {
      final id = await db
          .into(db.entries)
          .insert(
            EntriesCompanion.insert(
              deckId: Value(deckId),
              writing: entry.writingType.name,
              kanji: entry.kanji,
              kanjiEnabled: Value(entry.kanjiEnabled),
              reading: entry.reading,
              gloss: entry.gloss,
              pos: Value(
                entry.partOfSpeech.isEmpty
                    ? null
                    : entry.partOfSpeech.join(','),
              ),
              exampleJa: Value(
                entry.exampleJa.isEmpty ? null : entry.exampleJa,
              ),
              exampleTr: Value(
                entry.exampleTr.isEmpty ? null : entry.exampleTr,
              ),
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

      final decoys = _cleanDecoys(manualDecoys, entry.gloss);
      if (decoys.isNotEmpty) {
        await db
            .into(db.decoyPools)
            .insert(
              DecoyPoolsCompanion.insert(
                entryId: id,
                face: Face.gloss.name,
                lang: Value(entry.glossLanguage.name),
                items: jsonEncode(decoys),
                status: Value(decoys.length == 3 ? 'ready' : 'pending'),
                source: const Value('manual'),
                updatedAt: now,
              ),
            );
      }

      final answerFaces = {
        for (final direction in directions) direction.answer,
      };
      final pending = [
        for (final face in answerFaces)
          if (face != Face.gloss || decoys.length < 3) face,
      ];
      if (pending.isNotEmpty) {
        await db
            .into(db.generationJobs)
            .insert(
              GenerationJobsCompanion.insert(
                entryId: id,
                faces: pending.map((face) => face.name).join(','),
              ),
            );
      }

      return entry.withId(id);
    });
  }

  List<String> _cleanDecoys(List<String> decoys, String gloss) =>
      const DecoyValidator().valid(
        face: Face.gloss,
        answer: gloss,
        candidates: decoys,
      );

  @override
  Future<void> update(
    int deckId,
    Entry entry,
    List<CardDirection> directions,
    DateTime now,
  ) {
    return db.transaction(() async {
      await (db.update(db.entries)..where(
            (row) => row.id.equals(entry.id) & row.deckId.equals(deckId),
          ))
          .write(
            EntriesCompanion(
              writing: Value(entry.writingType.name),
              kanji: Value(entry.kanji),
              kanjiEnabled: Value(entry.kanjiEnabled),
              reading: Value(entry.reading),
              gloss: Value(entry.gloss),
              pos: Value(
                entry.partOfSpeech.isEmpty
                    ? null
                    : entry.partOfSpeech.join(','),
              ),
              exampleJa: Value(
                entry.exampleJa.isEmpty ? null : entry.exampleJa,
              ),
              exampleTr: Value(
                entry.exampleTr.isEmpty ? null : entry.exampleTr,
              ),
            ),
          );

      final existing = await (db.select(
        db.cards,
      )..where((card) => card.entryId.equals(entry.id))).get();
      final desired = directions.toSet();
      final present = <CardDirection, CardRow>{};
      for (final row in existing) {
        final direction = CardDirection(
          Face.values.byName(row.promptFace),
          Face.values.byName(row.answerFace),
        );
        present.putIfAbsent(direction, () => row);
        if (desired.contains(direction)) continue;
        // Reviewed Cards keep their Review log and schedule; only an
        // unreviewed Card whose direction no longer exists may be removed.
        final reviewed =
            await (db.select(db.reviewLogs)
                  ..where((log) => log.cardId.equals(row.id))
                  ..limit(1))
                .getSingleOrNull();
        if (reviewed == null) {
          await (db.delete(
            db.cards,
          )..where((card) => card.id.equals(row.id))).go();
        }
      }
      for (final direction in desired) {
        if (present.containsKey(direction)) continue;
        await db
            .into(db.cards)
            .insert(
              CardsCompanion.insert(
                entryId: entry.id,
                promptFace: direction.prompt.name,
                answerFace: direction.answer.name,
                due: now,
              ),
            );
      }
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
    final poolRows = await db.select(db.decoyPools).get();
    final failedJobs = await (db.select(
      db.generationJobs,
    )..where((job) => job.status.equals('failed'))).get();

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
    final poolByEntryFace = {
      for (final row in poolRows)
        (row.entryId, Face.values.byName(row.face)): row,
    };
    final failedByEntry = <int, Set<Face>>{};
    for (final row in poolRows) {
      if (row.status == DecoyPoolStatus.failed.stored) {
        failedByEntry
            .putIfAbsent(row.entryId, () => <Face>{})
            .add(Face.values.byName(row.face));
      }
    }
    for (final job in failedJobs) {
      for (final name in job.faces.split(',')) {
        final face = Face.values.asNameMap()[name];
        if (face == null) continue;
        final pool = poolByEntryFace[(job.entryId, face)];
        // A ready pool is already usable; its failed upgrade is not a failure
        // the user needs to act on.
        if (pool?.status == DecoyPoolStatus.ready.stored) continue;
        failedByEntry.putIfAbsent(job.entryId, () => <Face>{}).add(face);
      }
    }

    return [
      for (final row in entryRows)
        EntryWithCards(
          entry: entryFromRow(row, language),
          cards: cardsByEntry[row.id] ?? const [],
          failedPools: failedByEntry[row.id] ?? const {},
        ),
    ];
  }

  @override
  Future<void> delete(int entryId) =>
      deleteEntries(db, (entry) => entry.id.equals(entryId));

  Future<GlossLanguage> _languageFor(int deckId) async {
    final deck = await (db.select(
      db.decks,
    )..where((deck) => deck.id.equals(deckId))).getSingle();
    return GlossLanguage.values.byName(deck.glossLang);
  }
}
