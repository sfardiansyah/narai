import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../deck/domain/deck.dart';
import '../../decoy/domain/decoy_pool.dart';
import '../../llm/domain/llm.dart';
import '../../note/domain/card.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import '../../review/domain/grade.dart';
import '../domain/backup.dart';

/// Serializes the database to a versioned JSON file and restores it.
class DatabaseBackup implements BackupRepository {
  const DatabaseBackup(this.db);

  final AppDatabase db;

  // Legacy format marker; changing it would break importing older backups.
  static const format = 'seikai-backup';

  /// The schema of the first public release, 0.1.0.
  static const _oldestSchemaVersion = 6;

  /// Every table in insertion order. Generation Jobs restore with their pools
  /// so pending and failed pools keep retrying; API keys live in secure
  /// storage, never in SQLite.
  static const _tables = [
    'decks',
    'entries',
    'generation_jobs',
    'cards',
    'decoy_pools',
    'decoy_reports',
    'decoy_cache',
    'review_sessions',
    'review_logs',
    'llm_providers',
    'llm_usage',
    'llm_routes',
    'dictionary_meta',
    'settings',
  ];

  /// Describes the pack file on this phone, which a backup does not carry, so
  /// a restore validates it but keeps the local row.
  static const _deviceTable = 'dictionary_meta';

  static const _deleteOrder = [
    'review_logs',
    'review_sessions',
    'decoy_reports',
    'decoy_pools',
    'generation_jobs',
    'cards',
    'llm_routes',
    'llm_usage',
    'llm_providers',
    'entries',
    'decks',
    'decoy_cache',
    'settings',
  ];

  @override
  Future<String> export() async {
    final tables = <String, Object?>{};
    for (final table in _tables) {
      final rows = await db.customSelect('SELECT * FROM $table').get();
      tables[table] = [for (final row in rows) row.data];
    }
    return const JsonEncoder.withIndent('  ').convert({
      'format': format,
      'schemaVersion': db.schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'tables': tables,
    });
  }

  @override
  Future<void> import(String contents) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(contents);
    } on FormatException {
      throw const BackupException.invalid();
    }
    if (decoded is! Map<String, dynamic> || decoded['format'] != format) {
      throw const BackupException.invalid();
    }
    final version = decoded['schemaVersion'];
    if (version is! int) throw const BackupException.invalid();
    if (version < _oldestSchemaVersion || version > db.schemaVersion) {
      throw BackupException.unsupportedVersion(
        foundVersion: version,
        supportedVersion: db.schemaVersion,
      );
    }
    final rawTables = decoded['tables'];
    if (rawTables is! Map<String, dynamic>) {
      throw const BackupException.invalid();
    }

    final tableInfo = {
      for (final table in db.allTables) table.actualTableName: table,
    };
    final columns = <String, List<String>>{};
    final rowsByTable = <String, List<Map<String, Object?>>>{};
    final legacyJobs = !rawTables.containsKey('generation_jobs');
    for (final table in _tables) {
      final info = tableInfo[table]!;
      final expected = [for (final column in info.$columns) column.name];
      columns[table] = expected;
      final rawRows = rawTables.containsKey(table)
          ? rawTables[table]
          : table == 'generation_jobs'
          ? const <Object?>[]
          : null;
      if (rawRows is! List) throw const BackupException.invalid();
      final rows = <Map<String, Object?>>[];
      for (final rawRow in rawRows) {
        if (version < 7 && table == 'cards' && rawRow is Map) {
          rawRow['revisit_pending'] = 0;
        }
        final row = _validateRow(table, info, rawRow);
        rows.add(row);
      }
      rowsByTable[table] = rows;
    }

    await db.transaction(() async {
      db.markDataReplaced();
      for (final table in _deleteOrder) {
        await db.customStatement('DELETE FROM $table');
      }
      for (final table in _tables) {
        if (table == _deviceTable) continue;
        final tableColumns = columns[table]!;
        final placeholders = List.filled(tableColumns.length, '?').join(', ');
        final sql =
            'INSERT INTO $table (${tableColumns.join(', ')}) '
            'VALUES ($placeholders)';
        for (final row in rowsByTable[table]!) {
          final values = [
            for (final column in tableColumns)
              switch (row[column]) {
                final bool value => value ? 1 : 0,
                final value => value,
              },
          ];
          await db.customStatement(sql, values);
        }
      }
      if (legacyJobs) await _rebuildJobsForUnfinishedPools();
    });
  }

  /// Older backups predate the saved retry queue; pending and failed pools
  /// need a Generation Job so the local fill retries them after restore.
  Future<void> _rebuildJobsForUnfinishedPools() async {
    final pools = await db.select(db.decoyPools).get();
    final facesByEntry = <int, Set<String>>{};
    for (final pool in pools) {
      if (pool.status == 'ready') continue;
      facesByEntry.putIfAbsent(pool.entryId, () => {}).add(pool.face);
    }
    for (final entry in facesByEntry.entries) {
      await db
          .into(db.generationJobs)
          .insert(
            GenerationJobsCompanion.insert(
              entryId: entry.key,
              faces: (entry.value.toList()..sort()).join(','),
            ),
          );
    }
  }

  Map<String, Object?> _validateRow(
    String table,
    TableInfo info,
    Object? rawRow,
  ) {
    if (rawRow is! Map) throw const BackupException.invalid();
    final expectedColumns = info.$columns;
    final expectedKeys = {for (final column in expectedColumns) column.name};
    if (rawRow.length != expectedKeys.length ||
        rawRow.keys.any(
          (key) => key is! String || !expectedKeys.contains(key),
        )) {
      throw const BackupException.invalid();
    }
    final row = <String, Object?>{};
    for (final column in expectedColumns) {
      final value = rawRow[column.name];
      if (!_typeOk(column, value)) throw const BackupException.invalid();
      row[column.name] = value;
    }
    _validateValues(table, row);
    return row;
  }

  static bool _typeOk(GeneratedColumn column, Object? value) {
    if (value == null) return column.$nullable;
    final type = column.type;
    if (type == DriftSqlType.bool) {
      return value is bool || (value is int && (value == 0 || value == 1));
    }
    if (type == DriftSqlType.int || type == DriftSqlType.dateTime) {
      return value is int;
    }
    if (type == DriftSqlType.double) return value is num;
    if (type == DriftSqlType.string) return value is String;
    return false;
  }

  void _validateValues(String table, Map<String, Object?> row) {
    switch (table) {
      case 'decks':
        _oneOf(
          row,
          'meaning_lang',
          GlossLanguage.values.map((language) => language.name),
        );
        _validDirections(row['enabled_directions'] as String);
        break;
      case 'entries':
        _oneOf(row, 'writing', WritingType.values.map((type) => type.name));
        break;
      case 'cards':
        _oneOf(row, 'prompt_face', Face.values.map((face) => face.name));
        _oneOf(row, 'answer_face', Face.values.map((face) => face.name));
        if (row['prompt_face'] == row['answer_face']) {
          throw const BackupException.invalid();
        }
        _oneOf(row, 'state', CardState.values.map((state) => state.stored));
        break;
      case 'decoy_pools':
        _oneOf(row, 'field', Face.values.map((face) => face.name));
        _oneOf(
          row,
          'status',
          DecoyPoolStatus.values.map((status) => status.stored),
        );
        _jsonStringList(row['items']);
        break;
      case 'review_logs':
        _oneOf(row, 'rating', Grade.values.map((grade) => grade.name));
        break;
      case 'llm_providers':
        _oneOf(row, 'type', LlmProviderType.values.map((type) => type.name));
        break;
    }
  }

  void _validDirections(String value) {
    if (value.isEmpty) return;
    try {
      final decoded = jsonDecode(value);
      if (decoded is! List) throw const FormatException();
      decodeCardDirections(value);
    } on FormatException {
      throw const BackupException.invalid();
    }
  }

  void _jsonStringList(Object? value) {
    try {
      final decoded = jsonDecode(value as String);
      if (decoded is List && decoded.every((item) => item is String)) return;
    } on FormatException {
      // Fall through to the shared invalid-backup error.
    }
    throw const BackupException.invalid();
  }

  void _oneOf(
    Map<String, Object?> row,
    String column,
    Iterable<String> allowed,
  ) {
    final value = row[column];
    if (value is String && allowed.contains(value)) return;
    throw const BackupException.invalid();
  }
}
