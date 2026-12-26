import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/decoy/domain/fill_decoy_pools.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/decoy/domain/decoy_pool.dart';
import 'package:narai/features/decoy/domain/edit_decoy_pool.dart';
import 'package:narai/features/note/application/edit_entry.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/data/study_repository.dart';

import '../../../support/fixture_dictionary.dart';
import '../../../support/seed.dart';

void main() {
  late AppDatabase db;
  late DriftEntryRepository entries;
  late DriftDecoyRepository decoys;
  late FillDecoyPools fill;
  late int deckId;
  final now = DateTime.utc(2026, 12, 12, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    entries = DriftEntryRepository(db);
    decoys = DriftDecoyRepository(db);
    fill = FillDecoyPools(
      decoys: decoys,
      readings: const _EmptyReadingSource(),
    );
    deckId = (await seedDeck(db)).id;
  });

  tearDown(() => db.close());

  Future<Entry> add(Entry entry, {List<String> manualDecoys = const []}) async {
    final saved = await entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
      manualDecoys: manualDecoys,
    );
    await fill.forEntry(
      saved,
      deckId: deckId,
      answerFaces: {
        for (final direction in materialiseCards(entry)) direction.answer,
      },
      now: now,
    );
    return saved;
  }

  test(
    'reading and kanji pools fill without a key, gloss stays pending',
    () async {
      const entry = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
        partOfSpeech: ['n'],
      );
      final saved = await add(entry);

      final reading = await decoys.poolFor(saved.id, Face.reading);
      final kanji = await decoys.poolFor(saved.id, Face.kanji);
      final gloss = await decoys.poolFor(saved.id, Face.gloss);

      expect(reading?.status, DecoyPoolStatus.ready);
      expect(reading?.decoys, hasLength(3));
      expect(reading?.source, DecoySources.deterministic);
      expect(kanji?.status, DecoyPoolStatus.ready);
      expect(kanji?.decoys, hasLength(3));
      expect(gloss?.status, DecoyPoolStatus.pending);

      final job = await decoys.jobFor(saved.id);
      expect(job?.status, 'pending');
      expect(job?.faces, [Face.gloss]);

      final due = (await DriftStudyRepository(db).dueCards(now)).firstOrNull;
      expect(due, isNotNull);
      expect(due!.answerFace, isNot(Face.gloss));
    },
  );

  test('kanji Decoys for 至る keep hiragana and reject 到る', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_guard');
    addTearDown(() => directory.delete(recursive: true));
    final source = await openFixtureDictionary(directory);
    addTearDown(source.close);
    const entry = Entry(
      id: 0,
      kanji: '至る',
      reading: 'いたる',
      gloss: 'mencapai',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
    );
    await FillDecoyPools(decoys: decoys, readings: source).forEntry(
      saved,
      deckId: deckId,
      answerFaces: const {Face.kanji},
      now: now,
    );

    final kanji = (await decoys.poolFor(saved.id, Face.kanji))!;
    expect(kanji.status, DecoyPoolStatus.ready);
    expect(kanji.decoys, ['致る', '室る', '窒る']);
    expect(kanji.decoys, isNot(contains('到る')));
  });

  test('the full dictionary rejects another real homophone', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_guard');
    addTearDown(() => directory.delete(recursive: true));
    final source = await openFixtureDictionary(directory);
    addTearDown(source.close);
    const entry = Entry(
      id: 0,
      kanji: '反映',
      reading: 'はんえい',
      gloss: 'pantulan',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
    );
    await FillDecoyPools(decoys: decoys, readings: source).forEntry(
      saved,
      deckId: deckId,
      answerFaces: const {Face.kanji},
      now: now,
    );

    final kanji = (await decoys.poolFor(saved.id, Face.kanji))!;
    expect(kanji.status, DecoyPoolStatus.pending);
    expect(kanji.decoys, isNot(contains('反英')));
    expect(kanji.decoys, ['反央', '反暎']);
  });

  test('manual meaning Decoys make a ready gloss pool', () async {
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await add(
      entry,
      manualDecoys: const ['anjing', 'burung', 'ikan'],
    );

    final gloss = await decoys.poolFor(saved.id, Face.gloss);
    expect(gloss?.status, DecoyPoolStatus.ready);
    expect(gloss?.decoys, ['anjing', 'burung', 'ikan']);
    expect(gloss?.source, DecoySources.manual);
  });

  test('explicit regeneration keeps manually entered Decoys', () async {
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await add(
      entry,
      manualDecoys: const ['anjing', 'burung', 'ikan'],
    );

    await fill.regenerateDeck(deckId, now);

    final gloss = await decoys.poolFor(saved.id, Face.gloss);
    expect(gloss?.decoys, ['anjing', 'burung', 'ikan']);
    expect(gloss?.source, DecoySources.manual);
  });

  Future<Entry> addWithDeckGlosses(List<String> manualDecoys) async {
    for (final (kanji, reading, gloss) in const [
      ('犬', 'いぬ', 'anjing'),
      ('鳥', 'とり', 'burung'),
      ('魚', 'さかな', 'ikan'),
    ]) {
      await add(
        Entry(
          id: 0,
          kanji: kanji,
          reading: reading,
          gloss: gloss,
          glossLanguage: GlossLanguage.id,
        ),
      );
    }
    return add(
      const Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      ),
      manualDecoys: manualDecoys,
    );
  }

  test('a manual pool refilled only from the Deck is not manual', () async {
    final saved = await addWithDeckGlosses(const ['meja', 'kursi', 'pintu']);
    await EditDecoyPool(decoys, readings: const _EmptyReadingSource())(
      entry: saved,
      answerFace: Face.gloss,
      decoys: const [],
      now: now,
    );

    await fill.forEntry(saved, deckId: deckId, now: now, regenerate: true);

    final gloss = (await decoys.poolFor(saved.id, Face.gloss))!;
    expect(gloss.decoys, ['anjing', 'burung', 'ikan']);
    expect(gloss.source, DecoySources.fallback);
  });

  test('replacing a manual pool hands it to the LLM', () async {
    final saved = await addWithDeckGlosses(const ['meja', 'kursi', 'pintu']);
    await fill.forEntry(
      saved,
      deckId: deckId,
      answerFaces: const {Face.gloss},
      now: now,
      regenerate: true,
      replaceManual: true,
    );

    final gloss = (await decoys.poolFor(saved.id, Face.gloss))!;
    expect(gloss.decoys, ['anjing', 'burung', 'ikan']);
    expect(gloss.source, DecoySources.fallback);
  });

  test('a manual pool the Deck cannot refill keeps its Decoys', () async {
    final saved = await add(
      const Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      ),
      manualDecoys: const ['meja', 'kursi', 'pintu'],
    );
    await fill.forEntry(
      saved,
      deckId: deckId,
      answerFaces: const {Face.gloss},
      now: now,
      regenerate: true,
      replaceManual: true,
    );

    final gloss = (await decoys.poolFor(saved.id, Face.gloss))!;
    expect(gloss.isReady, isTrue);
    expect(gloss.decoys, ['meja', 'kursi', 'pintu']);
    expect(gloss.source, DecoySources.fallback);
  });

  test('a manual pool that keeps a typed Decoy stays manual', () async {
    final saved = await addWithDeckGlosses(const ['meja']);

    final gloss = (await decoys.poolFor(saved.id, Face.gloss))!;
    expect(gloss.decoys, ['meja', 'anjing', 'burung']);
    expect(gloss.source, DecoySources.manual);
  });

  test('regenerating prefers Decoys the pool does not hold', () async {
    final saved = await add(
      const Entry(
        id: 0,
        kanji: '学校',
        reading: 'がっこう',
        gloss: 'sekolah',
        glossLanguage: GlossLanguage.id,
      ),
    );
    final before = {
      for (final face in const [Face.reading, Face.kanji])
        face: (await decoys.poolFor(saved.id, face))!.decoys,
    };

    await fill.regenerateDeck(deckId, now);

    for (final face in before.keys) {
      final pool = (await decoys.poolFor(saved.id, face))!;
      expect(pool.isReady, isTrue, reason: face.name);
      expect(pool.decoys, isNot(before[face]), reason: face.name);
    }
  });

  group('refilling a cleared Decoy', () {
    Future<Entry> clearFirst(List<String> kept) async {
      final saved = await addWithDeckGlosses(const ['meja', 'kursi', 'pintu']);
      await EditDecoyPool(decoys, readings: const _EmptyReadingSource())(
        entry: saved,
        answerFace: Face.gloss,
        decoys: kept,
        now: now,
      );
      return saved;
    }

    Future<List<String>> refill(
      Entry entry, {
      required List<String> avoid,
      bool entryChanged = false,
    }) async {
      await fill.forEntry(
        entry,
        deckId: deckId,
        answerFaces: const {Face.gloss},
        now: now,
        avoid: avoid,
        entryChanged: entryChanged,
      );
      return (await decoys.poolFor(entry.id, Face.gloss))!.decoys;
    }

    test('keeps the typed ones and prefers a fresh one', () async {
      final saved = await clearFirst(const ['kursi', 'pintu']);
      expect(await refill(saved, avoid: const ['anjing']), [
        'kursi',
        'pintu',
        'burung',
      ]);
    });

    test('brings the cleared one back when nothing else fits', () async {
      final saved = await clearFirst(const []);
      expect(await refill(saved, avoid: const ['anjing', 'meja']), [
        'burung',
        'ikan',
        'anjing',
      ]);
    });

    test('never brings it back for a changed Entry', () async {
      final saved = await clearFirst(const []);
      expect(await refill(saved, avoid: const ['anjing'], entryChanged: true), [
        'burung',
        'ikan',
      ]);
    });

    test('never brings back a reported Decoy', () async {
      final saved = await clearFirst(const []);
      final pool = (await decoys.poolFor(saved.id, Face.gloss))!;
      await decoys.report(pool.id, 'anjing', now);
      expect(await refill(saved, avoid: const ['anjing']), ['burung', 'ikan']);
    });
  });

  for (final source in const [
    DecoySources.deterministic,
    DecoySources.manual,
  ]) {
    test('a report without a dictionary drops one $source Decoy', () async {
      final saved = await add(
        const Entry(
          id: 0,
          kanji: '猫',
          reading: 'ねこ',
          gloss: 'kucing',
          glossLanguage: GlossLanguage.id,
        ),
      );
      await decoys.savePool(
        entryId: saved.id,
        answerFace: Face.reading,
        lang: '',
        decoys: const ['ねご', 'ぬこ', 'めこ'],
        status: DecoyPoolStatus.ready,
        source: source,
        promptVersion: '',
        now: now,
      );

      await FillDecoyPools(
        decoys: decoys,
        readings: const _NotReadyReadingSource(),
      ).reportBad(
        entry: saved,
        deckId: deckId,
        answerFace: Face.reading,
        item: 'ぬこ',
        now: now,
      );

      final pool = (await decoys.poolFor(saved.id, Face.reading))!;
      expect(pool.decoys, ['ねご', 'めこ']);
      expect(pool.status, DecoyPoolStatus.pending);
      expect(pool.source, source);
    });
  }

  test('a katakana-only word fills its reverse Reading pool', () async {
    const entry = Entry(
      id: 0,
      kanji: 'コーヒー',
      reading: 'コーヒー',
      gloss: 'kopi',
      glossLanguage: GlossLanguage.id,
      writingType: WritingType.katakana,
    );
    final saved = await add(entry, manualDecoys: const ['teh', 'susu', 'jus']);

    final reading = await decoys.poolFor(saved.id, Face.reading);
    expect(reading?.isReady, isTrue);
    expect(
      reading!.decoys,
      everyElement(matches(RegExp(r'^[\u30a0-\u30ffー]+$'))),
    );
    expect(await decoys.poolFor(saved.id, Face.kanji), isNull);
    expect(await DriftStudyRepository(db).dueCards(now), hasLength(2));
  });

  test('meaning Decoys exclude an Entry spelled the same way', () async {
    Entry noun(String kanji, String reading, String gloss) => Entry(
      id: 0,
      kanji: kanji,
      reading: reading,
      gloss: gloss,
      glossLanguage: GlossLanguage.id,
      partOfSpeech: const ['n'],
    );
    await add(noun('人気', 'ひとけ', 'tanda kehidupan'));
    await add(noun('猫', 'ねこ', 'kucing'));
    await add(noun('本', 'ほん', 'buku'));
    await add(noun('山', 'やま', 'gunung'));
    final entry = await add(noun('人気', 'にんき', 'populer'));

    final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
    expect(pool.decoys, unorderedEquals(['kucing', 'buku', 'gunung']));
  });

  test('meaning Decoys exclude an Entry read the same way', () async {
    final first = await add(
      const Entry(
        id: 0,
        kanji: '帰る',
        reading: 'かえる',
        gloss: 'pulang',
        glossLanguage: GlossLanguage.id,
        partOfSpeech: ['n'],
      ),
    );
    for (final (kanji, reading, gloss) in const [
      ('変える', 'かえる', 'mengubah'),
      ('犬', 'いぬ', 'anjing'),
      ('鳥', 'とり', 'burung'),
      ('魚', 'さかな', 'ikan'),
    ]) {
      await add(
        Entry(
          id: 0,
          kanji: kanji,
          reading: reading,
          gloss: gloss,
          glossLanguage: GlossLanguage.id,
          partOfSpeech: const ['n'],
        ),
      );
    }
    await fill.retryDue(now);

    final gloss = await decoys.poolFor(first.id, Face.gloss);
    expect(gloss?.decoys, isNot(contains('mengubah')));
    expect(gloss?.status, DecoyPoolStatus.ready);
  });

  test(
    'meaning pools fill from other Entries in the same Deck and POS',
    () async {
      final first = await add(
        const Entry(
          id: 0,
          kanji: '猫',
          reading: 'ねこ',
          gloss: 'kucing',
          glossLanguage: GlossLanguage.id,
          partOfSpeech: ['n'],
        ),
      );
      await add(
        const Entry(
          id: 0,
          kanji: '犬',
          reading: 'いぬ',
          gloss: 'anjing',
          glossLanguage: GlossLanguage.id,
          partOfSpeech: ['n'],
        ),
      );
      await add(
        const Entry(
          id: 0,
          kanji: '鳥',
          reading: 'とり',
          gloss: 'burung',
          glossLanguage: GlossLanguage.id,
          partOfSpeech: ['n'],
        ),
      );
      final fourth = await add(
        const Entry(
          id: 0,
          kanji: '魚',
          reading: 'さかな',
          gloss: 'ikan',
          glossLanguage: GlossLanguage.id,
          partOfSpeech: ['n'],
        ),
      );

      expect(
        (await decoys.poolFor(first.id, Face.gloss))?.status,
        DecoyPoolStatus.pending,
      );
      final gloss = await decoys.poolFor(fourth.id, Face.gloss);
      expect(gloss?.status, DecoyPoolStatus.ready);
      expect(gloss?.decoys, hasLength(3));
      expect(gloss?.decoys, containsAll(['kucing', 'anjing', 'burung']));
      expect(gloss?.source, DecoySources.fallback);
    },
  );

  test(
    'kanji and reading pools wait while the JMdict guard is unavailable',
    () async {
      const entry = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await entries.add(
        deckId,
        entry,
        materialiseCards(entry),
        now,
      );
      await FillDecoyPools(
        decoys: decoys,
        readings: const _NotReadyReadingSource(),
      ).forEntry(saved, deckId: deckId, now: now);

      expect(
        (await decoys.poolFor(saved.id, Face.reading))?.status,
        DecoyPoolStatus.pending,
      );
      expect(
        (await decoys.poolFor(saved.id, Face.kanji))?.status,
        DecoyPoolStatus.pending,
      );
    },
  );

  test(
    'retrying a pending job fills an earlier Entry after new Glosses arrive',
    () async {
      final first = await add(
        const Entry(
          id: 0,
          kanji: '猫',
          reading: 'ねこ',
          gloss: 'kucing',
          glossLanguage: GlossLanguage.id,
          partOfSpeech: ['n'],
        ),
      );
      expect(
        (await decoys.poolFor(first.id, Face.gloss))?.status,
        DecoyPoolStatus.pending,
      );

      for (final (kanji, reading, gloss) in const [
        ('犬', 'いぬ', 'anjing'),
        ('鳥', 'とり', 'burung'),
        ('魚', 'さかな', 'ikan'),
      ]) {
        await add(
          Entry(
            id: 0,
            kanji: kanji,
            reading: reading,
            gloss: gloss,
            glossLanguage: GlossLanguage.id,
            partOfSpeech: const ['n'],
          ),
        );
      }
      await fill.retryDue(now);

      final gloss = await decoys.poolFor(first.id, Face.gloss);
      expect(gloss?.status, DecoyPoolStatus.ready);
      expect(gloss?.decoys, hasLength(3));
    },
  );

  test('a new Entry retries only meaning pools in its own Deck', () async {
    final readings = _CountingReadingSource();
    final counted = FillDecoyPools(decoys: decoys, readings: readings);
    // No look-alikes exist for this kanji, so its pool stays pending.
    const word = Entry(
      id: 0,
      kanji: '鬱',
      reading: 'うつ',
      gloss: 'sedih',
      glossLanguage: GlossLanguage.id,
      partOfSpeech: ['n'],
    );
    final first = await add(word);
    final otherDeck = (await seedDeck(db, name: 'Other')).id;
    final elsewhere = await entries.add(
      otherDeck,
      word,
      materialiseCards(word),
      now,
    );
    await fill.forEntry(elsewhere, deckId: otherDeck, now: now);
    for (final (kanji, reading, gloss) in const [
      ('犬', 'いぬ', 'anjing'),
      ('鳥', 'とり', 'burung'),
      ('魚', 'さかな', 'ikan'),
    ]) {
      await add(
        Entry(
          id: 0,
          kanji: kanji,
          reading: reading,
          gloss: gloss,
          glossLanguage: GlossLanguage.id,
          partOfSpeech: const ['n'],
        ),
      );
    }

    await counted.retryMeanings(deckId, now);

    expect(
      (await decoys.poolFor(first.id, Face.gloss))?.status,
      DecoyPoolStatus.ready,
    );
    expect(readings.lookups, 0);
    expect((await decoys.jobFor(first.id))?.faces, [Face.kanji]);
    expect((await decoys.jobFor(elsewhere.id))?.faces, contains(Face.gloss));
  });

  test('a pool failure is stored as failed with a backoff retry', () async {
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
    );
    await FillDecoyPools(
      decoys: decoys,
      readings: const _FailingReadingSource(),
    ).forEntry(
      saved,
      deckId: deckId,
      answerFaces: const {Face.kanji},
      now: now,
    );

    expect(
      (await decoys.poolFor(saved.id, Face.kanji))?.status,
      DecoyPoolStatus.failed,
    );
    final job = await decoys.jobFor(saved.id);
    expect(job?.status, 'pending');
    expect(job?.attempts, 1);
    expect(job?.nextRetryAt, isNotNull);
  });

  test('a dictionary homophone is rejected as a kanji Decoy', () async {
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
    );
    await FillDecoyPools(
      decoys: decoys,
      readings: const _HomophoneReadingSource(),
    ).forEntry(saved, deckId: deckId, now: now);

    final kanji = (await decoys.poolFor(saved.id, Face.kanji))!;
    expect(kanji.decoys, isNot(contains('描')));
    expect(kanji.status, DecoyPoolStatus.pending);
  });

  test('a homophone is rejected for a mixed kanji spelling', () async {
    const entry = Entry(
      id: 0,
      kanji: '至る',
      reading: 'いたる',
      gloss: 'mencapai',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
    );
    await FillDecoyPools(
      decoys: decoys,
      readings: const _ItaruHomophoneReadingSource(),
    ).forEntry(
      saved,
      deckId: deckId,
      answerFaces: const {Face.kanji},
      now: now,
    );

    final kanji = (await decoys.poolFor(saved.id, Face.kanji))!;
    expect(kanji.status, DecoyPoolStatus.ready);
    expect(kanji.decoys, ['致る', '室る', '窒る']);
  });

  test(
    'a first Entry with no table match and no meaning stays out of review',
    () async {
      const entry = Entry(
        id: 0,
        kanji: 'きりん',
        reading: 'きりん',
        gloss: 'jerapah',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await add(entry);

      expect(
        (await decoys.poolFor(saved.id, Face.kanji))?.status,
        DecoyPoolStatus.pending,
      );
      expect(
        (await decoys.poolFor(saved.id, Face.gloss))?.status,
        DecoyPoolStatus.pending,
      );
      expect(
        (await DriftStudyRepository(db).dueCards(now)).firstOrNull,
        isNull,
      );
    },
  );

  test(
    'a bad Decoy report removes it, refills, and keeps Review history',
    () async {
      const entry = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await add(entry);
      final pool = (await decoys.poolFor(saved.id, Face.reading))!;
      final reported = pool.decoys.first;

      final card = (await (db.select(
        db.cards,
      )..where((card) => card.entryId.equals(saved.id))).get()).first;
      await db
          .into(db.reviewLogs)
          .insert(
            ReviewLogsCompanion.insert(
              cardId: card.id,
              grade: 'good',
              correct: true,
              chosenOption: 'ねこ',
              responseMs: 900,
              reviewedAt: now,
            ),
          );

      await fill.reportBad(
        entry: saved,
        deckId: deckId,
        answerFace: Face.reading,
        item: reported,
        now: now,
      );

      final refilled = (await decoys.poolFor(saved.id, Face.reading))!;
      expect(refilled.status, DecoyPoolStatus.ready);
      expect(refilled.decoys, hasLength(3));
      expect(refilled.decoys, isNot(contains(reported)));
      expect(await decoys.reportedItems(pool.id), [reported]);
      expect(await db.select(db.reviewLogs).get(), hasLength(1));
    },
  );

  test('reporting an LLM Decoy leaves the pool upgradeable', () async {
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await add(entry);
    await decoys.savePool(
      entryId: saved.id,
      answerFace: Face.gloss,
      lang: 'id',
      decoys: const ['anjing', 'burung', 'ikan'],
      status: DecoyPoolStatus.ready,
      source: DecoySources.llm,
      promptVersion: 'decoys-v1',
      now: now,
    );

    await fill.reportBad(
      entry: saved,
      deckId: deckId,
      answerFace: Face.gloss,
      item: 'anjing',
      now: now,
    );

    final pool = (await decoys.poolFor(saved.id, Face.gloss))!;
    expect(pool.status, DecoyPoolStatus.pending);
    expect(pool.source, DecoySources.fallback);
    expect(pool.decoys, ['burung', 'ikan']);
  });

  test(
    'a 20-word sample fills reading and kanji pools without a key',
    () async {
      const sample = [
        ('猫', 'ねこ', 'kucing'),
        ('学校', 'がっこう', 'sekolah'),
        ('高校', 'こうこう', 'SMA'),
        ('日本', 'にほん', 'Jepang'),
        ('時間', 'じかん', 'waktu'),
        ('電車', 'でんしゃ', 'kereta'),
        ('毎日', 'まいにち', 'setiap hari'),
        ('花火', 'はなび', 'kembang api'),
        ('海水', 'かいすい', 'air laut'),
        ('山田', 'やまだ', 'Yamada'),
        ('木村', 'きむら', 'Kimura'),
        ('友人', 'ゆうじん', 'teman'),
        ('男女', 'だんじょ', 'pria dan wanita'),
        ('子犬', 'こいぬ', 'anak anjing'),
        ('安心', 'あんしん', 'tenang'),
        ('早口', 'はやくち', 'bicara cepat'),
        ('雨天', 'うてん', 'cuaca hujan'),
        ('空気', 'くうき', 'udara'),
        ('電気', 'でんき', 'listrik'),
        ('食べる', 'たべる', 'makan'),
      ];

      for (final (kanji, reading, gloss) in sample) {
        final saved = await add(
          Entry(
            id: 0,
            kanji: kanji,
            reading: reading,
            gloss: gloss,
            glossLanguage: GlossLanguage.id,
            partOfSpeech: const ['n'],
          ),
        );
        expect(
          (await decoys.poolFor(saved.id, Face.reading))?.isReady,
          isTrue,
          reason: '$kanji reading pool',
        );
        expect(
          (await decoys.poolFor(saved.id, Face.kanji))?.isReady,
          isTrue,
          reason: '$kanji kanji pool',
        );
      }
    },
  );

  test('editing the Gloss regenerates only that Entry meaning pool', () async {
    final deck = await seedDeck(db);
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
      partOfSpeech: ['n'],
    );
    final saved = await entries.add(
      deck.id,
      entry,
      materialiseCards(entry),
      now,
      manualDecoys: const ['anjing', 'burung', 'ikan'],
    );
    await fill.forEntry(
      saved,
      deckId: deck.id,
      answerFaces: {
        for (final direction in materialiseCards(entry)) direction.answer,
      },
      now: now,
    );
    final before = await (db.select(
      db.decoyPools,
    )..where((pool) => pool.entryId.equals(saved.id))).get();
    final later = now.add(const Duration(hours: 1));

    await EditEntry(
      entries,
      onEdited: (original, updated, deckId, changedFaces, at) async {
        await fill.forEntry(
          updated,
          deckId: deckId,
          answerFaces: changedFaces,
          now: at,
          regenerate: true,
          entryChanged: true,
        );
      },
    )(
      deck: deck,
      original: saved,
      kanji: saved.kanji,
      reading: saved.reading,
      gloss: 'kucing rumahan',
      now: later,
    );

    final after = await (db.select(
      db.decoyPools,
    )..where((pool) => pool.entryId.equals(saved.id))).get();
    final beforeByFace = {for (final row in before) row.face: row};
    final afterByFace = {for (final row in after) row.face: row};
    expect(afterByFace[Face.reading.name]!.updatedAt.toUtc(), now);
    expect(afterByFace[Face.kanji.name]!.updatedAt.toUtc(), now);
    expect(afterByFace[Face.gloss.name]!.updatedAt.toUtc(), later);
    expect(afterByFace[Face.gloss.name]!.source, DecoySources.manual);
    expect(
      afterByFace[Face.reading.name]!.items,
      beforeByFace['reading']!.items,
    );
    expect(afterByFace[Face.kanji.name]!.items, beforeByFace['kanji']!.items);
  });

  test(
    'manual reading and kanji pools survive explicit regeneration',
    () async {
      const entry = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await entries.add(
        deckId,
        entry,
        materialiseCards(entry),
        now,
      );
      await fill.forEntry(saved, deckId: deckId, now: now);
      await EditDecoyPool(decoys, readings: const _EmptyReadingSource())(
        entry: saved,
        answerFace: Face.reading,
        decoys: const ['ねか', 'ねき', 'ねく'],
        now: now,
      );
      await EditDecoyPool(decoys, readings: const _EmptyReadingSource())(
        entry: saved,
        answerFace: Face.kanji,
        decoys: const ['犬', '鳥', '魚'],
        now: now,
      );

      await fill.regenerateDeck(deckId, now.add(const Duration(hours: 1)));

      final reading = (await decoys.poolFor(saved.id, Face.reading))!;
      final kanji = (await decoys.poolFor(saved.id, Face.kanji))!;
      expect(reading.source, DecoySources.manual);
      expect(reading.decoys, ['ねか', 'ねき', 'ねく']);
      expect(kanji.source, DecoySources.manual);
      expect(kanji.decoys, ['犬', '鳥', '魚']);
    },
  );

  test('editing a Reading regenerates a stale Gloss pool', () async {
    final deck = await seedDeck(db);
    Future<Entry> addIn(Entry entry) async {
      final saved = await entries.add(
        deck.id,
        entry,
        materialiseCards(entry),
        now,
      );
      await fill.forEntry(
        saved,
        deckId: deck.id,
        answerFaces: {
          for (final direction in materialiseCards(entry)) direction.answer,
        },
        now: now,
      );
      return saved;
    }

    await addIn(
      const Entry(
        id: 0,
        kanji: '変える',
        reading: 'かえる',
        gloss: 'mengubah',
        glossLanguage: GlossLanguage.id,
        partOfSpeech: ['n'],
      ),
    );
    await addIn(
      const Entry(
        id: 0,
        kanji: '犬',
        reading: 'いぬ',
        gloss: 'anjing',
        glossLanguage: GlossLanguage.id,
        partOfSpeech: ['n'],
      ),
    );
    await addIn(
      const Entry(
        id: 0,
        kanji: '鳥',
        reading: 'とり',
        gloss: 'burung',
        glossLanguage: GlossLanguage.id,
        partOfSpeech: ['n'],
      ),
    );
    final first = await addIn(
      const Entry(
        id: 0,
        kanji: '帰る',
        reading: 'かえり',
        gloss: 'pulang',
        glossLanguage: GlossLanguage.id,
        partOfSpeech: ['n'],
      ),
    );
    expect(
      (await decoys.poolFor(first.id, Face.gloss))!.decoys,
      contains('mengubah'),
    );

    await EditEntry(
      entries,
      onEdited: (original, updated, deckId, changedFaces, at) async {
        if (changedFaces.isNotEmpty) {
          await fill.forEntry(
            updated,
            deckId: deckId,
            answerFaces: changedFaces,
            now: at,
            regenerate: true,
            entryChanged: true,
          );
        }
      },
    )(
      deck: deck,
      original: first,
      kanji: first.kanji,
      reading: 'かえる',
      gloss: first.gloss,
      now: now.add(const Duration(hours: 1)),
    );

    final gloss = (await decoys.poolFor(first.id, Face.gloss))!;
    expect(gloss.decoys, isNot(contains('mengubah')));
  });

  test(
    'regeneration keeps manual kanji choices that change hiragana',
    () async {
      const entry = Entry(
        id: 0,
        kanji: '至る',
        reading: 'いたる',
        gloss: 'mencapai',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await add(entry);
      await EditDecoyPool(decoys, readings: const _EmptyReadingSource())(
        entry: saved,
        answerFace: Face.kanji,
        decoys: const ['到ろ', '致る', '室る'],
        now: now,
      );

      await fill.forEntry(
        saved,
        deckId: deckId,
        answerFaces: const {Face.kanji},
        now: now.add(const Duration(hours: 1)),
        regenerate: true,
      );

      final kanji = (await decoys.poolFor(saved.id, Face.kanji))!;
      expect(kanji.source, DecoySources.manual);
      expect(kanji.decoys, ['到ろ', '致る', '室る']);
    },
  );

  for (final (name, source) in [
    ('missing', const _NotReadyReadingSource() as ReadingSource),
    ('unreadable', const _FailingReadingSource()),
  ]) {
    test('regenerating with a $name dictionary keeps ready pools', () async {
      final saved = await add(
        const Entry(
          id: 0,
          kanji: '猫',
          reading: 'ねこ',
          gloss: 'kucing',
          glossLanguage: GlossLanguage.id,
        ),
      );
      await decoys.savePool(
        entryId: saved.id,
        answerFace: Face.gloss,
        lang: 'id',
        decoys: const ['anjing', 'burung', 'ikan'],
        status: DecoyPoolStatus.ready,
        source: DecoySources.llm,
        promptVersion: 'test',
        now: now,
      );

      await FillDecoyPools(
        decoys: decoys,
        readings: source,
      ).regenerateDeck(deckId, now.add(const Duration(hours: 1)));

      for (final face in Face.values) {
        final pool = (await decoys.poolFor(saved.id, face))!;
        expect(pool.status, DecoyPoolStatus.ready, reason: face.name);
        expect(pool.decoys, hasLength(3), reason: face.name);
      }
      expect((await decoys.poolFor(saved.id, Face.gloss))!.decoys, [
        'anjing',
        'burung',
        'ikan',
      ]);
    });
  }

  test('a kept LLM pool stays reviewable and is offered to the LLM', () async {
    final saved = await add(
      const Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      ),
    );
    await decoys.savePool(
      entryId: saved.id,
      answerFace: Face.gloss,
      lang: 'id',
      decoys: const ['anjing', 'burung', 'ikan'],
      status: DecoyPoolStatus.ready,
      source: DecoySources.llm,
      promptVersion: 'test',
      now: now,
    );

    await fill.regenerateDeck(deckId, now);

    final target = (await decoys.upgradeTargets(now: now))
        .singleWhere((target) => target.pool.answerFace == Face.gloss);
    expect(target.pool.status, DecoyPoolStatus.ready);
    expect(target.pool.decoys, ['anjing', 'burung', 'ikan']);
  });

  test('explicit regeneration keeps Review history', () async {
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await add(entry);
    final card = (await (db.select(
      db.cards,
    )..where((card) => card.entryId.equals(saved.id))).get()).first;
    await db
        .into(db.reviewLogs)
        .insert(
          ReviewLogsCompanion.insert(
            cardId: card.id,
            grade: 'good',
            correct: true,
            chosenOption: 'ねこ',
            responseMs: 900,
            reviewedAt: now,
          ),
        );

    await fill.regenerateDeck(deckId, now);

    expect(
      (await decoys.poolFor(saved.id, Face.reading))?.status,
      DecoyPoolStatus.ready,
    );
    expect(
      (await decoys.poolFor(saved.id, Face.kanji))?.status,
      DecoyPoolStatus.ready,
    );
    expect(await db.select(db.reviewLogs).get(), hasLength(1));
  });
}

class _CountingReadingSource implements ReadingSource {
  int lookups = 0;

  @override
  Future<List<DictionaryWord>> search(String text) async {
    lookups++;
    return const [];
  }

  @override
  Future<List<DictionaryWord>> homophones(String reading) async {
    lookups++;
    return const [];
  }
}

class _EmptyReadingSource implements ReadingSource {
  const _EmptyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}

class _HomophoneReadingSource implements ReadingSource {
  const _HomophoneReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [
    DictionaryWord(headword: '描', reading: 'ねこ', partOfSpeech: ['n']),
  ];
}

class _ItaruHomophoneReadingSource implements ReadingSource {
  const _ItaruHomophoneReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [
    DictionaryWord(headword: '到る', reading: 'いたる', partOfSpeech: ['v5r']),
  ];
}

class _NotReadyReadingSource implements ReadingSource {
  const _NotReadyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async =>
      throw const DictionaryNotReady();

  @override
  Future<List<DictionaryWord>> homophones(String reading) async =>
      throw const DictionaryNotReady();
}

class _FailingReadingSource implements ReadingSource {
  const _FailingReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async =>
      throw StateError('unreadable');

  @override
  Future<List<DictionaryWord>> homophones(String reading) async =>
      throw StateError('unreadable');
}
