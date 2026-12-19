import 'dart:io';

import 'package:narai/features/dictionary/data/dictionary_pack.dart';

import '../../tool/dictionary_builder.dart';

/// Opens a small Dictionary Pack built from the test fixtures, with only N5
/// and N4 words in the searchable table but all fixture forms in the guard.
Future<SqliteDictionarySource> openFixtureDictionary(
  Directory directory,
) async {
  final pack = File('${directory.path}/fixture.sqlite');
  await const DictionaryBuilder().build(
    jmdictJson: File('test/fixtures/dictionary/jmdict.json'),
    jlptJson: File('test/fixtures/dictionary/jlpt.json'),
    output: pack,
    levels: const {5, 4},
    version: 'test',
  );
  return SqliteDictionarySource.open(pack);
}
