import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import '../domain/dictionary.dart';

/// Reads the downloaded dictionary pack, a read-only SQLite file.
class SqliteDictionarySource implements ReadingSource {
  SqliteDictionarySource(this._db);

  factory SqliteDictionarySource.open(File file) =>
      SqliteDictionarySource(sqlite3.open(file.path, mode: OpenMode.readOnly));

  final Database _db;

  /// The version stamped into the pack at build time, or null for a pack built
  /// before versions were recorded.
  String? get packVersion {
    final rows = _db.select('SELECT version FROM pack_meta LIMIT 1');
    return rows.isEmpty ? null : rows.first['version'] as String;
  }

  /// Whether the pack has the columns the app queries. A matching checksum
  /// proves the bytes arrived intact, not that they are a usable pack.
  bool get isComplete {
    try {
      _db.select(
        'SELECT headword, reading, part_of_speech, jlpt_level, common, '
        'definition, frequency_tags, uk FROM words LIMIT 1',
      );
      _db.select('SELECT headword, reading FROM forms LIMIT 1');
      return true;
    } on SqliteException {
      return false;
    }
  }

  @override
  Future<List<DictionaryWord>> search(String text) async => _query(
    'SELECT headword, reading, part_of_speech, jlpt_level, common, '
    'definition, frequency_tags, uk '
    'FROM words WHERE headword = ? OR reading = ? '
    'ORDER BY CASE WHEN headword = ? THEN 0 ELSE 1 END, '
    'common DESC, jlpt_level DESC, headword '
    'LIMIT 10',
    [text, text, text],
  );

  @override
  Future<List<DictionaryWord>> homophones(String reading) async {
    final query = reading.trim();
    if (query.isEmpty) return const [];
    return [
      for (final row in _db.select(
        'SELECT headword, reading FROM forms WHERE reading = ? '
        'ORDER BY headword',
        [query],
      ))
        DictionaryWord(
          headword: row['headword'] as String,
          reading: row['reading'] as String,
          partOfSpeech: const [],
        ),
    ];
  }

  List<DictionaryWord> _query(String sql, List<Object?> parameters) {
    final query = (parameters.first as String).trim();
    if (query.isEmpty) return const [];

    return [
      for (final row in _db.select(sql, parameters))
        DictionaryWord(
          headword: row['headword'] as String,
          reading: row['reading'] as String,
          partOfSpeech: switch (row['part_of_speech'] as String) {
            '' => const [],
            final tags => tags.split(','),
          },
          jlptLevel: row['jlpt_level'] as int?,
          common: (row['common'] as int) == 1,
          definition: row['definition'] as String? ?? '',
          frequencyTags: switch (row['frequency_tags'] as String? ?? '') {
            '' => const [],
            final tags => tags.split(','),
          },
          uk: (row['uk'] as int? ?? 0) == 1,
        ),
    ];
  }

  void close() => _db.close();
}
