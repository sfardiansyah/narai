import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/review/domain/build_session.dart';
import 'package:narai/features/settings/domain/settings.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;
  late DriftEntryRepository entries;
  late DriftStudyRepository study;
  final now = DateTime.utc(2026, 12, 8, 10);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    entries = DriftEntryRepository(db);
    study = DriftStudyRepository(db);
  });

  tearDown(() => db.close());

  test('a Card is offered once its Decoy Pool is ready', () async {
    final deck = await seedDeck(db);
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(
      deck.id,
      entry,
      materialiseCards(entry),
      now,
    );

    expect((await study.dueCards(now)).firstOrNull, isNull);

    final poolId = await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: saved.id,
            face: 'gloss',
            items: jsonEncode(['anjing', 'burung', 'ikan']),
            source: const Value('test'),
            updatedAt: now,
          ),
        );

    expect((await study.dueCards(now)).firstOrNull, isNull);

    await (db.update(db.decoyPools)..where((pool) => pool.id.equals(poolId)))
        .write(const DecoyPoolsCompanion(status: Value('ready')));

    final card = (await study.dueCards(now)).firstOrNull;
    expect(card, isNotNull);
    expect(card!.answerFace, Face.gloss);
  });

  test(
    'legacy bury timestamps are ignored and suspended Cards are hidden',
    () async {
      await seedReviewableEntry(db);
      final card = (await db.select(db.cards).get()).single;
      final at = DateTime.now();

      await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
        CardsCompanion(buriedUntil: Value(at.add(const Duration(hours: 2)))),
      );
      expect((await study.dueCards(at)).firstOrNull, isNotNull);
      expect(await study.dueCards(at), hasLength(1));

      await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
        const CardsCompanion(suspended: Value(true)),
      );
      expect((await study.dueCards(at)).firstOrNull, isNull);
      expect(await study.dueCards(at), isEmpty);
    },
  );

  test('shuffled due Cards come in varying order', () async {
    for (var i = 0; i < 4; i++) {
      await seedReviewableEntry(db);
    }

    final first = <int>{};
    for (var i = 0; i < 20; i++) {
      final cards = await study.dueCards(DateTime.now(), shuffled: true);
      expect(cards, hasLength(4));
      first.add(cards.first.id);
    }
    expect(first.length, greaterThan(1));
  });

  test('dueCards returns every ready Card due at or before now', () async {
    await seedReviewableEntry(db);
    await seedReviewableEntry(db);

    final cards = await study.dueCards(DateTime.now());

    expect(cards, hasLength(2));
    expect(cards.every((card) => card.answerFace == Face.gloss), isTrue);
  });

  test('disabled directions are hidden from due queries and counts', () async {
    final deck = await seedDeck(db);
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(
      deck.id,
      entry,
      materialiseCards(entry),
      now,
    );
    for (final face in Face.values) {
      await db
          .into(db.decoyPools)
          .insert(
            DecoyPoolsCompanion.insert(
              entryId: saved.id,
              face: face.name,
              items: jsonEncode(['a', 'b', 'c']),
              status: const Value('ready'),
              updatedAt: now,
            ),
          );
    }
    final kept = {
      const CardDirection(Face.kanji, Face.gloss),
      const CardDirection(Face.gloss, Face.kanji),
    };
    await DriftDeckRepository(db).saveEnabledDirections(deck.id, kept, now);

    final due = await study.dueCards(now);
    final stored = await study.cardsForEntry(saved.id);
    expect(due, hasLength(2));
    expect(
      due
          .map((card) => CardDirection(card.promptFace, card.answerFace))
          .toSet(),
      kept,
    );
    expect(
      stored
          .map((card) => CardDirection(card.promptFace, card.answerFace))
          .toSet(),
      kept,
    );
    final next = (await study.dueCards(now)).firstOrNull;
    expect(kept, contains(CardDirection(next!.promptFace, next.answerFace)));
  });

  test('Cards of a Face the Entry no longer studies are hidden', () async {
    final deck = await seedDeck(db);
    Entry word({required int id, required bool kanjiEnabled}) => Entry(
      id: id,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
      writingType: WritingType.kana,
      kanjiEnabled: kanjiEnabled,
    );
    final studied = word(id: 0, kanjiEnabled: true);
    final saved = await entries.add(
      deck.id,
      studied,
      materialiseCards(studied),
      now,
    );
    for (final face in Face.values) {
      await db
          .into(db.decoyPools)
          .insert(
            DecoyPoolsCompanion.insert(
              entryId: saved.id,
              face: face.name,
              items: jsonEncode(['a', 'b', 'c']),
              status: const Value('ready'),
              updatedAt: now,
            ),
          );
    }
    for (final card in await db.select(db.cards).get()) {
      await db
          .into(db.reviewLogs)
          .insert(
            ReviewLogsCompanion.insert(
              cardId: card.id,
              grade: 'good',
              correct: true,
              chosenOption: 'a',
              responseMs: 900,
              reviewedAt: now,
            ),
          );
    }
    expect(await study.dueCards(now), hasLength(6));

    Future<void> setKanji(bool enabled) {
      final entry = word(id: saved.id, kanjiEnabled: enabled);
      return entries.update(deck.id, entry, materialiseCards(entry), now);
    }

    await setKanji(false);
    for (final cards in [
      await study.dueCards(now),
      await study.cardsForEntry(saved.id),
    ]) {
      expect(
        {for (final c in cards) CardDirection(c.promptFace, c.answerFace)},
        {
          const CardDirection(Face.reading, Face.gloss),
          const CardDirection(Face.gloss, Face.reading),
        },
      );
    }

    await setKanji(true);
    expect(await study.dueCards(now), hasLength(6));
    expect(await db.select(db.reviewLogs).get(), hasLength(6));
  });

  test('disabled recognition Cards do not block a production unlock', () async {
    final deck = await seedDeck(db);
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(
      deck.id,
      entry,
      materialiseCards(entry),
      now,
    );
    for (final face in Face.values) {
      await db
          .into(db.decoyPools)
          .insert(
            DecoyPoolsCompanion.insert(
              entryId: saved.id,
              face: face.name,
              items: jsonEncode(['a', 'b', 'c']),
              status: const Value('ready'),
              updatedAt: now,
            ),
          );
    }
    final cards = await db.select(db.cards).get();
    for (final card in cards) {
      final direction = CardDirection(
        Face.values.byName(card.promptFace),
        Face.values.byName(card.answerFace),
      );
      final stability = switch (direction) {
        const CardDirection(Face.kanji, Face.gloss) => 2.0,
        const CardDirection(Face.reading, Face.gloss) => 0.0,
        _ => null,
      };
      await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
        CardsCompanion(
          stability: Value(stability),
          due: Value(
            direction == const CardDirection(Face.kanji, Face.gloss)
                ? now.add(const Duration(days: 1))
                : now,
          ),
        ),
      );
    }
    final kept = {
      const CardDirection(Face.gloss, Face.kanji),
      const CardDirection(Face.kanji, Face.gloss),
    };
    await DriftDeckRepository(db).saveEnabledDirections(deck.id, kept, now);

    final built = await BuildSession(study)(
      now,
      settings: const AppSettings(unlockStability: 1),
    );

    expect(built?.card.promptFace, Face.gloss);
    expect(built?.card.answerFace, Face.kanji);
  });

  test('cardsForEntry returns every Card with its memory state', () async {
    await seedReviewableEntry(db);
    final card = (await db.select(db.cards).get()).single;

    await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
      const CardsCompanion(stability: Value(2.5)),
    );

    final cards = await study.cardsForEntry(card.entryId);
    expect(cards.single.stability, 2.5);
    expect(cards.single.due, isNotNull);
  });

  test('hasReviews is false until a Review Log exists', () async {
    await seedReviewableEntry(db);
    final card = (await db.select(db.cards).get()).single;

    expect(await study.hasReviews(card.entryId), isFalse);

    await db
        .into(db.reviewLogs)
        .insert(
          ReviewLogsCompanion.insert(
            cardId: card.id,
            grade: 'good',
            correct: true,
            chosenOption: 'kucing',
            responseMs: 500,
            reviewedAt: DateTime.now(),
          ),
        );

    expect(await study.hasReviews(card.entryId), isTrue);
  });

  test('a Deck id scopes the due Card to that Deck', () async {
    final indonesian = await seedDeck(db, name: 'Indonesian');
    final english = await seedDeck(
      db,
      name: 'English',
      language: GlossLanguage.en,
    );

    Future<Card> addDueCard(Deck deck, String kanji) async {
      const entry = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await entries.add(
        deck.id,
        Entry(
          id: 0,
          kanji: kanji,
          reading: entry.reading,
          gloss: entry.gloss,
          glossLanguage: deck.language,
        ),
        materialiseCards(entry),
        now,
      );
      await db
          .into(db.decoyPools)
          .insert(
            DecoyPoolsCompanion.insert(
              entryId: saved.id,
              face: Face.gloss.name,
              items: jsonEncode(['anjing', 'burung', 'ikan']),
              status: const Value('ready'),
              updatedAt: now,
            ),
          );
      final cards = await (db.select(
        db.cards,
      )..where((card) => card.entryId.equals(saved.id))).get();
      return Card(
        id: cards.first.id,
        entryId: cards.first.entryId,
        promptFace: Face.kanji,
        answerFace: Face.gloss,
      );
    }

    final indonesianCard = await addDueCard(indonesian, '猫');
    await addDueCard(english, '犬');

    final scoped = (await study.dueCards(
      now,
      deckId: indonesian.id,
    )).firstOrNull;

    expect(scoped?.entryId, indonesianCard.entryId);
    expect(
      (await study.entryById(scoped!.entryId))?.glossLanguage,
      GlossLanguage.id,
    );
  });
}
