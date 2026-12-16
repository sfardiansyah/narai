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

    return Entry.fromStored(
      id: row.id,
      kanji: row.kanji,
      reading: row.reading,
      gloss: row.gloss,
      glossLanguage: await _languageFor(deckId),
      writing: row.writing,
      kanjiEnabled: row.kanjiEnabled,
      pos: row.pos,
      exampleJa: row.exampleJa,
      exampleTr: row.exampleTr,
    );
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
        // A ready manual or LLM pool is already usable; its stale job is not
        // a failure the user needs to act on.
        if (pool != null &&
            pool.status == DecoyPoolStatus.ready.stored &&
            pool.source != DecoySources.fallback) {
          continue;
        }
        failedByEntry.putIfAbsent(job.entryId, () => <Face>{}).add(face);
      }
    }

    return [
      for (final row in entryRows)
        EntryWithCards(
          entry: Entry.fromStored(
            id: row.id,
            kanji: row.kanji,
            reading: row.reading,
            gloss: row.gloss,
            glossLanguage: language,
            writing: row.writing,
            kanjiEnabled: row.kanjiEnabled,
            pos: row.pos,
            exampleJa: row.exampleJa,
            exampleTr: row.exampleTr,
          ),
          cards: cardsByEntry[row.id] ?? const [],
          failedPools: failedByEntry[row.id] ?? const {},
        ),
    ];
  }

  Future<GlossLanguage> _languageFor(int deckId) async {
    final deck = await (db.select(
      db.decks,
    )..where((deck) => deck.id.equals(deckId))).getSingle();
    return GlossLanguage.values.byName(deck.glossLang);
  }
}
