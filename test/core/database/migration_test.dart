import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/seed.dart';

const _targetColumns = {
  'decks': {'id', 'name', 'meaning_lang', 'enabled_directions', 'created_at'},
  'entries': {
    'id',
    'deck_id',
    'writing',
    'kanji',
    'kanji_enabled',
    'reading',
    'gloss',
    'pos',
    'example_ja',
    'example_tr',
    'created_at',
  },
  'cards': {
    'id',
    'entry_id',
    'prompt_face',
    'answer_face',
    'due',
    'stability',
    'difficulty',
    'reps',
    'lapses',
    'state',
    'last_review',
    'buried_until',
    'unlocked',
    'suspended',
    'revisit_pending',
  },
  'decoy_pools': {
    'id',
    'entry_id',
    'field',
    'lang',
    'items',
    'status',
    'source',
    'prompt_version',
    'updated_at',
  },
  'decoy_reports': {'id', 'pool_id', 'item', 'reported_at'},
  'generation_jobs': {
    'id',
    'entry_id',
    'fields',
    'attempts',
    'next_retry_at',
    'status',
  },
  'decoy_cache': {'word', 'reading', 'lang', 'payload'},
  'review_sessions': {'id', 'round_size', 'started_at', 'ended_at'},
  'review_logs': {
    'id',
    'card_id',
    'session_id',
    'round_no',
    'rating',
    'correct',
    'chosen_option',
    'response_ms',
    'guessed',
    'reviewed_at',
  },
  'llm_providers': {
    'id',
    'type',
    'label',
    'base_url',
    'default_model',
    'priority',
    'enabled',
    'daily_token_cap',
    'daily_cost_cap',
    'ai_consented',
  },
  'llm_usage': {
    'id',
    'provider_id',
    'task',
    'input_tokens',
    'cached_tokens',
    'output_tokens',
    'created_at',
  },
  'llm_routes': {'task', 'provider_id', 'model'},
  'dictionary_meta': {'version', 'checksum', 'downloaded_at'},
  'settings': {'key', 'value'},
};

Future<Set<String>> _columns(AppDatabase db, String table) async {
  final rows = await db.customSelect('PRAGMA table_info($table)').get();
  return {for (final row in rows) row.read<String>('name')};
}

void main() {
  test('creates the baseline schema from scratch', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final rows = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    final tables = {for (final row in rows) row.read<String>('name')};
    expect(tables, containsAll(_targetColumns.keys));

    for (final table in _targetColumns.entries) {
      expect(await _columns(db, table.key), table.value, reason: table.key);
    }

    final index = await db
        .customSelect("PRAGMA index_info('decoy_pools_entry_field_lang')")
        .get();
    expect(
      {for (final row in index) row.read<String>('name')},
      {'entry_id', 'field', 'lang'},
    );

    expect(await db.select(db.decks).get(), isEmpty);
    expect(await db.select(db.cards).get(), isEmpty);
  });

  test('replaces the pre-release schema without carrying rows', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_migration');
    addTearDown(() => directory.delete(recursive: true));

    final legacy = sqlite3.open('${directory.path}/seikai.sqlite');
    legacy
      ..execute('CREATE TABLE entries (id INTEGER PRIMARY KEY, kanji TEXT)')
      ..execute('CREATE TABLE cards (id INTEGER PRIMARY KEY, entry INTEGER)')
      ..execute(
        'CREATE TABLE decoy_sets (id INTEGER PRIMARY KEY, entry INTEGER)',
      )
      ..execute(
        'CREATE TABLE decoys (id INTEGER PRIMARY KEY, decoy_set INTEGER)',
      )
      ..execute('CREATE TABLE reviews (id INTEGER PRIMARY KEY)')
      ..execute("INSERT INTO entries (kanji) VALUES ('猫')")
      ..execute('PRAGMA user_version = 1')
      ..close();

    final db = AppDatabase(
      NativeDatabase(File('${directory.path}/seikai.sqlite')),
    );
    addTearDown(db.close);

    expect(await db.select(db.entries).get(), isEmpty);

    final rows = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    final tables = {for (final row in rows) row.read<String>('name')};
    expect(tables, containsAll(_targetColumns.keys));
    expect(tables, isNot(contains('reviews')));
    expect(await _columns(db, 'entries'), _targetColumns['entries']);
  });

  test('adds last_review to a version 2 cards table', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_migration');
    addTearDown(() => directory.delete(recursive: true));

    final legacy = sqlite3.open('${directory.path}/seikai.sqlite');
    legacy
      ..execute('''
        CREATE TABLE cards (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          entry_id INTEGER NOT NULL,
          prompt_face TEXT NOT NULL,
          answer_face TEXT NOT NULL,
          due INTEGER NOT NULL,
          stability REAL,
          difficulty REAL,
          reps INTEGER NOT NULL DEFAULT 0,
          lapses INTEGER NOT NULL DEFAULT 0,
          state TEXT NOT NULL DEFAULT 'new',
          buried_until INTEGER,
          unlocked INTEGER NOT NULL DEFAULT 1,
          suspended INTEGER NOT NULL DEFAULT 0
        )
      ''')
      ..execute('''
        CREATE TABLE entries (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          writing TEXT,
          reading TEXT,
          kanji TEXT,
          kanji_enabled INTEGER NOT NULL DEFAULT 0
        )
      ''')
      ..execute(
        'CREATE TABLE decoy_pools (id INTEGER PRIMARY KEY, entry_id INTEGER, field TEXT)',
      )
      ..execute(
        'CREATE TABLE generation_jobs (id INTEGER PRIMARY KEY, entry_id INTEGER, fields TEXT)',
      )
      ..execute('''
        CREATE TABLE llm_providers (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          type TEXT NOT NULL,
          label TEXT NOT NULL,
          base_url TEXT,
          default_model TEXT,
          priority INTEGER NOT NULL DEFAULT 0,
          enabled INTEGER NOT NULL DEFAULT 1
        )
      ''')
      ..execute('PRAGMA user_version = 2')
      ..close();

    final db = AppDatabase(
      NativeDatabase(File('${directory.path}/seikai.sqlite')),
    );
    addTearDown(db.close);

    expect(await _columns(db, 'cards'), contains('last_review'));
  });

  test('adds provider caps and routes to a version 4 database', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_migration');
    addTearDown(() => directory.delete(recursive: true));

    final legacy = sqlite3.open('${directory.path}/seikai.sqlite');
    legacy
      ..execute('''
        CREATE TABLE llm_providers (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          type TEXT NOT NULL,
          label TEXT NOT NULL,
          base_url TEXT,
          default_model TEXT,
          priority INTEGER NOT NULL DEFAULT 0,
          enabled INTEGER NOT NULL DEFAULT 1
        )
      ''')
      ..execute(
        "INSERT INTO llm_providers (type, label) VALUES ('deepseek', 'DeepSeek')",
      )
      ..execute('PRAGMA user_version = 4')
      ..close();

    final db = AppDatabase(
      NativeDatabase(File('${directory.path}/seikai.sqlite')),
    );
    addTearDown(db.close);

    expect(
      await _columns(db, 'llm_providers'),
      containsAll({'daily_token_cap', 'daily_cost_cap'}),
    );
    expect(await _columns(db, 'llm_routes'), {'task', 'provider_id', 'model'});
    expect(await db.select(db.llmProviders).get(), hasLength(1));
  });

  test('adds revisit_pending to a version 6 cards table', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_migration');
    addTearDown(() => directory.delete(recursive: true));

    final legacy = sqlite3.open('${directory.path}/seikai.sqlite');
    legacy
      ..execute('''
        CREATE TABLE cards (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          entry_id INTEGER NOT NULL,
          prompt_face TEXT NOT NULL,
          answer_face TEXT NOT NULL,
          due INTEGER NOT NULL,
          stability REAL,
          difficulty REAL,
          reps INTEGER NOT NULL DEFAULT 0,
          lapses INTEGER NOT NULL DEFAULT 0,
          state TEXT NOT NULL DEFAULT 'new',
          buried_until INTEGER,
          unlocked INTEGER NOT NULL DEFAULT 1,
          suspended INTEGER NOT NULL DEFAULT 0,
          last_review INTEGER
        )
      ''')
      ..execute(
        "INSERT INTO cards (entry_id, prompt_face, answer_face, due) "
        "VALUES (1, 'kanji', 'gloss', 0)",
      )
      ..execute('PRAGMA user_version = 6')
      ..close();

    final db = AppDatabase(
      NativeDatabase(File('${directory.path}/seikai.sqlite')),
    );
    addTearDown(db.close);

    expect(await _columns(db, 'cards'), contains('revisit_pending'));
    final card = (await db.select(db.cards).get()).single;
    expect(card.revisitPending, isFalse);
  });

  test('adds the Card lookup indexes from version 7 and keeps rows', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_migration');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/seikai.sqlite');

    final created = AppDatabase(NativeDatabase(file));
    await seedReviewableEntry(created);
    await created.customStatement('DROP INDEX IF EXISTS cards_entry');
    await created.customStatement('DROP INDEX IF EXISTS review_logs_card');
    await created.customStatement('PRAGMA user_version = 7');
    await created.close();

    final migrated = AppDatabase(NativeDatabase(file));
    addTearDown(migrated.close);

    expect(await migrated.select(migrated.cards).get(), hasLength(1));
    expect(await migrated.select(migrated.entries).get(), hasLength(1));
    final indexes = await migrated
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
        .get();
    expect(
      indexes.map((row) => row.read<String>('name')),
      containsAll(['cards_entry', 'review_logs_card']),
    );
  });

  test('moves kana-only Cards to their Reading face from version 3', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_migration');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/seikai.sqlite');
    final at = DateTime.now();

    final created = AppDatabase(NativeDatabase(file));
    final deckId = await created
        .into(created.decks)
        .insert(
          DecksCompanion.insert(
            name: 'Kana',
            glossLang: GlossLanguage.id.name,
            createdAt: at,
          ),
        );
    final entryId = await created
        .into(created.entries)
        .insert(
          EntriesCompanion.insert(
            deckId: Value(deckId),
            writing: 'kana',
            kanji: 'する',
            reading: 'する',
            gloss: 'melakukan',
            createdAt: at,
          ),
        );
    final forward = await created
        .into(created.cards)
        .insert(
          CardsCompanion.insert(
            entryId: entryId,
            promptFace: 'kanji',
            answerFace: 'gloss',
            due: at,
          ),
        );
    await created
        .into(created.cards)
        .insert(
          CardsCompanion.insert(
            entryId: entryId,
            promptFace: 'gloss',
            answerFace: 'kanji',
            due: at,
          ),
        );
    await created
        .into(created.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: entryId,
            face: 'kanji',
            items: '[]',
            updatedAt: at,
          ),
        );
    await created
        .into(created.generationJobs)
        .insert(
          GenerationJobsCompanion.insert(
            entryId: entryId,
            faces: 'kanji,gloss',
          ),
        );
    await created
        .into(created.reviewLogs)
        .insert(
          ReviewLogsCompanion.insert(
            cardId: forward,
            grade: 'good',
            correct: true,
            chosenOption: 'する',
            responseMs: 500,
            reviewedAt: at,
          ),
        );
    await created.customStatement('PRAGMA user_version = 3');
    await created.close();

    final migrated = AppDatabase(NativeDatabase(file));
    addTearDown(migrated.close);

    final cards = await (migrated.select(
      migrated.cards,
    )..where((card) => card.entryId.equals(entryId))).get();
    expect(
      {for (final card in cards) (card.promptFace, card.answerFace)},
      {('reading', 'gloss'), ('gloss', 'reading')},
    );
    final pool = await (migrated.select(
      migrated.decoyPools,
    )..where((pool) => pool.entryId.equals(entryId))).getSingle();
    expect(pool.face, 'reading');
    final job = await (migrated.select(
      migrated.generationJobs,
    )..where((job) => job.entryId.equals(entryId))).getSingle();
    expect(job.faces, 'reading,gloss');
    expect(await migrated.select(migrated.reviewLogs).get(), hasLength(1));
  });
}
