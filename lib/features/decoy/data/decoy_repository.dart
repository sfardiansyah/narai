import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../deck/domain/gloss_language.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import '../domain/decoy_pool.dart';
import '../domain/generation_job.dart';
import '../domain/repositories.dart';

class DriftDecoyRepository implements DecoyRepository {
  const DriftDecoyRepository(this.db);

  final AppDatabase db;

  @override
  Future<DecoyPool?> poolFor(int entryId, Face answerFace) async {
    final row =
        await (db.select(db.decoyPools)
              ..where(
                (pool) =>
                    pool.entryId.equals(entryId) &
                    pool.face.equals(answerFace.name),
              )
              ..orderBy([(pool) => OrderingTerm.asc(pool.lang)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : _toPool(row);
  }

  @override
  Future<void> savePool({
    required int entryId,
    required Face answerFace,
    required String lang,
    required List<String> decoys,
    required DecoyPoolStatus status,
    required String source,
    required String promptVersion,
    required DateTime now,
  }) async {
    final existing = await poolFor(entryId, answerFace);
    final values = DecoyPoolsCompanion(
      lang: Value(lang),
      items: Value(jsonEncode(decoys)),
      status: Value(status.stored),
      source: Value(source),
      promptVersion: Value(promptVersion),
      updatedAt: Value(now),
    );
    if (existing != null) {
      await (db.update(
        db.decoyPools,
      )..where((pool) => pool.id.equals(existing.id))).write(values);
      return;
    }
    await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: entryId,
            face: answerFace.name,
            lang: Value(lang),
            items: jsonEncode(decoys),
            status: Value(status.stored),
            source: Value(source),
            promptVersion: Value(promptVersion),
            updatedAt: now,
          ),
        );
  }

  @override
  Future<void> report(int poolId, String item, DateTime now) => db
      .into(db.decoyReports)
      .insert(
        DecoyReportsCompanion.insert(
          poolId: poolId,
          item: item,
          reportedAt: now,
        ),
      );

  @override
  Future<List<String>> reportedItems(int poolId) async {
    final rows = await (db.select(
      db.decoyReports,
    )..where((report) => report.poolId.equals(poolId))).get();
    return [for (final row in rows) row.item];
  }

  @override
  Future<List<Entry>> entriesInDeck(int deckId) async {
    final language = await _languageFor(deckId);
    final rows = await (db.select(
      db.entries,
    )..where((entry) => entry.deckId.equals(deckId))).get();
    return [
      for (final row in rows)
        Entry.fromStored(
          id: row.id,
          kanji: row.kanji,
          reading: row.reading,
          gloss: row.gloss,
          glossLanguage: language,
          writing: row.writing,
          kanjiEnabled: row.kanjiEnabled,
          pos: row.pos,
        ),
    ];
  }

  @override
  Future<Set<Face>> answerFacesFor(int entryId) async {
    final rows = await (db.select(
      db.cards,
    )..where((card) => card.entryId.equals(entryId))).get();
    return {for (final row in rows) Face.values.byName(row.answerFace)};
  }

  @override
  Future<EntryWithDeck?> entryContext(int entryId) async {
    final row = await (db.select(
      db.entries,
    )..where((entry) => entry.id.equals(entryId))).getSingleOrNull();
    if (row == null) return null;
    final deckId = row.deckId;
    if (deckId == null) return null;
    final language = await _languageFor(deckId);
    return EntryWithDeck(
      entry: Entry.fromStored(
        id: row.id,
        kanji: row.kanji,
        reading: row.reading,
        gloss: row.gloss,
        glossLanguage: language,
        writing: row.writing,
        kanjiEnabled: row.kanjiEnabled,
        pos: row.pos,
      ),
      deckId: deckId,
    );
  }

  @override
  Future<GenerationJob?> jobFor(int entryId) async {
    final row =
        await (db.select(db.generationJobs)
              ..where((job) => job.entryId.equals(entryId))
              ..orderBy([(job) => OrderingTerm.desc(job.id)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : _toJob(row);
  }

  @override
  Future<void> enqueueJob(int entryId, List<Face> faces) => db
      .into(db.generationJobs)
      .insert(
        GenerationJobsCompanion.insert(
          entryId: entryId,
          faces: faces.map((face) => face.name).join(','),
        ),
      );

  @override
  Future<void> updateJob({
    required int id,
    required List<Face> faces,
    required String status,
    required int attempts,
    DateTime? nextRetryAt,
  }) => (db.update(db.generationJobs)..where((job) => job.id.equals(id))).write(
    GenerationJobsCompanion(
      faces: Value(faces.map((face) => face.name).join(',')),
      status: Value(status),
      attempts: Value(attempts),
      nextRetryAt: Value(nextRetryAt),
    ),
  );

  @override
  Future<List<GenerationJob>> dueJobs(DateTime now) async {
    final rows =
        await (db.select(db.generationJobs)..where(
              (job) =>
                  job.status.isIn(const ['pending', 'failed', 'paused']) &
                  (job.nextRetryAt.isNull() |
                      job.nextRetryAt.isSmallerOrEqualValue(now)),
            ))
            .get();
    return [for (final row in rows) _toJob(row)];
  }

  @override
  Future<void> pauseJobs(DateTime until) =>
      (db.update(
        db.generationJobs,
      )..where((job) => job.status.isIn(const ['pending', 'failed']))).write(
        GenerationJobsCompanion(
          status: const Value('paused'),
          nextRetryAt: Value(until),
        ),
      );

  Future<GlossLanguage> _languageFor(int deckId) async {
    final deck = await (db.select(
      db.decks,
    )..where((deck) => deck.id.equals(deckId))).getSingle();
    return GlossLanguage.values.byName(deck.glossLang);
  }

  DecoyPool _toPool(DecoyPoolRow row) => DecoyPool(
    id: row.id,
    entryId: row.entryId,
    answerFace: Face.values.byName(row.face),
    lang: row.lang,
    decoys: (jsonDecode(row.items) as List).cast<String>(),
    status: DecoyPoolStatus.fromStored(row.status),
    source: row.source,
    promptVersion: row.promptVersion,
  );

  GenerationJob _toJob(GenerationJobRow row) => GenerationJob(
    id: row.id,
    entryId: row.entryId,
    faces: [
      for (final name in row.faces.split(',')) ?Face.values.asNameMap()[name],
    ],
    attempts: row.attempts,
    nextRetryAt: row.nextRetryAt,
    status: row.status,
  );
}
