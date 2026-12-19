/// A word looked up in the downloaded dictionary pack.
class DictionaryWord {
  const DictionaryWord({
    required this.headword,
    required this.reading,
    required this.partOfSpeech,
    this.jlptLevel,
    this.common = false,
    this.definition = '',
    this.frequencyTags = const [],
    this.uk = false,
  });

  /// The Japanese spelling, or the Reading when the word has no kanji form.
  final String headword;

  /// The kana spelling.
  final String reading;

  /// JMdict part-of-speech tags, e.g. `n`, `v1`, `adj-i`.
  final List<String> partOfSpeech;

  /// JLPT level as its number (5 = N5 … 1 = N1), or null when unlisted.
  final int? jlptLevel;

  /// Whether JMdict marks the word as common.
  final bool common;

  /// Short English definitions from JMdict, shown as a hint at insert.
  final String definition;

  /// JMdict priority tags such as `news1` or `nf01`.
  final List<String> frequencyTags;

  /// Whether JMdict prefers the kana spelling, usually written in kana
  /// (`uk`, “usually kana”).
  final bool uk;
}

/// Thrown while a lookup is asked for before the Dictionary Pack is ready.
class DictionaryNotReady implements Exception {
  const DictionaryNotReady();
}

/// The dictionary pack used to suggest a Reading at insert and to find
/// homophones for Decoy generation.
abstract interface class ReadingSource {
  /// Words whose spelling or Reading exactly matches [text].
  Future<List<DictionaryWord>> search(String text);

  /// Every normal spelling read as [reading] in full JMdict, used to reject
  /// kanji Decoys that would also be correct answers.
  Future<List<DictionaryWord>> homophones(String reading);
}
