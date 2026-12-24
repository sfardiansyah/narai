/// Deterministic Reading Decoys from one correct Reading. Each mutation is a
/// small, plausible misspelling; [DecoyValidator] keeps only the usable ones.
class ReadingMutator {
  const ReadingMutator();

  List<String> mutate(String reading) {
    final correct = reading.trim();
    if (correct.isEmpty) return const [];

    final out = <String>{};
    void add(String value) {
      if (value.isNotEmpty && value != correct) out.add(value);
    }

    _voiced(correct).forEach(add);
    _longAndShortVowels(correct).forEach(add);
    _smallKana(correct).forEach(add);
    _lookAlikes(correct).forEach(add);
    _wrongOnYomi(correct).forEach(add);
    return out.toList(growable: false);
  }

  static Iterable<String> _voiced(String reading) sync* {
    for (var index = 0; index < reading.length; index++) {
      for (final variant
          in _voiceVariants[reading[index]] ?? const <String>[]) {
        yield reading.replaceRange(index, index + 1, variant);
      }
    }
  }

  static Iterable<String> _longAndShortVowels(String reading) sync* {
    for (var index = 0; index < reading.length; index++) {
      final char = reading[index];
      final long = _longVowels[char];
      if (long != null) {
        yield reading.substring(0, index + 1) +
            long +
            reading.substring(index + 1);
      }
      final pair = index + 1 < reading.length
          ? reading.substring(index, index + 2)
          : '';
      if (char == 'ー') {
        yield reading.substring(0, index) + reading.substring(index + 1);
      } else if (_shortened.contains(pair)) {
        yield reading.substring(0, index) +
            reading[index] +
            reading.substring(index + 2);
      }
    }
  }

  static Iterable<String> _smallKana(String reading) sync* {
    final smallTsu = _isKatakana(reading) ? 'ッ' : 'っ';
    for (var index = 0; index < reading.length; index++) {
      final char = reading[index];
      if (char == 'っ' || char == 'ッ') {
        yield reading.substring(0, index) + reading.substring(index + 1);
        continue;
      }
      if (_smallToLarge.containsKey(char)) {
        yield reading.replaceRange(index, index + 1, _smallToLarge[char]!);
      }
      if (_largeToSmall.containsKey(char)) {
        yield reading.replaceRange(index, index + 1, _largeToSmall[char]!);
      }
      if (_canTakeSmallTsu(char) &&
          (index == 0 ||
              (reading[index - 1] != 'っ' && reading[index - 1] != 'ッ'))) {
        yield '${reading.substring(0, index)}$smallTsu'
            '${reading.substring(index)}';
      }
    }
  }

  static bool _isKatakana(String reading) =>
      RegExp(r'[\u30a1-\u30f6\u30fd-\u30fe\u31f0-\u31ff]').hasMatch(reading);

  static Iterable<String> _lookAlikes(String reading) sync* {
    for (var index = 0; index < reading.length; index++) {
      for (final variant
          in _lookAlikesTable[reading[index]] ?? const <String>[]) {
        yield reading.replaceRange(index, index + 1, variant);
      }
    }
  }

  static Iterable<String> _wrongOnYomi(String reading) sync* {
    for (var index = 0; index < reading.length; index++) {
      final family = _vowelFamily[reading[index]];
      if (family == null) continue;
      for (final char in family) {
        if (char == reading[index]) continue;
        yield reading.replaceRange(index, index + 1, char);
      }
    }
  }
}

const _voiceVariants = <String, List<String>>{
  'か': ['が'],
  'が': ['か'],
  'き': ['ぎ'],
  'ぎ': ['き'],
  'く': ['ぐ'],
  'ぐ': ['く'],
  'け': ['げ'],
  'げ': ['け'],
  'こ': ['ご'],
  'ご': ['こ'],
  'さ': ['ざ'],
  'ざ': ['さ'],
  'し': ['じ'],
  'じ': ['し'],
  'す': ['ず'],
  'ず': ['す'],
  'せ': ['ぜ'],
  'ぜ': ['せ'],
  'そ': ['ぞ'],
  'ぞ': ['そ'],
  'た': ['だ'],
  'だ': ['た'],
  'ち': ['ぢ'],
  'ぢ': ['ち'],
  'つ': ['づ'],
  'づ': ['つ'],
  'て': ['で'],
  'で': ['て'],
  'と': ['ど'],
  'ど': ['と'],
  'は': ['ば', 'ぱ'],
  'ば': ['は', 'ぱ'],
  'ぱ': ['は', 'ば'],
  'ひ': ['び', 'ぴ'],
  'び': ['ひ', 'ぴ'],
  'ぴ': ['ひ', 'び'],
  'ふ': ['ぶ', 'ぷ'],
  'ぶ': ['ふ', 'ぷ'],
  'ぷ': ['ふ', 'ぶ'],
  'へ': ['べ', 'ぺ'],
  'べ': ['へ', 'ぺ'],
  'ぺ': ['へ', 'べ'],
  'ほ': ['ぼ', 'ぽ'],
  'ぼ': ['ほ', 'ぽ'],
  'ぽ': ['ほ', 'ぼ'],
  'カ': ['ガ'],
  'ガ': ['カ'],
  'キ': ['ギ'],
  'ギ': ['キ'],
  'ク': ['グ'],
  'グ': ['ク'],
  'ケ': ['ゲ'],
  'ゲ': ['ケ'],
  'コ': ['ゴ'],
  'ゴ': ['コ'],
  'サ': ['ザ'],
  'ザ': ['サ'],
  'シ': ['ジ'],
  'ジ': ['シ'],
  'ス': ['ズ'],
  'ズ': ['ス'],
  'セ': ['ゼ'],
  'ゼ': ['セ'],
  'ソ': ['ゾ'],
  'ゾ': ['ソ'],
  'タ': ['ダ'],
  'ダ': ['タ'],
  'チ': ['ヂ'],
  'ヂ': ['チ'],
  'ツ': ['ヅ'],
  'ヅ': ['ツ'],
  'テ': ['デ'],
  'デ': ['テ'],
  'ト': ['ド'],
  'ド': ['ト'],
  'ハ': ['バ', 'パ'],
  'バ': ['ハ', 'パ'],
  'パ': ['ハ', 'バ'],
  'ヒ': ['ビ', 'ピ'],
  'ビ': ['ヒ', 'ピ'],
  'ピ': ['ヒ', 'ビ'],
  'フ': ['ブ', 'プ'],
  'ブ': ['フ', 'プ'],
  'プ': ['フ', 'ブ'],
  'ヘ': ['ベ', 'ペ'],
  'ベ': ['ヘ', 'ペ'],
  'ペ': ['ヘ', 'ベ'],
  'ホ': ['ボ', 'ポ'],
  'ボ': ['ホ', 'ポ'],
  'ポ': ['ホ', 'ボ'],
};

const _longVowels = <String, String>{
  'あ': 'あ',
  'い': 'い',
  'う': 'う',
  'え': 'い',
  'お': 'う',
  'ア': 'ー',
  'イ': 'ー',
  'ウ': 'ー',
  'エ': 'ー',
  'オ': 'ー',
};

const _shortened = {
  'ああ',
  'いい',
  'うう',
  'ええ',
  'えい',
  'おお',
  'おう',
  'アー',
  'イー',
  'ウー',
  'エー',
  'オー',
};

const _smallToLarge = <String, String>{
  'ゃ': 'や',
  'ゅ': 'ゆ',
  'ょ': 'よ',
  'ャ': 'ヤ',
  'ュ': 'ユ',
  'ョ': 'ヨ',
};

const _largeToSmall = <String, String>{
  'や': 'ゃ',
  'ゆ': 'ゅ',
  'よ': 'ょ',
  'ヤ': 'ャ',
  'ユ': 'ュ',
  'ヨ': 'ョ',
};

const _lookAlikesTable = <String, List<String>>{
  'シ': ['ツ'],
  'ツ': ['シ'],
  'ソ': ['ン'],
  'ン': ['ソ'],
  'わ': ['れ', 'ね'],
  'ワ': ['ウ', 'ク'],
};

const _vowels = 'あいうえおアイウエオ';
const _smallTsuExclusions = 'んっッゃゅょャュョー';

bool _canTakeSmallTsu(String char) =>
    !_vowels.contains(char) &&
    !_smallTsuExclusions.contains(char) &&
    _vowelFamily.containsKey(char);

final _vowelFamily = <String, List<String>>{
  for (final row in _rows)
    for (var index = 0; index < row.length; index++) row[index]: row.split(''),
};

const _rows = [
  'あいうえお',
  'かきくけこ',
  'がぎぐげご',
  'さしすせそ',
  'ざじずぜぞ',
  'たちつてと',
  'だぢづでど',
  'なにぬねの',
  'はひふへほ',
  'ばびぶべぼ',
  'ぱぴぷぺぽ',
  'まみむめも',
  'やゆよ',
  'ゃゅょ',
  'らりるれろ',
  // No を: it is only a particle, so it gives the Decoy away.
  'わん',
  'アイウエオ',
  'カキクケコ',
  'ガギグゲゴ',
  'サシスセソ',
  'ザジズゼゾ',
  'タチツテト',
  'ダヂヅデド',
  'ナニヌネノ',
  'ハヒフヘホ',
  'バビブベボ',
  'パピプペポ',
  'マミムメモ',
  'ヤユヨ',
  'ャュョ',
  'ラリルレロ',
  'ワン',
];
