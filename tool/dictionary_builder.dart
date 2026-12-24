import 'dart:convert';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// Reduces jmdict-simplified JSON and a JLPT vocabulary list to the read-only
/// SQLite pack the app queries at insert.
///
/// The JLPT file is the tanos-derived `JLPT_vocab_ALL.json` map:
/// `{"猫": [{"reading": "ねこ", "level": 5}]}`.
class DictionaryBuilder {
  const DictionaryBuilder();

  /// Builds [output] from [jmdictJson] and [jlptJson], keeping only the given
  /// [levels] (5 = N5 … 1 = N1, defaulting to the full N5–N1 pack). The
  /// [version] is stamped into the pack so the app can reject a manifest that
  /// names a different one. With [full], words outside the JLPT lists are kept
  /// too, without a level. Returns the number of words written. Definitions
  /// are short English hints, not the user's Gloss.
  Future<int> build({
    required File jmdictJson,
    required File jlptJson,
    required File output,
    Set<int>? levels,
    String version = 'dev',
    bool full = false,
  }) async {
    final keepLevels = levels ?? const {5, 4, 3, 2, 1};
    final jmdict = jsonDecode(await jmdictJson.readAsString()) as Map;
    final jlpt = _readJlpt(jsonDecode(await jlptJson.readAsString()) as Map);
    final words = (jmdict['words'] as List).cast<Map>();
    final rows = <String, _WordRow>{};
    final guardForms = _guardForms(words);

    // Some JLPT entries are keyed by kana (e.g. ここ) while JMdict keeps the
    // kanji forms. Resolve a kana key to a kanji row only when it names one
    // unambiguous common word; every kana key also becomes its own searchable
    // row below, so readings shared by many words (e.g. こう) stay accurate.
    final kanaWordIds = <String, Set<String>>{};
    final kanaLevels = <String, int>{};
    final kanaBestId = <String, int>{};
    final kanaPartOfSpeech = <String, Set<String>>{};
    for (final word in words) {
      final kanji = _forms(word, 'kanji');
      if (kanji.isEmpty || !_isCommon(word)) continue;
      final wordId = word['id'] as String;
      final numericId = int.parse(wordId);
      for (final kana in _forms(word, 'kana')) {
        final level = _levelFor(jlpt, kana, kana);
        if (level == null || !keepLevels.contains(level)) continue;
        kanaWordIds.putIfAbsent(kana, () => {}).add(wordId);
        kanaLevels[kana] = level;
        final bestId = kanaBestId[kana];
        if (bestId == null || numericId < bestId) {
          kanaBestId[kana] = numericId;
          kanaPartOfSpeech[kana] = _partOfSpeech(word);
        }
      }
    }

    for (final word in words) {
      final kanji = _forms(word, 'kanji');
      final kana = _forms(word, 'kana');
      final partOfSpeech = _partOfSpeech(word);
      final common = _isCommon(word);
      final definition = _definitions(word);
      final frequencyTags = _frequencyTags(word);
      final uk = _isUk(word);
      final wordId = word['id'] as String;
      final numericId = int.parse(wordId);

      // A word with no kanji form is looked up by its kana spelling.
      final headwords = kanji.isEmpty ? kana : kanji;
      final unlisted = full ? _validPairs(word) : const <(String, String)>{};
      for (final headword in headwords) {
        for (final reading in kana) {
          var level = _levelFor(jlpt, headword, reading);
          final ids = kanaWordIds[reading];
          if (ids != null && ids.length == 1 && ids.single == wordId) {
            final kanaLevel = kanaLevels[reading];
            if (kanaLevel != null && (level == null || kanaLevel > level)) {
              level = kanaLevel;
            }
          }
          if (level == null
              ? !unlisted.contains((headword, reading))
              : !keepLevels.contains(level)) {
            continue;
          }

          final key = '$headword\u0000$reading';
          final row = rows.putIfAbsent(key, () => _WordRow(headword, reading));
          row.partOfSpeech.addAll(partOfSpeech);
          row.common = row.common || common;
          row.frequencyTags.addAll(frequencyTags);
          row.uk = row.uk || uk;
          if (row.definition.isEmpty) row.definition = definition;
          if (level != null && (row.level == null || level > row.level!)) {
            row.level = level;
          }
          row.jmdictId = row.jmdictId == null || numericId < row.jmdictId!
              ? numericId
              : row.jmdictId;
        }
      }
    }

    // Every kana-keyed JLPT word is searchable as typed, even when JMdict
    // keeps it under a rare kanji form.
    for (final entry in jlpt.entries) {
      final kana = entry.key;
      if (_containsKanji(kana)) continue;
      int? level;
      for (final word in entry.value) {
        if (word.reading != kana) continue;
        level = level == null || word.level > level ? word.level : level;
      }
      if (level == null || !keepLevels.contains(level)) continue;

      final row = rows.putIfAbsent(
        '$kana\u0000$kana',
        () => _WordRow(kana, kana),
      );
      row.partOfSpeech.addAll(kanaPartOfSpeech[kana] ?? const {});
      row.level = row.level == null
          ? level
          : (level > row.level! ? level : row.level);
      row.common = true;
      final ids = kanaWordIds[kana] ?? const <String>{};
      if (ids.isNotEmpty) {
        final id = ids.map(int.parse).reduce((a, b) => a < b ? a : b);
        row.jmdictId = row.jmdictId == null || id < row.jmdictId!
            ? id
            : row.jmdictId;
      }
    }

    await output.parent.create(recursive: true);
    if (await output.exists()) await output.delete();
    final db = sqlite3.open(output.path);
    try {
      db.execute('''
        CREATE TABLE pack_meta (
          version TEXT NOT NULL
        )
      ''');
      db.execute('''
        CREATE TABLE words (
          id INTEGER PRIMARY KEY,
          headword TEXT NOT NULL,
          reading TEXT NOT NULL,
          part_of_speech TEXT NOT NULL,
          jlpt_level INTEGER,
          common INTEGER NOT NULL,
          jmdict_id INTEGER,
          definition TEXT NOT NULL DEFAULT '',
          frequency_tags TEXT NOT NULL DEFAULT '',
          uk INTEGER NOT NULL DEFAULT 0
        )
      ''');
      db.execute('CREATE INDEX words_headword ON words (headword)');
      db.execute('CREATE INDEX words_reading ON words (reading)');
      db.execute('''
        CREATE TABLE forms (
          headword TEXT NOT NULL,
          reading TEXT NOT NULL,
          PRIMARY KEY (headword, reading)
        )
      ''');
      db.execute('CREATE INDEX forms_reading ON forms (reading)');

      final insert = db.prepare(
        'INSERT INTO words '
        '(headword, reading, part_of_speech, jlpt_level, common, jmdict_id, '
        'definition, frequency_tags, uk) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      );
      final insertForm = db.prepare(
        'INSERT INTO forms (headword, reading) VALUES (?, ?)',
      );
      db.execute('BEGIN');
      db.execute('INSERT INTO pack_meta (version) VALUES (?)', [version]);
      for (final row in rows.values) {
        insert.execute([
          row.headword,
          row.reading,
          // Sorted so the pack is reproducible run to run.
          ([...row.partOfSpeech]..sort()).join(','),
          row.level,
          row.common ? 1 : 0,
          row.jmdictId,
          row.definition,
          ([...row.frequencyTags]..sort()).join(','),
          row.uk ? 1 : 0,
        ]);
      }
      insert.close();
      for (final (headword, reading) in guardForms) {
        insertForm.execute([headword, reading]);
      }
      insertForm.close();

      db.execute('COMMIT');
      db.execute('VACUUM');
    } finally {
      db.close();
    }

    return rows.length;
  }

  /// Every normal kanji spelling and reading in full JMdict, for Decoy
  /// validation. Search-only `sK` forms are excluded rather than treated as
  /// valid answers.
  Set<(String, String)> _guardForms(List<Map> words) => {
    for (final word in words)
      if (_forms(word, 'kanji').isNotEmpty) ..._validPairs(word),
  };

  /// The spelling and reading pairs JMdict allows for [word]; a word without
  /// kanji pairs each kana spelling with itself.
  Set<(String, String)> _validPairs(Map word) {
    final pairs = <(String, String)>{};
    final kanaOnly = _forms(word, 'kanji').isEmpty;
    final kanji = [
      for (final form in (word['kanji'] as List? ?? const []).cast<Map>())
        if (!((form['tags'] as List? ?? const []).contains('sK')))
          form['text'] as String,
    ];
    for (final kana in (word['kana'] as List? ?? const []).cast<Map>()) {
      if ((kana['tags'] as List? ?? const []).contains('sk')) continue;
      final reading = kana['text'] as String;
      if (kanaOnly) {
        pairs.add((reading, reading));
        continue;
      }
      final applies =
          (kana['appliesToKanji'] as List?)?.cast<String>() ?? const ['*'];
      for (final headword in kanji) {
        if (applies.contains('*') || applies.contains(headword)) {
          pairs.add((headword, reading));
        }
      }
    }
    return pairs;
  }

  String _definitions(Map word) {
    final definitions = <String>[];
    for (final sense in (word['sense'] as List? ?? const [])) {
      for (final gloss in (sense as Map)['gloss'] as List? ?? const []) {
        if ((gloss as Map)['lang'] != 'eng') continue;
        final text = (gloss['text'] as String).trim();
        if (text.isNotEmpty && !definitions.contains(text)) {
          definitions.add(text);
        }
        if (definitions.length == 3) return definitions.join('; ');
      }
    }
    return definitions.join('; ');
  }

  Set<String> _frequencyTags(Map word) => {
    for (final form in [
      ...(word['kanji'] as List? ?? const []),
      ...(word['kana'] as List? ?? const []),
    ])
      ...((form as Map)['tags'] as List? ?? const []).cast<String>(),
  };

  bool _isUk(Map word) => [
    for (final sense in (word['sense'] as List? ?? const []))
      ...((sense as Map)['misc'] as List? ?? const []),
  ].contains('uk');

  bool _isCommon(Map word) => [
    ...(word['kanji'] as List? ?? const []),
    ...(word['kana'] as List? ?? const []),
  ].any((form) => (form as Map)['common'] == true);

  Set<String> _partOfSpeech(Map word) => {
    for (final sense in (word['sense'] as List? ?? const []))
      ...((sense as Map)['partOfSpeech'] as List? ?? const []).cast<String>(),
  };

  bool _containsKanji(String text) => RegExp(r'[\u3400-\u9fff]').hasMatch(text);

  List<String> _forms(Map word, String key) => [
    for (final form in (word[key] as List? ?? const []))
      (form as Map)['text'] as String,
  ];

  Map<String, List<_JlptWord>> _readJlpt(Map json) => {
    for (final entry in json.entries)
      entry.key as String: [
        for (final word in (entry.value as List).cast<Map>())
          _JlptWord(
            reading: word['reading'] as String,
            level: word['level'] as int,
          ),
      ],
  };

  int? _levelFor(
    Map<String, List<_JlptWord>> jlpt,
    String headword,
    String reading,
  ) {
    final words = jlpt[headword];
    if (words == null) return null;
    int? level;
    for (final word in words) {
      if (word.reading == reading) {
        // The source lists some words under several levels; the easiest one
        // decides the core subset.
        level = level == null || word.level > level ? word.level : level;
      }
    }
    // Only the readings the JLPT list names belong to the core pack; rare
    // variants of the same kanji are not part of the exam vocabulary.
    return level;
  }
}

class _JlptWord {
  const _JlptWord({required this.reading, required this.level});

  final String reading;
  final int level;
}

class _WordRow {
  _WordRow(this.headword, this.reading);

  final String headword;
  final String reading;
  final Set<String> partOfSpeech = {};
  final Set<String> frequencyTags = {};
  String definition = '';
  bool uk = false;
  int? level;
  bool common = false;
  int? jmdictId;
}
