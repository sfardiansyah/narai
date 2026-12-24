import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/dictionary/data/dictionary_pack.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../../../tool/dictionary_builder.dart';

void main() {
  late Directory directory;
  late File pack;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('seikai_dictionary');
    pack = File('${directory.path}/core.sqlite');
    final count = await const DictionaryBuilder().build(
      jmdictJson: File('test/fixtures/dictionary/jmdict.json'),
      jlptJson: File('test/fixtures/dictionary/jlpt.json'),
      output: pack,
      levels: const {5, 4},
      version: 'test',
    );
    expect(count, 5);
  });

  tearDown(() => directory.delete(recursive: true));

  test('build keeps only the requested JLPT levels', () async {
    final source = SqliteDictionarySource.open(pack);
    addTearDown(source.close);

    expect(await source.search('挨拶'), isEmpty);
  });

  test(
    'search suggests the Reading, part of speech and English hint',
    () async {
      final source = SqliteDictionarySource.open(pack);
      addTearDown(source.close);

      final words = await source.search('猫');

      expect(words, hasLength(1));
      expect(words.single.reading, 'ねこ');
      expect(words.single.partOfSpeech, ['n']);
      expect(words.single.jlptLevel, 5);
      expect(words.single.common, isTrue);
      expect(words.single.definition, 'cat');
      expect(words.single.frequencyTags, containsAll(['news1', 'nf01']));
      expect(words.single.uk, isTrue);
      expect(source.packVersion, 'test');
    },
  );

  test('homophones returns the words sharing a reading', () async {
    final source = SqliteDictionarySource.open(pack);
    addTearDown(source.close);

    final words = await source.homophones('こうこう');

    expect(words.map((word) => word.headword), containsAll(['高校', '孝行']));
    expect(words.every((word) => word.reading == 'こうこう'), isTrue);
  });

  test(
    'homophones includes full JMdict forms outside the trimmed pack',
    () async {
      final source = SqliteDictionarySource.open(pack);
      addTearDown(source.close);

      expect(await source.search('至る'), isEmpty);
      expect(
        (await source.homophones('いたる')).map((word) => word.headword),
        containsAll(['至る', '到る']),
      );
      expect(
        (await source.homophones('はんえい')).map((word) => word.headword),
        containsAll(['反映', '反英']),
      );
    },
  );

  test('homophones excludes search-only forms', () async {
    final source = SqliteDictionarySource.open(pack);
    addTearDown(source.close);

    final headwords = (await source.homophones('しゅくしょう'))
        .map((word) => word.headword);

    expect(headwords, contains('縮小'));
    expect(headwords, isNot(contains('縮少')));
  });

  test('homophones respects appliesToKanji', () async {
    final source = SqliteDictionarySource.open(pack);
    addTearDown(source.close);

    expect((await source.homophones('おとな')).map((word) => word.headword), [
      '大人',
    ]);
    expect((await source.homophones('だいにん')).map((word) => word.headword), [
      '大入',
    ]);
  });

  test('a pack without the forms table is incomplete', () {
    final db = sqlite3.open(pack.path);
    db.execute('DROP TABLE forms');
    db.close();

    final source = SqliteDictionarySource.open(pack);
    addTearDown(source.close);

    expect(source.isComplete, isFalse);
  });

  test('a full build adds unlisted words in their valid forms', () async {
    final full = File('${directory.path}/full.sqlite');
    await const DictionaryBuilder().build(
      jmdictJson: File('test/fixtures/dictionary/jmdict.json'),
      jlptJson: File('test/fixtures/dictionary/jlpt.json'),
      output: full,
      full: true,
    );
    final source = SqliteDictionarySource.open(full);
    addTearDown(source.close);

    final unlisted = (await source.search('反英')).single;
    expect(unlisted.reading, 'はんえい');
    expect(unlisted.jlptLevel, isNull);
    expect((await source.search('猫')).single.jlptLevel, 5);
    expect(await source.search('縮少'), isEmpty);
    expect((await source.search('大人')).map((word) => word.reading), ['おとな']);
  });

  test('kana-keyed JLPT words are searchable as typed', () async {
    final source = SqliteDictionarySource.open(pack);
    addTearDown(source.close);

    final words = await source.search('ねこ');

    expect(words.map((word) => word.headword), containsAll(['猫', 'ねこ']));
  });

  test('a word outside the pack returns an empty result', () async {
    final source = SqliteDictionarySource.open(pack);
    addTearDown(source.close);

    expect(await source.search('犬'), isEmpty);
    expect(await source.search('  '), isEmpty);
    expect(await source.homophones('いぬ'), isEmpty);
  });
}
