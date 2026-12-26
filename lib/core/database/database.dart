import 'package:drift/drift.dart';

part 'database.g.dart';

@DataClassName('DeckRow')
class Decks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get glossLang => text().named('meaning_lang')();
  TextColumn get enabledDirections =>
      text().withDefault(const Constant('[]'))();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('EntryRow')
class Entries extends Table {
  IntColumn get id => integer().autoIncrement()();

  // Kept nullable so rows saved before Deck selection existed survive; every
  // new Entry is written with its Deck.
  IntColumn get deckId => integer().nullable().references(Decks, #id)();
  TextColumn get writing => text()();
  TextColumn get kanji => text()();
  BoolColumn get kanjiEnabled => boolean().withDefault(const Constant(false))();
  TextColumn get reading => text()();
  TextColumn get gloss => text()();
  TextColumn get pos => text().nullable()();
  TextColumn get exampleJa => text().nullable()();
  TextColumn get exampleTr => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('CardRow')
@TableIndex(name: 'cards_due', columns: {#due})
@TableIndex(name: 'cards_entry', columns: {#entryId})
class Cards extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get entryId => integer().references(Entries, #id)();
  TextColumn get promptFace => text()();
  TextColumn get answerFace => text()();
  DateTimeColumn get due => dateTime()();
  RealColumn get stability => real().nullable()();
  RealColumn get difficulty => real().nullable()();
  IntColumn get reps => integer().withDefault(const Constant(0))();
  IntColumn get lapses => integer().withDefault(const Constant(0))();
  TextColumn get state => text().withDefault(const Constant('new'))();
  DateTimeColumn get lastReview => dateTime().nullable()();
  DateTimeColumn get buriedUntil => dateTime().nullable()();
  BoolColumn get unlocked => boolean().withDefault(const Constant(true))();
  BoolColumn get suspended => boolean().withDefault(const Constant(false))();
  BoolColumn get revisitPending =>
      boolean().withDefault(const Constant(false))();
}

@DataClassName('DecoyPoolRow')
@TableIndex(
  name: 'decoy_pools_entry_field_lang',
  columns: {#entryId, #face, #lang},
  unique: true,
)
class DecoyPools extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get entryId => integer().references(Entries, #id)();
  TextColumn get face => text().named('field')();
  TextColumn get lang => text().withDefault(const Constant(''))();
  TextColumn get items => text()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get source => text().withDefault(const Constant(''))();
  TextColumn get promptVersion => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime()();
}

@DataClassName('DecoyReportRow')
class DecoyReports extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get poolId => integer().references(DecoyPools, #id)();
  TextColumn get item => text()();
  DateTimeColumn get reportedAt => dateTime()();
}

@DataClassName('GenerationJobRow')
class GenerationJobs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get entryId => integer().references(Entries, #id)();
  TextColumn get faces => text().named('fields')();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
}

@DataClassName('DecoyCacheRow')
class DecoyCache extends Table {
  TextColumn get word => text()();
  TextColumn get reading => text()();
  TextColumn get lang => text()();
  TextColumn get payload => text()();

  @override
  Set<Column> get primaryKey => {word, reading, lang};
}

@DataClassName('ReviewSessionRow')
class ReviewSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get roundSize => integer()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
}

@DataClassName('ReviewLogRow')
@TableIndex(name: 'review_logs_card', columns: {#cardId})
class ReviewLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  IntColumn get sessionId =>
      integer().nullable().references(ReviewSessions, #id)();
  IntColumn get roundNo => integer().withDefault(const Constant(0))();
  TextColumn get grade => text().named('rating')();
  BoolColumn get correct => boolean()();
  TextColumn get chosenOption => text()();
  IntColumn get responseMs => integer()();
  BoolColumn get guessed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get reviewedAt => dateTime()();
}

@DataClassName('LlmProviderRow')
class LlmProviders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  TextColumn get label => text()();
  TextColumn get baseUrl => text().nullable()();
  TextColumn get defaultModel => text().nullable()();
  IntColumn get priority => integer().withDefault(const Constant(0))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  IntColumn get dailyTokenCap => integer().nullable()();
  RealColumn get dailyCostCap => real().nullable()();

  /// Set after the user accepts the AI data-sharing notice for this provider.
  BoolColumn get aiConsented => boolean().withDefault(const Constant(false))();
}

@DataClassName('LlmUsageRow')
class LlmUsage extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get providerId => integer().references(LlmProviders, #id)();
  TextColumn get task => text()();
  IntColumn get inputTokens => integer().withDefault(const Constant(0))();
  IntColumn get cachedTokens => integer().withDefault(const Constant(0))();
  IntColumn get outputTokens => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('LlmRouteRow')
class LlmRoutes extends Table {
  TextColumn get task => text()();
  IntColumn get providerId => integer().references(LlmProviders, #id)();
  TextColumn get model => text().nullable()();

  @override
  Set<Column> get primaryKey => {task};
}

@DataClassName('DictionaryMetaRow')
class DictionaryMeta extends Table {
  TextColumn get version => text()();
  TextColumn get checksum => text()();
  DateTimeColumn get downloadedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {version};
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Decks,
    Entries,
    Cards,
    DecoyPools,
    DecoyReports,
    GenerationJobs,
    DecoyCache,
    ReviewSessions,
    ReviewLogs,
    LlmProviders,
    LlmUsage,
    LlmRoutes,
    DictionaryMeta,
    Settings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  int _dataGeneration = 0;

  /// Incremented when import replaces every row, so background work started
  /// against the old data cannot save onto the restored rows.
  int get dataGeneration => _dataGeneration;

  void markDataReplaced() => _dataGeneration++;

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // The pre-release schema is replaced wholesale; no data migration.
        for (final table in _preReleaseTables) {
          await customStatement('DROP TABLE IF EXISTS $table');
        }
        await m.createAll();
        return;
      }
      if (from < 3) {
        await m.addColumn(cards, cards.lastReview);
      }
      if (from < 4) {
        await _migrateKanaCards();
      }
      if (from < 5) {
        await _addColumnIfMissing(m, llmProviders, llmProviders.dailyTokenCap);
        await _addColumnIfMissing(m, llmProviders, llmProviders.dailyCostCap);
        final routes = await customSelect(
          "SELECT name FROM sqlite_master "
          "WHERE type = 'table' AND name = 'llm_routes'",
        ).get();
        if (routes.isEmpty) await m.createTable(llmRoutes);
      }
      if (from < 6) {
        await _addColumnIfMissing(m, llmProviders, llmProviders.aiConsented);
      }
      if (from < 7) {
        final existingCards = await customSelect(
          "SELECT name FROM sqlite_master "
          "WHERE type = 'table' AND name = 'cards'",
        ).get();
        if (existingCards.isNotEmpty) {
          await _addColumnIfMissing(m, cards, cards.revisitPending);
        }
      }
      if (from < 8) {
        for (final (table, index, column) in const [
          ('cards', 'cards_entry', 'entry_id'),
          ('review_logs', 'review_logs_card', 'card_id'),
        ]) {
          final existing = await customSelect(
            "SELECT name FROM sqlite_master "
            "WHERE type = 'table' AND name = '$table'",
          ).get();
          if (existing.isEmpty) continue;
          await customStatement(
            'CREATE INDEX IF NOT EXISTS $index ON $table ($column)',
          );
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Kana-only Entries used to store their two Cards as kanji↔gloss, whose
  /// reverse Card has no fillable kanji Decoy pool. Move those Cards, pools and
  /// jobs to the Reading face in place so Review history survives.
  Future<void> _migrateKanaCards() async {
    const kanaOnly = '''
      SELECT id FROM entries
      WHERE writing IN ('kana', 'katakana')
        AND reading = kanji
        AND kanji_enabled = 0
    ''';
    await customStatement(
      "UPDATE cards SET prompt_face = 'reading' "
      "WHERE prompt_face = 'kanji' AND entry_id IN ($kanaOnly)",
    );
    await customStatement(
      "UPDATE cards SET answer_face = 'reading' "
      "WHERE answer_face = 'kanji' AND entry_id IN ($kanaOnly)",
    );
    await customStatement(
      "UPDATE decoy_pools SET field = 'reading' "
      "WHERE field = 'kanji' AND entry_id IN ($kanaOnly)",
    );
    await customStatement(
      "UPDATE generation_jobs SET fields = replace(fields, 'kanji', 'reading') "
      "WHERE entry_id IN ($kanaOnly)",
    );
  }

  Future<void> _addColumnIfMissing(
    Migrator m,
    TableInfo table,
    GeneratedColumn<Object> column,
  ) async {
    final info = await customSelect(
      'PRAGMA table_info(${table.actualTableName})',
    ).get();
    if (info.any((row) => row.read<String>('name') == column.name)) return;
    await m.addColumn(table, column);
  }
}

const _preReleaseTables = [
  'reviews',
  'decoys',
  'decoy_sets',
  'cards',
  'entries',
];
