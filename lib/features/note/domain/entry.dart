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
  });

  final int id;
  final String kanji;
  final String reading;
  final String gloss;

  /// Read through from the Entry's Deck; Entries never store a language.
  final GlossLanguage glossLanguage;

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
  );

  String valueFor(Face face) => switch (face) {
    Face.kanji => kanji,
    Face.reading => reading,
    Face.gloss => gloss,
  };
}

/// How a spelling is written, guessed from its script so a hand-typed word
/// still records something sensible before the Dictionary Pack arrives.
enum WritingType { kanji, kana, katakana }

final _kanjiScript = RegExp(r'[\u3400-\u9fff]');
final _katakanaScript = RegExp(r'[\u30a0-\u30ff]');

WritingType writingTypeFor(String spelling) {
  if (_kanjiScript.hasMatch(spelling)) return WritingType.kanji;
  if (_katakanaScript.hasMatch(spelling)) return WritingType.katakana;
  return WritingType.kana;
}
