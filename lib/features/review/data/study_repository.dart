import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../deck/domain/gloss_language.dart';
import '../../decoy/domain/decoy_set.dart';
import '../../note/domain/card.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import '../domain/repositories.dart';

class DriftStudyRepository implements StudyRepository {
  const DriftStudyRepository(this.db);

  final AppDatabase db;

  @override
  Future<Card?> nextDueCard(DateTime now, {int? deckId}) async {
    final query =
        db.select(db.cards).join([
            innerJoin(
              db.decoyPools,
              db.decoyPools.entryId.equalsExp(db.cards.entryId) &
                  db.decoyPools.face.equalsExp(db.cards.answerFace) &
                  db.decoyPools.status.equals('ready'),
            ),
            innerJoin(db.entries, db.entries.id.equalsExp(db.cards.entryId)),
          ])
          ..where(db.cards.due.isSmallerOrEqualValue(now))
          ..orderBy([OrderingTerm.asc(db.cards.due)])
          ..limit(1);
    if (deckId != null) {
      query.where(db.entries.deckId.equals(deckId));
    }
    final row = await query.getSingleOrNull();
    if (row == null) return null;

    final card = row.readTable(db.cards);
    return Card(
      id: card.id,
      entryId: card.entryId,
      promptFace: Face.values.byName(card.promptFace),
      answerFace: Face.values.byName(card.answerFace),
      stability: card.stability,
      difficulty: card.difficulty,
      state: CardState.fromStored(card.state),
      lastReviewedAt: card.lastReview,
    );
  }

  @override
  Future<Entry?> entryById(int id) async {
    final row = await (db.select(
      db.entries,
    )..where((entry) => entry.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final deckId = row.deckId;
    if (deckId == null) return null;
    final deck = await (db.select(
      db.decks,
    )..where((deck) => deck.id.equals(deckId))).getSingle();

    return Entry.fromStored(
      id: row.id,
      kanji: row.kanji,
      reading: row.reading,
      gloss: row.gloss,
      glossLanguage: GlossLanguage.values.byName(deck.glossLang),
      writing: row.writing,
      kanjiEnabled: row.kanjiEnabled,
      pos: row.pos,
    );
  }

  @override
  Future<DecoySet?> decoySetFor(int entryId, Face answerFace) async {
    final pool =
        await (db.select(db.decoyPools)
              ..where(
                (pool) =>
                    pool.entryId.equals(entryId) &
                    pool.face.equals(answerFace.name) &
                    pool.status.equals('ready'),
              )
              ..orderBy([(pool) => OrderingTerm.asc(pool.lang)])
              ..limit(1))
            .getSingleOrNull();
    if (pool == null) return null;

    return DecoySet(
      id: pool.id,
      entryId: pool.entryId,
      answerFace: Face.values.byName(pool.face),
      decoys: (jsonDecode(pool.items) as List).cast<String>(),
    );
  }
}
