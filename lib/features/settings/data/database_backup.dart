import 'dart:convert';

import '../../../core/database/database.dart';
import '../domain/backup.dart';

/// Serializes the database to a versioned JSON file and restores it.
class DatabaseBackup implements BackupRepository {
  const DatabaseBackup(this.db);

  final AppDatabase db;

  // Legacy format marker; changing it would break importing older backups.
  static const format = 'seikai-backup';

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
    'dictionary_meta',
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
    if (version != db.schemaVersion) {
      throw BackupException.unsupportedVersion(
        foundVersion: version,
        supportedVersion: db.schemaVersion,
      );
    }
    final rawTables = decoded['tables'];
    if (rawTables is! Map<String, dynamic>) {
      throw const BackupException.invalid();
    }

    final columns = <String, List<String>>{};
    final rowsByTable = <String, List<Map<String, Object?>>>{};
    final legacyJobs = !rawTables.containsKey('generation_jobs');
    for (final table in _tables) {
      final info = await db.customSelect('PRAGMA table_info($table)').get();
      final expected = [for (final row in info) row.read<String>('name')];
      columns[table] = expected;
      final rawRows = rawTables.containsKey(table)
          ? rawTables[table]
          : table == 'generation_jobs'
          ? const <Object?>[]
          : null;
      if (rawRows is! List) throw const BackupException.invalid();
      final rows = <Map<String, Object?>>[];
      for (final rawRow in rawRows) {
        final row = _validateRow(rawRow, expected);
        rows.add(row);
      }
      rowsByTable[table] = rows;
    }

    await db.transaction(() async {
      for (final table in _deleteOrder) {
        await db.customStatement('DELETE FROM $table');
      }
      for (final table in _tables) {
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

  Map<String, Object?> _validateRow(Object? rawRow, List<String> columns) {
    if (rawRow is! Map) throw const BackupException.invalid();
    final expectedKeys = columns.toSet();
    if (rawRow.length != expectedKeys.length ||
        rawRow.keys.any(
          (key) => key is! String || !expectedKeys.contains(key),
        )) {
      throw const BackupException.invalid();
    }
    final row = <String, Object?>{};
    for (final column in columns) {
      final value = rawRow[column];
      if (value != null &&
          value is! num &&
          value is! String &&
          value is! bool) {
        throw const BackupException.invalid();
      }
      row[column] = value;
    }
    return row;
  }
}
