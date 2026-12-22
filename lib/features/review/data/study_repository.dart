import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../deck/domain/deck.dart';
import '../../decoy/domain/decoy_set.dart';
import '../../note/domain/card.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import '../domain/repositories.dart';

class DriftStudyRepository implements StudyRepository {
  const DriftStudyRepository(this.db);

  final AppDatabase db;

  @override
  Future<Card?> nextDueCard(
    DateTime now, {
    int? deckId,
    Set<int> skip = const {},
  }) async {
    final cards = await _due(
      now,
      deckId: deckId,
      skip: skip,
      limit: 1,
      randomOrder: true,
    );
    return cards.firstOrNull;
  }

  @override
  Future<List<Card>> dueCards(DateTime now, {int? deckId}) =>
      _due(now, deckId: deckId);

  /// The eligible due Cards in due order, or in random order when
  /// [randomOrder] is set; [limit] applies after ordering.
  Future<List<Card>> _due(
    DateTime now, {
    int? deckId,
    Set<int> skip = const {},
    int? limit,
    bool randomOrder = false,
  }) async {
    final query =
        db.select(db.cards).join([
            innerJoin(
              db.decoyPools,
              db.decoyPools.entryId.equalsExp(db.cards.entryId) &
                  db.decoyPools.face.equalsExp(db.cards.answerFace) &
                  db.decoyPools.status.equals('ready'),
            ),
            innerJoin(db.entries, db.entries.id.equalsExp(db.cards.entryId)),
            innerJoin(db.decks, db.decks.id.equalsExp(db.entries.deckId)),
          ])
          ..where(
            db.cards.due.isSmallerOrEqualValue(now) &
                db.cards.suspended.equals(false) &
                _enabledDirection(),
          )
          ..orderBy([
            randomOrder
                ? OrderingTerm.random()
                : OrderingTerm.asc(db.cards.due),
          ]);
    if (deckId != null) {
      query.where(db.entries.deckId.equals(deckId));
    }
    if (skip.isNotEmpty) {
      query.where(db.cards.id.isNotIn(skip));
    }
    if (limit != null) {
      query.limit(limit);
    }
    final rows = await query.get();
    return [for (final row in rows) _toCard(row.readTable(db.cards))];
  }

  @override
  Future<List<Card>> cardsForEntry(int entryId) async {
    final rows = await (db.select(db.cards).join([
      innerJoin(db.entries, db.entries.id.equalsExp(db.cards.entryId)),
      innerJoin(db.decks, db.decks.id.equalsExp(db.entries.deckId)),
    ])..where(db.cards.entryId.equals(entryId) & _enabledDirection())).get();
    return [for (final row in rows) _toCard(row.readTable(db.cards))];
  }

  @override
  Future<int> dueCount(DateTime now, {int? deckId}) async {
    final count = db.cards.id.count();
    final query =
        db.selectOnly(db.cards).join([
            innerJoin(
              db.decoyPools,
              db.decoyPools.entryId.equalsExp(db.cards.entryId) &
                  db.decoyPools.face.equalsExp(db.cards.answerFace) &
                  db.decoyPools.status.equals('ready'),
            ),
            innerJoin(db.entries, db.entries.id.equalsExp(db.cards.entryId)),
            innerJoin(db.decks, db.decks.id.equalsExp(db.entries.deckId)),
          ])
          ..addColumns([count])
          ..where(
            db.cards.due.isSmallerOrEqualValue(now) &
                db.cards.suspended.equals(false) &
                _enabledDirection(),
          );
    if (deckId != null) {
      query.where(db.entries.deckId.equals(deckId));
    }
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  @override
  Future<bool> hasReviews(int entryId) async {
    final row =
        await (db.select(db.reviewLogs).join([
                innerJoin(
                  db.cards,
                  db.cards.id.equalsExp(db.reviewLogs.cardId),
                ),
              ])
              ..where(db.cards.entryId.equals(entryId))
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  @override
  Future<Card?> cardById(int id) async {
    final row = await (db.select(
      db.cards,
    )..where((card) => card.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toCard(row);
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
      exampleJa: row.exampleJa,
      exampleTr: row.exampleTr,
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

  /// Keeps Cards from directions the Deck has disabled. Legacy empty
  /// direction settings mean every direction is enabled.
  Expression<bool> _enabledDirection() {
    var enabled =
        db.decks.enabledDirections.equals('') |
        db.decks.enabledDirections.equals('[]');
    for (final direction in allCardDirections) {
      enabled =
          enabled |
          (db.cards.promptFace.equals(direction.prompt.name) &
              db.cards.answerFace.equals(direction.answer.name) &
              db.decks.enabledDirections.like(
                '%"${direction.prompt.name}:${direction.answer.name}"%',
              ));
    }
    return enabled;
  }

  Card _toCard(CardRow row) => Card(
    id: row.id,
    entryId: row.entryId,
    promptFace: Face.values.byName(row.promptFace),
    answerFace: Face.values.byName(row.answerFace),
    due: row.due,
    stability: row.stability,
    difficulty: row.difficulty,
    state: CardState.fromStored(row.state),
    lastReviewedAt: row.lastReview,
    reps: row.reps,
    lapses: row.lapses,
    buriedUntil: row.buriedUntil,
    suspended: row.suspended,
    revisitPending: row.revisitPending,
  );
}
