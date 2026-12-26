import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/settings/data/database_backup.dart';
import 'package:narai/features/settings/domain/backup.dart';

const _includedTables = [
  'decks',
  'entries',
  'cards',
  'decoy_pools',
  'decoy_reports',
  'generation_jobs',
  'decoy_cache',
  'review_sessions',
  'review_logs',
  'llm_providers',
  'llm_usage',
  'llm_routes',
  'dictionary_meta',
  'settings',
];

Future<Map<String, List<String>>> _dump(AppDatabase db) async {
  final result = <String, List<String>>{};
  for (final table in _includedTables) {
    final rows = await db.customSelect('SELECT * FROM $table').get();
    result[table] = [for (final row in rows) jsonEncode(row.data)]..sort();
  }
  return result;
}

Future<void> _seed(AppDatabase db) async {
  final at = DateTime.utc(2026, 12, 1, 9, 30);
  final deckId = await db
      .into(db.decks)
      .insert(
        DecksCompanion.insert(
          name: 'Japanese',
          glossLang: 'id',
          enabledDirections: const Value('["kanji","reading"]'),
          createdAt: at,
        ),
      );
  final entryId = await db
      .into(db.entries)
      .insert(
        EntriesCompanion.insert(
          deckId: Value(deckId),
          writing: 'kanji',
          kanji: '猫',
          reading: 'ねこ',
          gloss: 'kucing',
          pos: const Value('n'),
          exampleJa: const Value('猫が好きです。'),
          exampleTr: const Value('Saya suka kucing.'),
          createdAt: at,
        ),
      );
  final cardId = await db
      .into(db.cards)
      .insert(
        CardsCompanion.insert(
          entryId: entryId,
          promptFace: 'kanji',
          answerFace: 'gloss',
          due: at,
          stability: const Value(2.5),
          difficulty: const Value(4.2),
          reps: const Value(3),
          lapses: const Value(1),
          state: const Value('review'),
          lastReview: Value(at),
        ),
      );
  final poolId = await db
      .into(db.decoyPools)
      .insert(
        DecoyPoolsCompanion.insert(
          entryId: entryId,
          face: 'gloss',
          lang: const Value('id'),
          items: '["anjing","burung","ikan"]',
          status: const Value('ready'),
          source: const Value('llm'),
          promptVersion: const Value('1'),
          updatedAt: at,
        ),
      );
  await db
      .into(db.decoyReports)
      .insert(
        DecoyReportsCompanion.insert(
          poolId: poolId,
          item: 'anjing',
          reportedAt: at,
        ),
      );
  await db
      .into(db.generationJobs)
      .insert(
        GenerationJobsCompanion.insert(
          entryId: entryId,
          faces: 'gloss',
          attempts: const Value(1),
          nextRetryAt: Value(at),
        ),
      );
  await db
      .into(db.decoyCache)
      .insert(
        DecoyCacheCompanion.insert(
          word: '猫',
          reading: 'ねこ',
          lang: 'id',
          payload: '{"decoys":["anjing"]}',
        ),
      );
  final sessionId = await db
      .into(db.reviewSessions)
      .insert(
        ReviewSessionsCompanion.insert(
          roundSize: 7,
          startedAt: at,
          endedAt: Value(at.add(const Duration(minutes: 5))),
        ),
      );
  await db
      .into(db.reviewLogs)
      .insert(
        ReviewLogsCompanion.insert(
          cardId: cardId,
          sessionId: Value(sessionId),
          roundNo: const Value(1),
          grade: 'good',
          correct: true,
          chosenOption: 'kucing',
          responseMs: 1200,
          guessed: const Value(false),
          reviewedAt: at,
        ),
      );
  final providerId = await db
      .into(db.llmProviders)
      .insert(
        LlmProvidersCompanion.insert(
          type: 'deepseek',
          label: 'DeepSeek',
          baseUrl: const Value('https://api.deepseek.com'),
          defaultModel: const Value('deepseek-chat'),
          priority: const Value(1),
          dailyTokenCap: const Value(50000),
          dailyCostCap: const Value(0.5),
          aiConsented: const Value(true),
        ),
      );
  await db
      .into(db.llmUsage)
      .insert(
        LlmUsageCompanion.insert(
          providerId: providerId,
          task: 'decoys',
          inputTokens: const Value(100),
          cachedTokens: const Value(20),
          outputTokens: const Value(30),
          createdAt: at,
        ),
      );
  await db
      .into(db.llmRoutes)
      .insert(
        LlmRoutesCompanion.insert(
          task: 'decoys',
          providerId: providerId,
          model: const Value('deepseek-chat'),
        ),
      );
  await db
      .into(db.dictionaryMeta)
      .insert(
        DictionaryMetaCompanion.insert(
          version: '2026.12',
          checksum: 'abc123',
          downloadedAt: at,
        ),
      );
  await db
      .into(db.settings)
      .insert(SettingsCompanion.insert(key: 'theme', value: 'dark'));
}

void main() {
  test('exports every table and round-trips', () async {
    final source = AppDatabase(NativeDatabase.memory());
    addTearDown(source.close);
    await _seed(source);

    final contents = await DatabaseBackup(source).export();
    final decoded = jsonDecode(contents) as Map<String, dynamic>;
    expect(decoded['format'], DatabaseBackup.format);
    expect(decoded['schemaVersion'], source.schemaVersion);
    final tables = decoded['tables'] as Map<String, dynamic>;
    expect(tables.keys.toSet(), _includedTables.toSet());
    expect(tables.containsKey('generation_jobs'), isTrue);
    expect(contents, isNot(contains('api_key')));
    expect(contents, isNot(contains('apiKey')));

    final copied = AppDatabase(NativeDatabase.memory());
    addTearDown(copied.close);
    // Pre-existing data must be replaced, not merged.
    await copied
        .into(copied.decks)
        .insert(
          DecksCompanion.insert(
            name: 'Old',
            glossLang: 'id',
            createdAt: DateTime.utc(2020),
          ),
        );
    await DatabaseBackup(copied).import(contents);

    final expected = await _dump(source);
    final actual = await _dump(copied);
    for (final table in _includedTables) {
      // The installed pack belongs to the phone, not to the backup.
      if (table == 'dictionary_meta') continue;
      expect(actual[table], expected[table], reason: table);
    }
    expect(actual['dictionary_meta'], isEmpty);
    expect(actual['generation_jobs'], isNotEmpty);

    // Fresh ids after import keep auto-incrementing past restored ids.
    final nextId = await copied
        .into(copied.decks)
        .insert(
          DecksCompanion.insert(
            name: 'After import',
            glossLang: 'id',
            createdAt: DateTime.utc(2027),
          ),
        );
    expect(nextId, greaterThan(1));
  });

  test(
    'imports an older backup without jobs and retries pending pools',
    () async {
      final source = AppDatabase(NativeDatabase.memory());
      addTearDown(source.close);
      await _seed(source);
      await (source.update(source.decoyPools))
          .write(const DecoyPoolsCompanion(status: Value('pending')));
      final decoded = jsonDecode(
        await DatabaseBackup(source).export(),
      ) as Map<String, dynamic>;
      final tables = decoded['tables'] as Map<String, dynamic>;
      tables.remove('generation_jobs');

      final target = AppDatabase(NativeDatabase.memory());
      addTearDown(target.close);
      await DatabaseBackup(target).import(jsonEncode(decoded));

      final pools = await target.select(target.decoyPools).get();
      expect(pools.single.status, 'pending');
      final jobs = await target.select(target.generationJobs).get();
      expect(jobs, hasLength(1));
      expect(jobs.single.entryId, pools.single.entryId);
      expect(jobs.single.faces.split(','), ['gloss']);
    },
  );

  test('imports a version 6 backup written by the public 0.1.0', () async {
    final source = AppDatabase(NativeDatabase.memory());
    addTearDown(source.close);
    await _seed(source);
    final decoded = jsonDecode(
      await DatabaseBackup(source).export(),
    ) as Map<String, dynamic>;
    decoded['schemaVersion'] = 6;
    final cards = (decoded['tables'] as Map<String, dynamic>)['cards'] as List;
    for (final card in cards) {
      (card as Map).remove('revisit_pending');
    }

    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);
    await DatabaseBackup(target).import(jsonEncode(decoded));

    final restored = await target.select(target.cards).get();
    expect(restored, hasLength(cards.length));
    expect(restored.map((card) => card.revisitPending), everyElement(isFalse));
    expect((await target.select(target.entries).get()).single.gloss, 'kucing');
    expect(await target.select(target.reviewLogs).get(), isNotEmpty);
  });

  test('imports a version 7 backup written by 0.2.1', () async {
    final source = AppDatabase(NativeDatabase.memory());
    addTearDown(source.close);
    await _seed(source);
    final decoded = jsonDecode(
      await DatabaseBackup(source).export(),
    ) as Map<String, dynamic>;
    decoded['schemaVersion'] = 7;

    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);
    await DatabaseBackup(target).import(jsonEncode(decoded));

    expect((await target.select(target.entries).get()).single.gloss, 'kucing');
    expect(await target.select(target.reviewLogs).get(), isNotEmpty);
  });

  test('refuses a backup with a mismatched schema version', () async {
    final source = AppDatabase(NativeDatabase.memory());
    addTearDown(source.close);
    await _seed(source);
    final decoded = jsonDecode(
      await DatabaseBackup(source).export(),
    ) as Map<String, dynamic>;
    decoded['schemaVersion'] = 5;

    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);
    await target
        .into(target.decks)
        .insert(
          DecksCompanion.insert(
            name: 'Keep me',
            glossLang: 'id',
            createdAt: DateTime.utc(2020),
          ),
        );

    await expectLater(
      DatabaseBackup(target).import(jsonEncode(decoded)),
      throwsA(
        isA<BackupException>()
            .having(
              (error) => error.error,
              'error',
              BackupError.unsupportedSchemaVersion,
            )
            .having((error) => error.foundVersion, 'foundVersion', 5)
            .having(
              (error) => error.supportedVersion,
              'supportedVersion',
              target.schemaVersion,
            )
            .having(
              (error) => error.message,
              'message',
              contains('version 5 is not supported'),
            ),
      ),
    );
    final decks = await target.select(target.decks).get();
    expect(decks.map((deck) => deck.name), ['Keep me']);
  });

  test('refuses a bad enum value before changing data', () async {
    final source = AppDatabase(NativeDatabase.memory());
    addTearDown(source.close);
    await _seed(source);
    final decoded = jsonDecode(
      await DatabaseBackup(source).export(),
    ) as Map<String, dynamic>;
    final tables = decoded['tables'] as Map<String, dynamic>;
    (tables['decks'] as List).first['meaning_lang'] = 'fr';

    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);
    await target
        .into(target.decks)
        .insert(
          DecksCompanion.insert(
            name: 'Keep me',
            glossLang: 'id',
            createdAt: DateTime.utc(2020),
          ),
        );

    await expectLater(
      DatabaseBackup(target).import(jsonEncode(decoded)),
      throwsA(
        isA<BackupException>().having(
          (error) => error.error,
          'error',
          BackupError.invalidFile,
        ),
      ),
    );
    final decks = await target.select(target.decks).get();
    expect(decks.map((deck) => deck.name), ['Keep me']);
  });

  test('refuses a wrongly typed integer column before changing data', () async {
    final source = AppDatabase(NativeDatabase.memory());
    addTearDown(source.close);
    await _seed(source);
    final decoded = jsonDecode(
      await DatabaseBackup(source).export(),
    ) as Map<String, dynamic>;
    final tables = decoded['tables'] as Map<String, dynamic>;
    (tables['cards'] as List).first['reps'] = 'many';

    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);
    await target
        .into(target.decks)
        .insert(
          DecksCompanion.insert(
            name: 'Keep me',
            glossLang: 'id',
            createdAt: DateTime.utc(2020),
          ),
        );

    await expectLater(
      DatabaseBackup(target).import(jsonEncode(decoded)),
      throwsA(
        isA<BackupException>().having(
          (error) => error.error,
          'error',
          BackupError.invalidFile,
        ),
      ),
    );
    final decks = await target.select(target.decks).get();
    expect(decks.map((deck) => deck.name), ['Keep me']);
  });

  test(
    'refuses malformed and non-backup files without changing data',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db
          .into(db.decks)
          .insert(
            DecksCompanion.insert(
              name: 'Keep me',
              glossLang: 'id',
              createdAt: DateTime.utc(2020),
            ),
          );

      for (final contents in [
        'not json',
        '{}',
        jsonEncode({'format': DatabaseBackup.format, 'schemaVersion': 7}),
        jsonEncode({
          'format': 'other',
          'schemaVersion': 7,
          'tables': <String, Object?>{},
        }),
      ]) {
        await expectLater(
          DatabaseBackup(db).import(contents),
          throwsA(
            isA<BackupException>().having(
              (error) => error.error,
              'error',
              BackupError.invalidFile,
            ),
          ),
        );
      }
      expect(await db.select(db.decks).get(), hasLength(1));
    },
  );
}
