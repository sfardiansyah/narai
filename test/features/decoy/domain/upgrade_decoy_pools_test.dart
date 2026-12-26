import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/decoy/domain/decoy_pool.dart';
import 'package:narai/features/decoy/domain/decoy_validator.dart';
import 'package:narai/features/decoy/domain/fill_decoy_pools.dart';
import 'package:narai/features/decoy/domain/repositories.dart';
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
  _BatchClient({
    this.candidates = const [],
    this.kanji = const {},
    this.flags = const {},
    this.failure,
  });

  final List<String> candidates;
  final Map<int, List<List<String>>> kanji;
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
    if (request.system.contains('kanji quiz')) {
      return LlmResponse(
        text: jsonEncode({
          for (final id in payload.keys)
            id: kanji[int.parse(id)] ?? const <List<String>>[],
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

class _FixedClient implements LlmClient {
  _FixedClient(this.text);

  final String text;
  final List<LlmRequest> requests = [];

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    requests.add(request);
    return LlmResponse(text: text, model: 'fake');
  }
}

/// Answers the decoy requests in order; the verifier flags [flagged].
class _RoundsClient implements LlmClient {
  _RoundsClient(this.rounds, {this.flagged = const {}});

  final List<Map<int, List<String>>?> rounds;
  final Set<String> flagged;
  final List<Map<String, dynamic>> prompts = [];

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    final payload = jsonDecode(request.prompt) as Map<String, dynamic>;
    if (request.task == LlmTask.verify) {
      return LlmResponse(
        text: jsonEncode({
          for (final MapEntry(:key, :value) in payload.entries)
            key: [
              for (final (index, option) in (value['options'] as List).indexed)
                if (flagged.contains(option)) index,
            ],
        }),
        model: 'fake',
      );
    }
    prompts.add(payload);
    final reply = rounds[prompts.length - 1];
    if (reply == null) throw const LlmFailure(LlmFailureKind.network, 'down');
    return LlmResponse(
      text: jsonEncode({
        for (final MapEntry(:key, :value) in reply.entries) '$key': value,
      }),
      model: 'fake',
    );
  }
}

class _FailingClient implements LlmClient {
  _FailingClient(this.kind);

  final LlmFailureKind Function() kind;
  int calls = 0;

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    calls++;
    throw LlmFailure(kind(), 'down');
  }
}

class _OneTargetDecoys implements DecoyRepository {
  static const _entry = Entry(
    id: 1,
    kanji: '猫',
    reading: 'ねこ',
    gloss: 'kucing',
    glossLanguage: GlossLanguage.id,
  );

  @override
  int get dataGeneration => 0;

  @override
  Future<List<DecoyUpgradeTarget>> upgradeTargets({
    required DateTime now,
    int limit = 20,
  }) async => const [
    DecoyUpgradeTarget(
      entry: _entry,
      deckId: 1,
      pool: DecoyPool(
        id: 1,
        entryId: 1,
        answerFace: Face.gloss,
        lang: 'id',
        decoys: [],
        status: DecoyPoolStatus.pending,
        source: DecoySources.fallback,
      ),
    ),
  ];

  @override
  Future<List<Entry>> entriesInDeck(int deckId) async => const [_entry];

  @override
  Future<List<String>> reportedItems(int poolId) async => const [];

  @override
  Future<DateTime?> nextUpgradeRetryAt() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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
    expect(generation.single.maxTokens, 32000);
    final payload =
        jsonDecode(generation.single.prompt) as Map<String, dynamic>;
    expect(payload.keys, hasLength(10));
    expect(payload.keys, isNot(contains('${manual.id}')));

    for (final entry in saved) {
      final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
      expect(pool.source, DecoySources.llm);
      expect(pool.promptVersion, 'decoys-v7');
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
        allOf(contains('never use more'), contains('48 characters')),
      );
      expect(generation.system, contains('parenthetical context'));
      expect(
        generation.system,
        isNot(contains('same number of ";"-separated meanings')),
      );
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

  test('AI meaning decoys may use fewer senses than the gloss', () async {
    final entry = await addEntry(
      '溺れる',
      'おぼれる',
      'tenggelam (karena tidak bisa berenang); hanyut',
    );
    await savePool(entry, Face.gloss);

    final client = _BatchClient(
      candidates: const [
        'tenggelam (karena berat)',
        'anjing',
        'burung; ikan',
        'ikan; batu',
        'api',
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
    expect(pool.decoys, ['tenggelam (karena berat)', 'anjing', 'burung; ikan']);
  });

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

  test(
    'asks once more for the missing decoys and keeps the usable ones',
    () async {
      final entry = await addEntry('担保', 'たんぽ', 'jaminan');
      final other = await addEntry('猫', 'ねこ', 'kucing');
      await savePool(entry, Face.gloss);
      await savePool(other, Face.gloss);

      final client = _RoundsClient(
        [
          {
            entry.id: ['pinjaman', 'menjamin', 'agunan'],
            other.id: ['anjing', 'burung', 'ikan'],
          },
          {
            entry.id: ['agunan', 'tabungan', 'warisan'],
          },
        ],
        flagged: {'agunan'},
      );
      final upgrade = UpgradeDecoyPools(
        decoys: decoys,
        llm: client,
        readings: const _NoReadings(),
      );
      await upgrade.run(now);

      expect(client.prompts, hasLength(2));
      expect(client.prompts.last.keys, ['${entry.id}']);
      final again = client.prompts.last['${entry.id}'] as Map<String, dynamic>;
      expect(again['keep'], ['pinjaman']);
      expect(again['rejected'], {
        'menjamin': DecoyRejection.overlap.hint,
        'agunan': DecoyRejection.alsoCorrect.hint,
      });
      final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
      expect(pool.source, DecoySources.llm);
      expect(pool.decoys, ['pinjaman', 'tabungan', 'warisan']);
      expect(upgrade.problemFor(entry.id, Face.gloss), isNull);
    },
  );

  test(
    'a failed second request keeps the other upgrades and says why',
    () async {
      final entry = await addEntry('担保', 'たんぽ', 'jaminan');
      final other = await addEntry('猫', 'ねこ', 'kucing');
      await savePool(entry, Face.gloss);
      await savePool(other, Face.gloss);

      final upgrade = UpgradeDecoyPools(
        decoys: decoys,
        llm: _RoundsClient([
          {
            entry.id: ['menjamin'],
            other.id: ['anjing', 'burung', 'ikan'],
          },
          null,
        ]),
        readings: const _NoReadings(),
      );
      await upgrade.run(now);

      expect(
        (await decoys.poolFor(other.id, Face.gloss))!.source,
        DecoySources.llm,
      );
      expect(
        (await decoys.poolFor(entry.id, Face.gloss))!.source,
        DecoySources.fallback,
      );
      expect(upgrade.problemFor(entry.id, Face.gloss), [
        (item: 'menjamin', reason: DecoyRejection.overlap),
      ]);
    },
  );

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

  test('same-spelling Glosses are excluded from meaning candidates', () async {
    final entry = await addEntry('人気', 'にんき', 'populer');
    await addEntry('人気', 'ひとけ', 'tanda kehidupan');
    await savePool(entry, Face.gloss);

    await UpgradeDecoyPools(
      decoys: decoys,
      llm: _BatchClient(
        candidates: const [
          'tanda kehidupan',
          'anjing',
          'burung',
          'ikan',
          'batu',
        ],
      ),
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
    expect(pool.decoys, ['anjing', 'burung', 'ikan']);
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
      hasLength(3),
    );
    for (final task in [LlmTask.decoys, LlmTask.verify]) {
      expect(
        [
          for (final request in client.requests)
            if (request.task == task) request.maxTokens,
        ],
        [32000, 32000, 16000],
      );
    }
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
    expect(client.requests.single.maxTokens, 8000);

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
      kanji: {
        entry.id: const [
          ['致', '室', '窒'],
        ],
      },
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
      kanji: {
        entry.id: const [
          ['到', '致', '室', '窒'],
        ],
      },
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

    final client = _BatchClient(
      kanji: {
        matched.id: const [
          ['鯉', '鮫', '鯛', '鰯', '鯨'],
        ],
        unmatched.id: const [
          ['鯉', '鮫', '鯛', '鰯', '鯨'],
        ],
      },
    );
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
    expect(generation.system, contains('your own better alternatives'));
    expect(generation.system, contains('one entry per kanji position'));
    final payload = jsonDecode(generation.prompt) as Map<String, dynamic>;
    expect(payload['${matched.id}']['local_candidates'], ['描', '狛', '犯']);
    expect(payload['${unmatched.id}']['local_candidates'], isEmpty);
    expect(
      client.requests.where((request) => request.task == LlmTask.verify),
      isEmpty,
    );
  });

  test('AI kanji decoys cover every position with balanced changes', () async {
    final entry = await addEntry('大学生活', 'だいがくせいかつ', 'kehidupan mahasiswa');
    await savePool(entry, Face.kanji);

    final client = _BatchClient(
      kanji: {
        entry.id: const [
          ['太', '犬', '天'],
          ['宇', '字', '覚'],
          ['性', '牛', '星'],
          ['括', '喝', '渇'],
        ],
      },
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
    expect(pool.status, DecoyPoolStatus.ready);
    expect(pool.source, DecoySources.llm);
    expect(pool.decoys, hasLength(3));

    final changedSets = [
      for (final decoy in pool.decoys)
        {
          for (var index = 0; index < entry.kanji.length; index++)
            if (decoy[index] != entry.kanji[index]) index,
        },
    ];
    expect(changedSets, everyElement(isNotEmpty));
    expect(changedSets.expand((changed) => changed).toSet(), {0, 1, 2, 3});
    expect([for (final changed in changedSets) changed.length]..sort(), [
      1,
      1,
      2,
    ]);

    final generation = client.requests.singleWhere(
      (request) => request.task == LlmTask.decoys,
    );
    expect(generation.maxTokens, 8000);
    final payload = jsonDecode(generation.prompt) as Map<String, dynamic>;
    expect(payload['${entry.id}']['alternatives_per_position'], 3);
  });

  test(
    'kanji requests ask five alternatives per position up to three kanji',
    () async {
      final short = await addEntry('大学', 'だいがく', 'kuliah');
      final long = await addEntry('大学生活', 'だいがくせいかつ', 'kehidupan mahasiswa');
      await savePool(short, Face.kanji);
      await savePool(long, Face.kanji);

      final client = _BatchClient(
        kanji: {
          short.id: const [
            ['太', '犬', '天'],
            ['宇', '字', '覚'],
          ],
          long.id: const [
            ['太', '犬', '天'],
            ['宇', '字', '覚'],
            ['性', '牛', '星'],
            ['括', '喝', '渇'],
          ],
        },
      );
      await UpgradeDecoyPools(
        decoys: decoys,
        llm: client,
        readings: const _NoReadings(),
      ).run(now);

      final generation = client.requests.singleWhere(
        (request) => request.task == LlmTask.decoys,
      );
      final payload = jsonDecode(generation.prompt) as Map<String, dynamic>;
      expect(payload['${short.id}']['alternatives_per_position'], 5);
      expect(payload['${long.id}']['alternatives_per_position'], 3);
      expect(generation.system, contains('alternatives_per_position'));
    },
  );

  test('local look-alikes fill a position omitted by the model', () async {
    final entry = await addEntry('大学', 'だいがく', 'kuliah');
    await savePool(entry, Face.kanji);

    final client = _BatchClient(
      kanji: {
        entry.id: const [
          ['太'],
          [],
        ],
      },
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
    expect(pool.status, DecoyPoolStatus.ready);
    expect(pool.source, DecoySources.llm);
    expect(pool.decoys.any((decoy) => decoy[0] != entry.kanji[0]), isTrue);
    expect(pool.decoys.any((decoy) => decoy[1] != entry.kanji[1]), isTrue);
  });

  test('an LLM kanji reply missing a position fails the upgrade', () async {
    final entry = await addEntry('猫鰐', 'ねこわに', 'kucing buaya');
    await savePool(entry, Face.kanji);

    final client = _BatchClient(
      kanji: {
        entry.id: const [
          ['描', '苗', '猶'],
          [],
        ],
      },
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
    expect(pool.source, DecoySources.fallback);
    expect(pool.status, DecoyPoolStatus.failed);
    expect(pool.decoys, isEmpty);
    final job = (await decoys.jobFor(entry.id))!;
    expect(job.attempts, 1);
    expect(job.nextRetryAt, isNotNull);
  });

  test('kanji alternatives preserve embedded kana in place', () async {
    final entry = await addEntry('取り戻す', 'とりもどす', 'mengambil kembali');
    await savePool(entry, Face.kanji);

    final client = _BatchClient(
      kanji: {
        entry.id: const [
          ['耳', '最'],
          ['戾'],
        ],
      },
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
    expect(pool.status, DecoyPoolStatus.ready);
    expect(pool.source, DecoySources.llm);
    final changedSets = [
      for (final decoy in pool.decoys)
        {
          for (var index = 0; index < entry.kanji.length; index++)
            if (decoy[index] != entry.kanji[index]) index,
        },
    ];
    expect(changedSets.expand((changed) => changed).toSet(), {0, 2});
    for (final decoy in pool.decoys) {
      expect(decoy, hasLength(4));
      expect(decoy[1], 'り');
      expect(decoy[3], 'す');
    }
  });

  test('malformed and original LLM kanji alternatives are ignored', () async {
    final entry = await addEntry('至る', 'いたる', 'mencapai');
    await savePool(entry, Face.kanji);

    final client = _BatchClient(
      kanji: {
        entry.id: const [
          ['至', 'る至', '到', '致', '室', '窒'],
        ],
      },
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
    expect(pool.status, DecoyPoolStatus.ready);
    expect(pool.decoys, hasLength(3));
    expect(pool.decoys, everyElement(allOf(hasLength(2), endsWith('る'))));
    expect(pool.decoys, isNot(contains('至る')));
  });

  test('background meaning upgrades drop a 49-character decoy', () async {
    final entry = await addEntry('猫', 'ねこ', 'kucing');
    await savePool(entry, Face.gloss);

    final client = _BatchClient(
      candidates: ['x' * 49, 'anjing', 'burung', 'ikan', 'batu', 'api'],
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
    expect(pool.status, DecoyPoolStatus.ready);
    expect(pool.decoys, ['anjing', 'burung', 'ikan']);
  });

  test('repeated kanji positions stay separate in generated decoys', () async {
    final entry = await addEntry('人人', 'ひとびと', 'setiap orang');
    await savePool(entry, Face.kanji);

    final client = _BatchClient(
      kanji: {
        entry.id: const [
          ['入'],
          ['八'],
        ],
      },
    );
    await UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
    expect(pool.status, DecoyPoolStatus.ready);
    expect(pool.source, DecoySources.llm);
    final changedSets = [
      for (final decoy in pool.decoys)
        {
          for (var index = 0; index < entry.kanji.length; index++)
            if (decoy[index] != entry.kanji[index]) index,
        },
    ];
    expect(changedSets.expand((changed) => changed).toSet(), {0, 1});
  });

  test('malformed kanji responses do not save local pools as LLM', () async {
    Future<void> expectFailure(
      String kanji,
      String reading,
      String gloss,
      String Function(int id) response,
    ) async {
      final entry = await addEntry(kanji, reading, gloss);
      await savePool(entry, Face.kanji);
      final client = _FixedClient(response(entry.id));
      await UpgradeDecoyPools(
        decoys: decoys,
        llm: client,
        readings: const _NoReadings(),
      ).run(now);
      final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
      expect(pool.source, DecoySources.fallback);
      expect(pool.status, DecoyPoolStatus.failed);
      expect((await decoys.jobFor(entry.id))?.attempts, 1);
    }

    await expectFailure(
      '猫',
      'ねこ',
      'kucing',
      (id) => jsonEncode({
        '$id': ['描', '苗', '猶'],
      }),
    );
    await expectFailure(
      '犬',
      'いぬ',
      'anjing',
      (_) => jsonEncode({
        '999': [
          ['描'],
        ],
      }),
    );
    await expectFailure('鳥', 'とり', 'burung', (_) => 'not json');
  });

  test('one malformed kanji reply does not cost the other Entries', () async {
    final entry = await addEntry('猫', 'ねこ', 'kucing');
    final others = [
      await addEntry('犬', 'いぬ', 'anjing'),
      await addEntry('鳥', 'とり', 'burung'),
    ];
    for (final saved in [entry, ...others]) {
      await savePool(saved, Face.kanji);
    }

    await UpgradeDecoyPools(
      decoys: decoys,
      llm: _FixedClient(
        jsonEncode({
          '${entry.id}': [
            ['描', '狛', '犯', '狩', '狐'],
          ],
          '${others[0].id}': 'not positions',
          '${others[1].id}': ['not alternatives'],
        }),
      ),
      readings: const _NoReadings(),
    ).run(now);

    final pool = (await decoys.poolFor(entry.id, Face.kanji))!;
    expect(pool.source, DecoySources.llm);
    expect(pool.isReady, isTrue);
    for (final other in others) {
      expect((await decoys.jobFor(other.id))?.attempts, 1);
    }
  });

  for (final kind in const [
    LlmFailureKind.auth,
    LlmFailureKind.rateLimit,
    LlmFailureKind.server,
  ]) {
    test('a ${kind.name} failure stops the run and costs no attempt', () async {
      for (var index = 0; index < 11; index++) {
        final entry = await addEntry('猫$index', 'ねこ$index', 'kucing$index');
        await savePool(entry, Face.gloss);
      }
      final down = _BatchClient(failure: LlmFailure(kind, 'down'));
      await UpgradeDecoyPools(
        decoys: decoys,
        llm: down,
        readings: const _NoReadings(),
      ).run(now);

      expect(down.requests, hasLength(1));
      final jobs = await db.select(db.generationJobs).get();
      expect(jobs.map((job) => job.attempts), everyElement(0));
      expect(jobs.map((job) => job.nextRetryAt), everyElement(isNull));

      final fixed = _BatchClient(
        candidates: const ['anjing', 'burung', 'ikan', 'batu', 'api'],
      );
      await UpgradeDecoyPools(
        decoys: decoys,
        llm: fixed,
        readings: const _NoReadings(),
      ).run(now);
      final pools = await (db.select(
        db.decoyPools,
      )..where((pool) => pool.face.equals('gloss'))).get();
      expect(pools.map((pool) => pool.source), everyElement('llm'));
    });
  }

  // A widget test, for its fake clock.
  testWidgets('a rate-limited run continues by itself', (tester) async {
    var kind = LlmFailureKind.rateLimit;
    final client = _FailingClient(() => kind);
    await UpgradeDecoyPools(
      decoys: _OneTargetDecoys(),
      llm: client,
      readings: const _NoReadings(),
    ).run(now);
    expect(client.calls, 1);

    // A rejected key needs the user, so nothing is scheduled after it.
    kind = LlmFailureKind.auth;
    await tester.pump(const Duration(minutes: 5));
    expect(client.calls, 2);
    await tester.pump(const Duration(hours: 1));
    expect(client.calls, 2);
  });

  test('a failing upgrade keeps backing off across app starts', () async {
    final entry = await addEntry('猫', 'ねこ', 'kucing');
    await savePool(
      entry,
      Face.gloss,
      items: const ['anjing', 'burung', 'ikan'],
      status: DecoyPoolStatus.ready,
    );
    for (final (face, items) in const [
      (Face.kanji, ['描', '狛', '犯']),
      (Face.reading, ['ねご', 'ぬこ', 'めこ']),
    ]) {
      await savePool(
        entry,
        face,
        source: DecoySources.manual,
        items: items,
        status: DecoyPoolStatus.ready,
      );
    }
    final client = _BatchClient(
      failure: const LlmFailure(LlmFailureKind.network, 'down'),
    );

    // Every start is an hour later: past the 1 to 32 minute waits, but not
    // past the 64 minutes the seventh failure asks for.
    for (var start = 0; start < 8; start++) {
      final at = now.add(Duration(hours: start));
      await FillDecoyPools(
        decoys: decoys,
        readings: const _NoReadings(),
      ).retryDue(at);
      await UpgradeDecoyPools(
        decoys: decoys,
        llm: client,
        readings: const _NoReadings(),
      ).run(at);
    }

    expect(client.requests, hasLength(7));
    expect((await decoys.jobFor(entry.id))?.attempts, 7);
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

  test('drops a reply for a Gloss edited while the LLM was working', () async {
    final entry = await addEntry('冷たい', 'つめたい', 'panas');
    await savePool(entry, Face.gloss);
    final client = _PendingLlmClient();
    final running = UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);
    await client.started.future;

    final edited = Entry(
      id: entry.id,
      kanji: entry.kanji,
      reading: entry.reading,
      gloss: 'dingin',
      glossLanguage: entry.glossLanguage,
      partOfSpeech: entry.partOfSpeech,
    );
    await entries.update(deckId, edited, materialiseCards(edited), now);
    client.finish(
      jsonEncode({
        '${entry.id}': const ['dingin', 'merah', 'biru', 'hijau', 'putih'],
      }),
    );
    await running;

    // The same run asks again for the new Gloss, so the pool still upgrades.
    final pool = (await decoys.poolFor(entry.id, Face.gloss))!;
    expect(pool.source, DecoySources.llm);
    expect(pool.decoys, ['merah', 'biru', 'hijau']);
  });

  test('ignores a reply for an Entry deleted meanwhile', () async {
    final entry = await addEntry('猫', 'ねこ', 'kucing');
    await savePool(entry, Face.gloss);
    final client = _PendingLlmClient();
    final running = UpgradeDecoyPools(
      decoys: decoys,
      llm: client,
      readings: const _NoReadings(),
    ).run(now);
    await client.started.future;

    await entries.delete(entry.id);
    client.finish(
      jsonEncode({
        '${entry.id}': const ['anjing', 'burung', 'ikan', 'batu', 'api'],
      }),
    );
    await running;

    expect(await db.select(db.decoyPools).get(), isEmpty);
    expect(await db.select(db.generationJobs).get(), isEmpty);
  });
}
