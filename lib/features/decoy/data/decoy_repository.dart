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
  int get dataGeneration => db.dataGeneration;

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
  Future<bool> savePool({
    required int entryId,
    required Face answerFace,
    required String lang,
    required List<String> decoys,
    required DecoyPoolStatus status,
    required String source,
    required String promptVersion,
    required DateTime now,
    String? replaceSource,
    int? expectedGeneration,
    Entry? expectedEntry,
  }) => db.transaction(() async {
    if (expectedGeneration != null && db.dataGeneration != expectedGeneration) {
      return false;
    }
    if (expectedEntry != null) {
      final stored = await (db.select(
        db.entries,
      )..where((entry) => entry.id.equals(entryId))).getSingleOrNull();
      if (stored == null ||
          stored.kanji != expectedEntry.kanji ||
          stored.reading != expectedEntry.reading ||
          stored.gloss != expectedEntry.gloss) {
        return false;
      }
    }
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
      final statement = db.update(db.decoyPools);
      statement.where((pool) {
        final matches = pool.id.equals(existing.id);
        return replaceSource == null
            ? matches
            : matches & pool.source.equals(replaceSource);
      });
      return await statement.write(values) > 0;
    }
    if (replaceSource != null) return false;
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
    return true;
  });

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
          exampleJa: row.exampleJa,
          exampleTr: row.exampleTr,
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
        exampleJa: row.exampleJa,
        exampleTr: row.exampleTr,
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
  Future<void> enqueueJob(
    int entryId,
    List<Face> faces, {
    int? expectedGeneration,
  }) {
    if (expectedGeneration != null && db.dataGeneration != expectedGeneration) {
      return Future.value();
    }
    return db
        .into(db.generationJobs)
        .insert(
          GenerationJobsCompanion.insert(
            entryId: entryId,
            faces: faces.map((face) => face.name).join(','),
          ),
        );
  }

  @override
  Future<void> updateJob({
    required int id,
    required List<Face> faces,
    required String status,
    required int attempts,
    DateTime? nextRetryAt,
    int? expectedGeneration,
  }) {
    if (expectedGeneration != null && db.dataGeneration != expectedGeneration) {
      return Future.value();
    }
    return (db.update(
      db.generationJobs,
    )..where((job) => job.id.equals(id))).write(
      GenerationJobsCompanion(
        faces: Value(faces.map((face) => face.name).join(',')),
        status: Value(status),
        attempts: Value(attempts),
        nextRetryAt: Value(nextRetryAt),
      ),
    );
  }

  @override
  Future<void> clearRetryWaits() =>
      (db.update(
        db.generationJobs,
      )..where((job) => job.nextRetryAt.isNotNull())).write(
        const GenerationJobsCompanion(
          status: Value('pending'),
          attempts: Value(0),
          nextRetryAt: Value(null),
        ),
      );

  @override
  Future<List<GenerationJob>> dueJobs(DateTime now) async {
    // Versions up to 0.2.1 stored `paused` when the daily cap was reached.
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
  Future<List<DecoyUpgradeTarget>> upgradeTargets({
    required DateTime now,
    int limit = 20,
  }) async {
    final rows =
        await (db.select(db.decoyPools)..where(
              (pool) =>
                  (pool.source.equals(DecoySources.fallback) &
                      pool.face.isIn([Face.gloss.name, Face.kanji.name])) |
                  (pool.source.equals(DecoySources.dictionary) &
                      pool.face.equals(Face.kanji.name)),
            ))
            .get();
    final targets = <DecoyUpgradeTarget>[];
    for (final row in rows) {
      final context = await entryContext(row.entryId);
      if (context == null) continue;
      final retryAt = (await jobFor(row.entryId))?.nextRetryAt;
      if (retryAt != null && retryAt.isAfter(now)) continue;
      targets.add(
        DecoyUpgradeTarget(
          entry: context.entry,
          deckId: context.deckId,
          pool: _toPool(row),
        ),
      );
      if (targets.length == limit) break;
    }
    return targets;
  }

  @override
  Future<DateTime?> nextUpgradeRetryAt() async {
    final rows =
        await (db.select(db.decoyPools)..where(
              (pool) =>
                  (pool.source.equals(DecoySources.fallback) &
                      pool.face.isIn([Face.gloss.name, Face.kanji.name])) |
                  (pool.source.equals(DecoySources.dictionary) &
                      pool.face.equals(Face.kanji.name)),
            ))
            .get();
    DateTime? earliest;
    for (final row in rows) {
      final retryAt = (await jobFor(row.entryId))?.nextRetryAt;
      if (retryAt == null) continue;
      if (earliest == null || retryAt.isBefore(earliest)) earliest = retryAt;
    }
    return earliest;
  }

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
