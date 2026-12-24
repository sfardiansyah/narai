import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/decoy/domain/decoy_pool.dart';
import 'package:narai/features/decoy/domain/edit_decoy_pool.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;
  late DriftEntryRepository entries;
  late DriftDecoyRepository decoys;
  final now = DateTime.utc(2026, 12, 13, 10);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    entries = DriftEntryRepository(db);
    decoys = DriftDecoyRepository(db);
  });

  tearDown(() => db.close());

  test(
    'a directly edited pool becomes manual and is never an AI target',
    () async {
      final deck = await seedDeck(db);
      const word = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await entries.add(
        deck.id,
        word,
        materialiseCards(word),
        now,
      );
      await decoys.savePool(
        entryId: saved.id,
        answerFace: Face.gloss,
        lang: 'id',
        decoys: const ['anjing', 'burung', 'ikan'],
        status: DecoyPoolStatus.ready,
        source: DecoySources.fallback,
        promptVersion: 'fallback-v1',
        now: now,
      );

      await EditDecoyPool(decoys, readings: const _GuardDictionary())(
        entry: saved,
        answerFace: Face.gloss,
        decoys: const ['meja', 'kursi', 'pintu'],
        now: now,
      );

      final pool = (await decoys.poolFor(saved.id, Face.gloss))!;
      expect(pool.source, DecoySources.manual);
      expect(pool.status, DecoyPoolStatus.ready);
      expect(pool.decoys, ['meja', 'kursi', 'pintu']);
      expect(await decoys.upgradeTargets(now: now), isEmpty);
    },
  );

  test(
    'a rejected decoy is returned and leaves the stored pool alone',
    () async {
      final deck = await seedDeck(db);
      const word = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await entries.add(
        deck.id,
        word,
        materialiseCards(word),
        now,
        manualDecoys: const ['anjing', 'burung', 'ikan'],
      );
      final edit = EditDecoyPool(decoys, readings: const _GuardDictionary());

      expect(
        await edit(
          entry: saved,
          answerFace: Face.gloss,
          decoys: const ['meja', 'kucingan', 'meja'],
          now: now,
        ),
        ['kucingan', 'meja'],
      );
      final kept = (await decoys.poolFor(saved.id, Face.gloss))!;
      expect(kept.status, DecoyPoolStatus.ready);
      expect(kept.decoys, ['anjing', 'burung', 'ikan']);

      // Leaving a field empty is a choice, not a rejection.
      expect(
        await edit(
          entry: saved,
          answerFace: Face.gloss,
          decoys: const ['meja  makan'],
          now: now,
        ),
        isEmpty,
      );
      final short = (await decoys.poolFor(saved.id, Face.gloss))!;
      expect(short.status, DecoyPoolStatus.pending);
      expect(short.source, DecoySources.manual);
      expect(short.decoys, ['meja makan']);
    },
  );

  test('editing a kanji pool rejects a same-reading real word', () async {
    final deck = await seedDeck(db);
    const word = Entry(
      id: 0,
      kanji: '至る',
      reading: 'いたる',
      gloss: 'mencapai',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(deck.id, word, materialiseCards(word), now);

    final rejected =
        await EditDecoyPool(decoys, readings: const _GuardDictionary())(
          entry: saved,
          answerFace: Face.kanji,
          decoys: const ['到る', '致る', '室る'],
          now: now,
        );

    expect(rejected, ['到る']);
    expect(await decoys.poolFor(saved.id, Face.kanji), isNull);
  });

  test(
    'editing a Reading pool rejects another reading of the spelling',
    () async {
      final deck = await seedDeck(db);
      const word = Entry(
        id: 0,
        kanji: '今日',
        reading: 'きょう',
        gloss: 'hari ini',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await entries.add(
        deck.id,
        word,
        materialiseCards(word),
        now,
      );

      final rejected =
          await EditDecoyPool(decoys, readings: const _GuardDictionary())(
            entry: saved,
            answerFace: Face.reading,
            decoys: const ['こんにち', 'きょお', 'きよう'],
            now: now,
          );

      expect(rejected, ['こんにち']);
      expect(await decoys.poolFor(saved.id, Face.reading), isNull);
    },
  );
}

class _GuardDictionary implements ReadingSource {
  const _GuardDictionary();

  @override
  Future<List<DictionaryWord>> search(String text) async => switch (text) {
    '今日' => const [
      DictionaryWord(headword: '今日', reading: 'きょう', partOfSpeech: ['n']),
      DictionaryWord(headword: '今日', reading: 'こんにち', partOfSpeech: ['n']),
    ],
    _ => const [],
  };

  @override
  Future<List<DictionaryWord>> homophones(String reading) async =>
      switch (reading) {
        'いたる' => const [
          DictionaryWord(headword: '至る', reading: 'いたる', partOfSpeech: ['v5r']),
          DictionaryWord(headword: '到る', reading: 'いたる', partOfSpeech: ['v5r']),
        ],
        _ => const [],
      };
}
