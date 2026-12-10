import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/features/deck/domain/deck.dart';
import 'package:seikai/features/note/data/entry_repository.dart';
import 'package:seikai/features/note/domain/card.dart';
import 'package:seikai/features/note/domain/entry.dart';
import 'package:seikai/features/note/domain/face.dart';
import 'package:seikai/features/review/data/study_repository.dart';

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

    expect(await study.nextDueCard(now), isNull);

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

    expect(await study.nextDueCard(now), isNull);

    await (db.update(db.decoyPools)..where((pool) => pool.id.equals(poolId)))
        .write(const DecoyPoolsCompanion(status: Value('ready')));

    final card = await study.nextDueCard(now);
    expect(card, isNotNull);
    expect(card!.answerFace, Face.gloss);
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
      final poolId = await db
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

    final scoped = await study.nextDueCard(now, deckId: indonesian.id);

    expect(scoped?.entryId, indonesianCard.entryId);
    expect(
      (await study.entryById(scoped!.entryId))?.glossLanguage,
      GlossLanguage.id,
    );
  });
}
