import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/settings/domain/settings.dart';

void main() {
  late AppDatabase db;
  late DriftDeckRepository decks;
  final now = DateTime.utc(2026, 12, 8, 10);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    decks = DriftDeckRepository(db);
  });

  tearDown(() => db.close());

  test(
    'create stores a named Deck with its language and every direction',
    () async {
      final deck = await decks.create(
        name: '  Bahasa  ',
        language: GlossLanguage.id,
        now: now,
      );

      expect(deck.name, 'Bahasa');
      expect(deck.language, GlossLanguage.id);
      expect(deck.enabledDirections, allCardDirections.toSet());

      final stored = (await decks.all(now)).single.deck;
      expect(stored.name, 'Bahasa');
      expect(stored.language, GlossLanguage.id);
      expect(stored.createdAt.isAtSameMomentAs(now), isTrue);
    },
  );

  test('a Deck cannot be created with a blank name', () async {
    await expectLater(
      decks.create(name: '  ', language: GlossLanguage.en, now: now),
      throwsArgumentError,
    );
    expect(await decks.all(now), isEmpty);
  });

  test('a second Deck can be created with another language', () async {
    await decks.create(
      name: 'Indonesian',
      language: GlossLanguage.id,
      now: now,
    );
    await decks.create(name: 'English', language: GlossLanguage.en, now: now);

    final stored = await decks.all(now);
    expect(stored.map((summary) => summary.deck.language), {
      GlossLanguage.id,
      GlossLanguage.en,
    });
  });

  test('all reports entry and due counts per Deck', () async {
    final indonesian = await decks.create(
      name: 'Indonesian',
      language: GlossLanguage.id,
      now: now,
    );
    final english = await decks.create(
      name: 'English',
      language: GlossLanguage.en,
      now: now,
    );
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await DriftEntryRepository(db)
        .add(indonesian.id, entry, materialiseCards(entry), now);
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

    final stored = await decks.all(now.add(const Duration(minutes: 1)));
    final byName = {for (final summary in stored) summary.deck.name: summary};

    expect(byName['Indonesian']!.entryCount, 1);
    expect(byName['Indonesian']!.dueCount, 4);
    expect(byName['English']!.entryCount, 0);
    expect(byName['English']!.dueCount, 0);

    final card = (await (db.select(
      db.cards,
    )..where((card) => card.entryId.equals(saved.id))).get()).first;
    await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
      CardsCompanion(buriedUntil: Value(now.add(const Duration(hours: 12)))),
    );
    final ignoredBury = {
      for (final summary in await decks.all(
        now.add(const Duration(minutes: 1)),
      ))
        summary.deck.name: summary,
    };
    expect(ignoredBury['Indonesian']!.dueCount, 4);

    await (db.update(db.cards)..where((row) => row.id.equals(card.id))).write(
      const CardsCompanion(suspended: Value(true)),
    );
    final suspended = {
      for (final summary in await decks.all(
        now.add(const Duration(minutes: 1)),
      ))
        summary.deck.name: summary,
    };
    expect(suspended['Indonesian']!.dueCount, 3);
    expect(english.id, isNot(indonesian.id));
  });

  test('all follows unlock threshold and daily limits', () async {
    final deck = await decks.create(
      name: 'Indonesian',
      language: GlossLanguage.id,
      now: now,
    );
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await DriftEntryRepository(db)
        .add(deck.id, entry, materialiseCards(entry), now);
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
    final later = now.add(const Duration(minutes: 1));

    expect(
      (await decks.all(
        later,
        settings: const AppSettings(unlockStability: 0),
      )).single.dueCount,
      6,
    );
    expect(
      (await decks.all(
        later,
        settings: const AppSettings(dailyNewEntries: 0),
      )).single.dueCount,
      0,
    );
    expect(
      (await decks.all(
        later,
        settings: const AppSettings(dailyReviews: 0),
      )).single.dueCount,
      0,
    );
  });

  test('all counts only the new Entries still allowed today', () async {
    final deck = await decks.create(
      name: 'Indonesian',
      language: GlossLanguage.id,
      now: now,
    );
    for (final (kanji, reading) in const [
      ('猫', 'ねこ'),
      ('犬', 'いぬ'),
      ('鳥', 'とり'),
    ]) {
      final entry = Entry(
        id: 0,
        kanji: kanji,
        reading: reading,
        gloss: reading,
        glossLanguage: GlossLanguage.id,
      );
      final saved = await DriftEntryRepository(db)
          .add(deck.id, entry, materialiseCards(entry), now);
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
    }

    // Each new Entry has four unlocked Cards.
    expect(
      (await decks.all(
        now.add(const Duration(minutes: 1)),
        settings: const AppSettings(dailyNewEntries: 2),
      )).single.dueCount,
      8,
    );
  });

  test('byId returns the stored Deck or null', () async {
    final deck = await decks.create(
      name: 'Test',
      language: GlossLanguage.en,
      now: now,
    );

    final stored = await decks.byId(deck.id);
    expect(stored?.name, 'Test');
    expect(stored?.language, GlossLanguage.en);
    expect(await decks.byId(deck.id + 1), isNull);
  });

  test(
    'enabling directions adds the missing Cards and queues their Decoys',
    () async {
      final deck = await decks.create(
        name: 'Test',
        language: GlossLanguage.id,
        now: now,
      );
      const first = CardDirection(Face.kanji, Face.gloss);
      const entry = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      final entries = DriftEntryRepository(db);
      final saved = await entries.add(deck.id, entry, const [first], now);
      final original = (await db.select(db.cards).get()).single;

      final added = await decks.saveEnabledDirections(
        deck.id,
        allCardDirections.toSet(),
        now,
      );

      expect(added, 5);
      final cards = (await entries.all(deck.id)).single.cards;
      expect({
        for (final card in cards)
          CardDirection(card.promptFace, card.answerFace),
      }, allCardDirections.toSet());
      expect(cards.map((card) => card.id), contains(original.id));
      final jobs = await DriftDecoyRepository(db).dueJobs(now);
      expect(jobs.single.entryId, saved.id);
      expect(jobs.single.faces.toSet(), Face.values.toSet());

      expect(
        await decks.saveEnabledDirections(
          deck.id,
          allCardDirections.toSet(),
          now,
        ),
        0,
      );
      expect(await db.select(db.cards).get(), hasLength(6));
    },
  );

  test('saving enabled directions survives a new repository', () async {
    final deck = await decks.create(
      name: 'Test',
      language: GlossLanguage.id,
      now: now,
    );

    await decks.saveEnabledDirections(deck.id, {
      const CardDirection(Face.kanji, Face.gloss),
    }, now);

    final stored = await DriftDeckRepository(db).all(now);
    expect(stored.single.deck.enabledDirections, {
      const CardDirection(Face.kanji, Face.gloss),
    });
  });
}
