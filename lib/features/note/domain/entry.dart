import '../../deck/domain/gloss_language.dart';
import 'face.dart';

/// A vocabulary item the user inserts: one Japanese word with its reading and
/// a gloss written in its Deck's Gloss Language.
class Entry {
  const Entry({
    required this.id,
    required this.kanji,
    required this.reading,
    required this.gloss,
    required this.glossLanguage,
    this.writingType = WritingType.kanji,
    this.kanjiEnabled = false,
    this.partOfSpeech = const [],
    this.exampleJa = '',
    this.exampleTr = '',
  });

  final int id;
  final String kanji;
  final String reading;
  final String gloss;

  /// Read through from the Entry's Deck; Entries never store a language.
  final GlossLanguage glossLanguage;

  final WritingType writingType;

  /// Whether a usually-kana Entry also studies its kanji spelling.
  final bool kanjiEnabled;

  /// JMdict part-of-speech tags when the word came from the dictionary.
  final List<String> partOfSpeech;

  final String exampleJa;
  final String exampleTr;

  /// A word the dictionary or the user left without kana, or a kana-only word
  /// whose spelling is already its Reading, has no separate Reading Face.
  bool get hasReading => reading.isNotEmpty && reading != kanji;

  /// A stored Entry's copy of [entry] with its new [id].
  Entry withId(int id) => Entry(
    id: id,
    kanji: kanji,
    reading: reading,
    gloss: gloss,
    glossLanguage: glossLanguage,
    writingType: writingType,
    kanjiEnabled: kanjiEnabled,
    partOfSpeech: partOfSpeech,
    exampleJa: exampleJa,
    exampleTr: exampleTr,
  );

  /// Rebuilds an Entry from its persisted columns. The Gloss Language is read
  /// through from the Entry's Deck; data layers map Drift rows onto this.
  factory Entry.fromStored({
    required int id,
    required String kanji,
    required String reading,
    required String gloss,
    required GlossLanguage glossLanguage,
    required String writing,
    bool kanjiEnabled = false,
    String? pos,
    String? exampleJa,
    String? exampleTr,
  }) => Entry(
    id: id,
    kanji: kanji,
    reading: reading,
    gloss: gloss,
    glossLanguage: glossLanguage,
    writingType: WritingType.values.asNameMap()[writing] ?? WritingType.kanji,
    kanjiEnabled: kanjiEnabled,
    partOfSpeech: switch (pos) {
      null || '' => const [],
      final tags => tags.split(','),
    },
    exampleJa: exampleJa ?? '',
    exampleTr: exampleTr ?? '',
  );

  String valueFor(Face face) => switch (face) {
    Face.kanji => kanji,
    Face.reading => reading,
    Face.gloss => gloss,
  };

  /// Whether any Face contains [query], ignoring case and kana script.
  bool matches(String query) {
    final needle = _searchable(query.trim());
    return Face.values.any(
      (face) => _searchable(valueFor(face)).contains(needle),
    );
  }
}

/// How a spelling is written, guessed from its script so a hand-typed word
/// still records something sensible before the Dictionary Pack arrives.
/// [kana] is also the type the dictionary marks as usually kana.
enum WritingType { kanji, kana, katakana }

final _kanjiScript = RegExp(r'[\u3400-\u9fff]');
final _katakanaScript = RegExp(r'[\u30a0-\u30ff]');

WritingType writingTypeFor(String spelling) {
  if (containsKanji(spelling)) return WritingType.kanji;
  if (_katakanaScript.hasMatch(spelling)) return WritingType.katakana;
  return WritingType.kana;
}

bool containsKanji(String spelling) => _kanjiScript.hasMatch(spelling);

/// Lowercased, with katakana folded to the hiragana 0x60 code points below.
String _searchable(String text) => text.toLowerCase().replaceAllMapped(
  RegExp(r'[\u30a1-\u30f6]'),
  (match) => String.fromCharCode(match[0]!.codeUnitAt(0) - 0x60),
);
