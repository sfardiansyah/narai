import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/decoy/domain/decoy_pool.dart';
import 'package:narai/features/decoy/domain/upgrade_decoy_pools.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/features/llm/domain/llm.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/settings/data/database_backup.dart';

import '../../../support/fixture_dictionary.dart';
import '../../../support/seed.dart';

class _BatchClient implements LlmClient {
  _BatchClient({required this.candidates, this.flags = const {}, this.failure});

  final List<String> candidates;
  final Map<int, List<int>> flags;
  final Object? failure;
  final List<LlmRequest> requests = [];

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    requests.add(request);
    if (failure case final error?) throw error;
    final payload = jsonDecode(request.prompt) as Map<String, dynamic>;
    if (request.task == LlmTask.verify) {
      return LlmResponse(
        text: jsonEncode({
          for (final id in payload.keys)
            id: flags[int.parse(id)] ?? const <int>[],
        }),
        model: 'fake',
      );
    }
    return LlmResponse(
      text: jsonEncode({for (final id in payload.keys) id: candidates}),
      model: 'fake',
    );
  }
}

class _NoReadings implements ReadingSource {
  const _NoReadings();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}

class _PendingLlmClient implements LlmClient {
  final started = Completer<LlmRequest>();
  final _response = Completer<LlmResponse>();

  void finish(String text) =>
      _response.complete(LlmResponse(text: text, model: 'fake'));

  @override
  Future<LlmResponse> complete(LlmRequest request) {
    if (!started.isCompleted) started.complete(request);
    return _response.future;
  }
}

void main() {
  late AppDatabase db;
  late DriftEntryRepository entries;
  late DriftDecoyRepository decoys;
  late int deckId;
  final now = DateTime.utc(2026, 12, 13, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    entries = DriftEntryRepository(db);
    decoys = DriftDecoyRepository(db);
    deckId = (await seedDeck(db)).id;
  });

  tearDown(() => db.close());

  Future<Entry> addEntry(
    String kanji,
    String reading,
    String gloss, {
    List<String> manualDecoys = const [],
  }) {
    final entry = Entry(
      id: 0,
      kanji: kanji,
      reading: reading,
      gloss: gloss,
      glossLanguage: GlossLanguage.id,
      partOfSpeech: const ['n'],
    );
    return entries.add(
      deckId,
      entry,
      materialiseCards(entry),
      now,
      manualDecoys: manualDecoys,
    );
  }

  Future<void> savePool(
    Entry entry,
    Face face, {
    String source = DecoySources.fallback,
    List<String> items = const [],
    DecoyPoolStatus status = DecoyPoolStatus.pending,
  }) => decoys.savePool(
    entryId: entry.id,
    answerFace: face,
    lang: face == Face.gloss ? 'id' : '',
    decoys: items,
    status: status,
    source: source,
    promptVersion: 'fallback-v1',
    now: now,
  );

  test('batches fallback meaning pools and keeps manual pools', () async {
    final saved = <Entry>[];
    for (var index = 0; index < 10; index++) {
      final entry = await addEntry('猫$index', 'ねこ$index', 'kucing$index');
      await savePool(
        entry,
        Face.gloss,
        items: const ['lama1', 'lama2', 'lama3'],
        status: DecoyPoolStatus.ready,
      );
      saved.add(entry);
    }
    final manual = await addEntry(
      '犬',
      'いぬ',
      'anjing',
      manualDecoys: const ['meja', 'kursi', 'pintu'],
    );

    final client = _BatchClient(
      candidates: const ['merah', 'biru', 'hijau', 'putih', 'hitam'],
    );
    final upgrade = UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    );

    await upgrade.run(now);

    final generation = client.requests.where(
      (request) => request.task == LlmTask.decoys,
    );
    expect(generation, hasLength(1));
    final payload =
        jsonDecode(generation.single.prompt) as Map<String, dynamic>;
    expect(payload.keys, hasLength(10));
    expect(payload.keys, isNot(contains('${manual.id}')));

    for (final entry in saved) {
      final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
      expect(pool.source, DecoySources.llm);
      expect(pool.promptVersion, UpgradeDecoyPools.promptVersion);
      expect(pool.status, DecoyPoolStatus.ready);
      expect(pool.decoys, ['merah', 'biru', 'hijau']);
    }

    final untouched = (await decoys.poolFor(manual.id, Face.gloss))!;
    expect(untouched.source, DecoySources.manual);
    expect(untouched.decoys, ['meja', 'kursi', 'pintu']);
  });

  test(
    'AI meaning decoys mirror the gloss format and allow a different context',
    () async {
      final entry = await addEntry(
        '溺れる',
        'おぼれる',
        'tenggelam (karena tidak bisa berenang)',
      );
      await savePool(entry, Face.gloss);

      final client = _BatchClient(
        candidates: const [
          'tenggelam (karena berat)',
          'anjing',
          'burung',
          'ikan',
          'batu',
        ],
      );
      await UpgradeDecoyPools(
        decoys: decoys,
        llm: client,
        readings: const _NoReadings(),
      ).run(now);

      final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
      expect(pool.status, DecoyPoolStatus.ready);
      expect(pool.source, DecoySources.llm);
      expect(pool.promptVersion, UpgradeDecoyPools.promptVersion);
      expect(pool.decoys, ['tenggelam (karena berat)', 'anjing', 'burung']);

      final generation = client.requests.singleWhere(
        (request) => request.task == LlmTask.decoys,
      );
      expect(
        generation.system,
        contains('same number of ";"-separated meanings'),
      );
      expect(generation.system, contains('parenthetical context'));
      final verify = client.requests.singleWhere(
        (request) => request.task == LlmTask.verify,
      );
      expect(
        verify.system,
        contains('Judge each meaning together with its context'),
      );
      final verifyPayload = jsonDecode(verify.prompt) as Map<String, dynamic>;
      expect(verifyPayload['${entry.id}']['options'], [
        'tenggelam (karena berat)',
        'anjing',
        'burung',
        'ikan',
        'batu',
      ]);
    },
  );

  test('the verifier only drops candidates', () async {
    final entry = await addEntry('猫', 'ねこ', 'kucing');
    await savePool(
      entry,
      Face.gloss,
      items: const ['lama'],
      status: DecoyPoolStatus.pending,
    );

    final client = _BatchClient(
      candidates: const ['anjing', 'burung', 'ikan', 'batu', 'api'],
      flags: {
        entry.id: const [1],
      },
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
    expect(pool.status, DecoyPoolStatus.ready);
    expect(pool.decoys, ['anjing', 'ikan', 'batu']);
    expect(pool.source, DecoySources.llm);
  });

  test('a verifier cannot approve an underfilled pool', () async {
    final entry = await addEntry('猫', 'ねこ', 'kucing');
    await savePool(entry, Face.gloss);

    final client = _BatchClient(
      candidates: const ['anjing', 'burung'],
      flags: {entry.id: const []},
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
    expect(pool.source, DecoySources.fallback);
    expect(pool.status, DecoyPoolStatus.failed);
    expect(pool.decoys, isEmpty);
  });

  test('same-reading Glosses are excluded from meaning candidates', () async {
    final entry = await addEntry('帰る', 'かえる', 'pulang');
    await addEntry('変える', 'かえる', 'mengubah');
    await savePool(entry, Face.gloss);

    final client = _BatchClient(
      candidates: const ['mengubah', 'anjing', 'burung', 'ikan', 'batu'],
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
    expect(pool.decoys, ['anjing', 'burung', 'ikan']);
    expect(pool.decoys, isNot(contains('mengubah')));
  });

  test('one run drains every eligible batch', () async {
    final saved = <Entry>[];
    for (var index = 0; index < 25; index++) {
      final entry = await addEntry('猫$index', 'ねこ$index', 'kucing$index');
      await savePool(entry, Face.gloss);
      saved.add(entry);
    }

    final client = _BatchClient(
      candidates: const ['merah', 'biru', 'hijau', 'putih', 'hitam'],
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    expect(
      client.requests.where((request) => request.task == LlmTask.decoys),
      hasLength(2),
    );
    for (final entry in saved) {
      expect(
        (await decoys.poolFor(entry.id, Face.gloss))?.source,
        DecoySources.llm,
      );
    }
  });

  test('a failed batch backs off and surfaces failed', () async {
    final entry = await addEntry('猫', 'ねこ', 'kucing');
    await savePool(entry, Face.gloss);

    final client = _BatchClient(
      candidates: const ['anjing', 'burung', 'ikan', 'batu', 'api'],
      failure: const LlmFailure(LlmFailureKind.network, 'down'),
    );
    final upgrade = UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    );

    await upgrade.run(now);
    final first = (await decoys.poolFor(entry.id, Face.gloss))!;
    final firstJob = (await decoys.jobFor(entry.id))!;
    expect(first.status, DecoyPoolStatus.failed);
    expect(firstJob.attempts, 1);
    expect(firstJob.status, 'pending');
    expect(firstJob.nextRetryAt?.toUtc(), now.add(const Duration(minutes: 1)));
    expect(
      (await decoys.nextUpgradeRetryAt())?.toUtc(),
      now.add(const Duration(minutes: 1)),
    );

    await upgrade.run(now);
    expect(client.requests, hasLength(1));

    await upgrade.run(now.add(const Duration(minutes: 1)));
    expect((await decoys.jobFor(entry.id))!.attempts, 2);

    await upgrade.run(now.add(const Duration(minutes: 3)));
    final job = (await decoys.jobFor(entry.id))!;
    expect(job.attempts, 3);
    expect(job.status, 'failed');
    expect(client.requests, hasLength(3));
  });

  test('AI kanji decoys preserve hiragana in place', () async {
    final entry = await addEntry('至る', 'いたる', 'mencapai');
    await savePool(entry, Face.kanji);

    final client = _BatchClient(
      candidates: const ['致る', '至', 'る至', '室る', '窒る'],
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
    expect(pool.status, DecoyPoolStatus.ready);
    expect(pool.source, DecoySources.llm);
    expect(pool.decoys, ['致る', '室る', '窒る']);
    final generation = client.requests.singleWhere(
      (request) => request.task == LlmTask.decoys,
    );
    expect(generation.system, contains('Keep every kana character'));
  });

  test('AI kanji decoys use the full dictionary homophone guard', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_guard');
    addTearDown(() => directory.delete(recursive: true));
    final source = await openFixtureDictionary(directory);
    addTearDown(source.close);
    final entry = await addEntry('至る', 'いたる', 'mencapai');
    await savePool(entry, Face.kanji);

    final client = _BatchClient(
      candidates: const ['到る', '致る', '室る', '窒る', '至'],
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: source,
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
    expect(pool.status, DecoyPoolStatus.ready);
    expect(pool.source, DecoySources.llm);
    expect(pool.decoys, ['致る', '室る', '窒る']);
    expect(pool.decoys, isNot(contains('到る')));
  });

  test('upgrades matched and unmatched kanji pools with local hints', () async {
    final matched = await addEntry('猫', 'ねこ', 'kucing');
    await savePool(
      matched,
      Face.kanji,
      source: DecoySources.dictionary,
      items: const ['描', '狛', '犯'],
      status: DecoyPoolStatus.ready,
    );
    final unmatched = await addEntry('鰐', 'わに', 'buaya');
    await savePool(unmatched, Face.kanji);

    final client = _BatchClient(candidates: const ['鯉', '鮫', '鯛', '鰯', '鯨']);
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    for (final entry in [matched, unmatched]) {
      final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
      expect(pool.status, DecoyPoolStatus.ready);
      expect(pool.source, DecoySources.llm);
      expect(pool.promptVersion, UpgradeDecoyPools.promptVersion);
      expect(pool.decoys, ['鯉', '鮫', '鯛']);
    }

    final generation = client.requests.single;
    expect(generation.task, LlmTask.decoys);
    expect(generation.system, contains('spellings'));
    expect(generation.system, contains('your own better candidates'));
    final payload = jsonDecode(generation.prompt) as Map<String, dynamic>;
    expect(payload['${matched.id}']['local_candidates'], ['描', '狛', '犯']);
    expect(payload['${unmatched.id}']['local_candidates'], isEmpty);
    expect(
      client.requests.where((request) => request.task == LlmTask.verify),
      isEmpty,
    );
  });

  test('never upgrades manual kanji pools', () async {
    final manual = await addEntry('猫', 'ねこ', 'kucing');
    await savePool(
      manual,
      Face.kanji,
      source: DecoySources.manual,
      items: const ['描', '狛', '犯'],
      status: DecoyPoolStatus.ready,
    );

    final client = _BatchClient(candidates: const ['鯉', '鮫', '鯛']);
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    expect(client.requests, isEmpty);
    final pool = (await decoys.poolFor(manual.id, Face.kanji))!;
    expect(pool.source, DecoySources.manual);
    expect(pool.decoys, ['描', '狛', '犯']);
  });

  test(
    'a failed kanji upgrade keeps a ready dictionary pool and backs off',
    () async {
      final entry = await addEntry('猫', 'ねこ', 'kucing');
      await savePool(
        entry,
        Face.kanji,
        source: DecoySources.dictionary,
        items: const ['描', '狛', '犯'],
        status: DecoyPoolStatus.ready,
      );

      final client = _BatchClient(
        candidates: const ['鯉', '鮫', '鯛'],
        failure: const LlmFailure(LlmFailureKind.network, 'down'),
      );
      final upgrade = UpgradeDecoyPools(
        decoys: decoys,
        llm: client,
        readings: const _NoReadings(),
      );

      await upgrade.run(now);
      final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
      expect(pool.source, DecoySources.dictionary);
      expect(pool.status, DecoyPoolStatus.ready);
      expect(pool.decoys, ['描', '狛', '犯']);
      final job = (await decoys.jobFor(entry.id))!;
      expect(job.attempts, 1);
      expect(job.nextRetryAt?.toUtc(), now.add(const Duration(minutes: 1)));
      expect(
        (await decoys.nextUpgradeRetryAt())?.toUtc(),
        now.add(const Duration(minutes: 1)),
      );

      final requests = client.requests.length;
      await upgrade.run(now);
      expect(client.requests, hasLength(requests));
    },
  );

  test(
    'a backup restore during a slow LLM call keeps the restored pools',
    () async {
      final old = await addEntry('猫', 'ねこ', 'kucing');
      await savePool(
        old,
        Face.gloss,
        items: const ['lama1', 'lama2', 'lama3'],
        status: DecoyPoolStatus.ready,
      );

      final backupDb = AppDatabase(NativeDatabase.memory());
      addTearDown(backupDb.close);
      final backupDeck = await seedDeck(backupDb);
      const restoredEntry = Entry(
        id: 0,
        kanji: '犬',
        reading: 'いぬ',
        gloss: 'anjing',
        glossLanguage: GlossLanguage.id,
        partOfSpeech: ['n'],
      );
      final restored = await DriftEntryRepository(
        backupDb,
      ).add(backupDeck.id, restoredEntry, materialiseCards(restoredEntry), now);
      await DriftDecoyRepository(backupDb).savePool(
        entryId: restored.id,
        answerFace: Face.gloss,
        lang: 'id',
        decoys: const ['merah', 'biru', 'hijau'],
        status: DecoyPoolStatus.ready,
        source: DecoySources.fallback,
        promptVersion: 'fallback-v1',
        now: now,
      );
      final contents = await DatabaseBackup(backupDb).export();

      final client = _PendingLlmClient();
      final upgrade = UpgradeDecoyPools(
        decoys: decoys,
        llm: client,
        readings: const _NoReadings(),
      );
      final running = upgrade.run(now);
      await client.started.future;
      await DatabaseBackup(db).import(contents);
      client.finish(
        jsonEncode({
          '${restored.id}': const [
            'salah1',
            'salah2',
            'salah3',
            'salah4',
            'salah5',
          ],
        }),
      );
      await running;

      final pool = (await decoys.poolFor(restored.id, Face.gloss))!;
      expect(pool.source, DecoySources.fallback);
      expect(pool.decoys, ['merah', 'biru', 'hijau']);
      final restoredStored = (await DriftEntryRepository(db).all(backupDeck.id))
          .single
          .entry;
      expect(restoredStored.kanji, '犬');
      expect(restoredStored.gloss, 'anjing');
    },
  );
}
