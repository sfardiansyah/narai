import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/features/deck/data/deck_repository.dart';
import 'package:seikai/features/deck/domain/deck.dart';
import 'package:seikai/features/note/domain/face.dart';

Future<Deck> seedDeck(
  AppDatabase db, {
  String name = 'Test deck',
  GlossLanguage language = GlossLanguage.id,
}) =>
    DriftDeckRepository(db)
        .create(name: name, language: language, now: DateTime.now());

/// Inserts a due kanji→gloss Card with its Decoy Pool so review tests have
/// something presentable before the decoy engine exists.
Future<Deck> seedReviewableEntry(AppDatabase db) async {
  final now = DateTime.now();
  final deck = await seedDeck(db);
  final entryId = await db
      .into(db.entries)
      .insert(
        EntriesCompanion.insert(
          deckId: Value(deck.id),
          writing: 'kanji',
          kanji: '猫',
          reading: 'ねこ',
          gloss: 'kucing',
          createdAt: now,
        ),
      );

  await db
      .into(db.cards)
      .insert(
        CardsCompanion.insert(
          entryId: entryId,
          promptFace: Face.kanji.name,
          answerFace: Face.gloss.name,
          due: now.subtract(const Duration(minutes: 1)),
        ),
      );

  await db
      .into(db.decoyPools)
      .insert(
        DecoyPoolsCompanion.insert(
          entryId: entryId,
          face: Face.gloss.name,
          items: jsonEncode(['anjing', 'burung', 'ikan']),
          status: const Value('ready'),
          source: const Value('test'),
          updatedAt: now,
        ),
      );

  return deck;
}
