import 'dart:math';

import '../../note/domain/face.dart';
import '../../note/domain/gloss.dart';

/// Why a Decoy candidate was not stored.
enum DecoyRejection {
  duplicate('repeats the answer, another option or a reported decoy'),
  script('uses the wrong script'),
  length('is too long or too short'),
  tooManyMeanings('has more meanings than the gloss'),
  overlap('is too close to the gloss'),
  alsoCorrect('could also be a correct answer');

  const DecoyRejection(this.hint);

  /// Tells the LLM what to avoid when it is asked again.
  final String hint;
}

typedef RejectedDecoy = ({String item, DecoyRejection reason});

/// The local hard guard: a Decoy is stored only when it normalizes to a new
/// value, uses the Answer Face's script, sits in the face's length band, and is
/// not a valid alternative answer.
class DecoyValidator {
  const DecoyValidator();

  /// Returns at most [limit] valid, de-duplicated candidates in [candidates]'
  /// order. [forbidden] holds values that would also be valid answers, such as
  /// a homophone or another Reading of the same spelling. When
  /// [requireKanjiShape] is false, existing manual choices keep the older
  /// script and length checks. [onRejected] receives every dropped candidate.
  List<String> valid({
    required Face face,
    required String answer,
    required Iterable<String> candidates,
    Iterable<String> forbidden = const [],
    int limit = 3,
    bool requireKanjiShape = true,
    void Function(RejectedDecoy)? onRejected,
  }) {
    final correct = _normalize(answer);
    final seen = <String>{
      correct,
      for (final value in forbidden)
        if (_normalize(value).isNotEmpty) _normalize(value),
    };
    final result = <String>[];
    for (final raw in candidates) {
      final candidate = _clean(raw);
      if (candidate.isEmpty) continue;
      final reason = !seen.add(_normalize(candidate))
          ? DecoyRejection.duplicate
          : !_scriptOk(face, answer, candidate, requireKanjiShape)
          ? DecoyRejection.script
          : !_lengthOk(face, answer, candidate)
          ? DecoyRejection.length
          : face == Face.gloss
          ? _glossRejection(answer, candidate)
          : null;
      if (reason != null) {
        onRejected?.call((item: candidate, reason: reason));
        continue;
      }
      result.add(candidate);
      if (result.length >= limit) break;
    }
    return result;
  }

  /// The typed [candidates] missing from [accepted], the result of [valid].
  static List<String> rejected(
    Iterable<String> candidates,
    List<String> accepted,
  ) {
    final left = [...accepted];
    return [
      for (final candidate in candidates)
        if (!left.remove(_clean(candidate))) candidate,
    ];
  }

  static String _clean(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String _normalize(String value) =>
      _clean(value).toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static final _kana = RegExp(r'^[\u3040-\u30ff\u31f0-\u31ffー]+$');
  static final _hiraganaChar = RegExp(r'[\u3041-\u3096\u309d-\u309f]');
  static final _katakanaChar = RegExp(
    r'[\u30a1-\u30f6\u30fd-\u30fe\u31f0-\u31ff]',
  );

  /// Kana sequences no ordinary Japanese word has.
  static final _impossibleKana = RegExp(
    [
      // Small kana, ん or ー at the front.
      r'^[ぁぃぅぇぉっゃゅょゎゕゖァィゥェォッャュョヮヵヶ\u31f0-\u31ffんンー]',
      // っ before anything but k, s, t or p; loanwords also double g, z, d, b, h.
      'っ[^かきくけこさしすせそたちつてとぱぴぷぺぽ]',
      'ッ[ァ-オナ-ノマ-ンー]',
      // っ after ん or ー, and doubled ん or ー.
      '[んンー][っッ]|んん|ンン|ーー',
      // Small ゃゅょ and vowels after a kana they cannot join.
      '[^きぎしじちぢにひびぴみり][ゃゅょ]',
      '[^キギシジチヂニヒビピミリテデフヴ][ャュョ]',
      '[^イウクグシジスズチツテデトドフブプヴ][ァィゥェォ]',
    ].join('|'),
  );
  static final _kanjiChar = RegExp(r'[\u3400-\u9fff]');
  static final _japanese = RegExp(r'[\u3040-\u30ff\u3400-\u9fff]');
  static final _latin = RegExp(r'[A-Za-z]');

  static bool _scriptOk(
    Face face,
    String answer,
    String value,
    bool requireKanjiShape,
  ) => switch (face) {
    Face.reading => _readingScriptOk(answer, value),
    Face.kanji =>
      requireKanjiShape
          ? _kanjiSpellingOk(answer, value)
          : _kanjiChar.hasMatch(value) && !_latin.hasMatch(value),
    Face.gloss => !_japanese.hasMatch(value),
  };

  static bool _readingScriptOk(String answer, String value) {
    if (!_kana.hasMatch(value)) return false;
    // Answers that break the rules, such as the particle って, may keep doing so.
    if (_impossibleKana.hasMatch(value) && !_impossibleKana.hasMatch(answer)) {
      return false;
    }
    final valueHiragana = _hiraganaChar.hasMatch(value);
    final valueKatakana = _katakanaChar.hasMatch(value);
    if (valueHiragana && valueKatakana) return false;
    final answerHiragana = _hiraganaChar.hasMatch(answer);
    final answerKatakana = _katakanaChar.hasMatch(answer);
    if (answerHiragana && !answerKatakana && valueKatakana) return false;
    if (answerKatakana && !answerHiragana && valueHiragana) return false;
    return true;
  }

  static bool _kanjiSpellingOk(String answer, String value) {
    if (value.length != answer.length || !_kanjiChar.hasMatch(value)) {
      return false;
    }
    for (var index = 0; index < answer.length; index++) {
      final expected = answer[index];
      final actual = value[index];
      if (_kanjiChar.hasMatch(expected)) {
        if (!_kanjiChar.hasMatch(actual)) return false;
      } else if (actual != expected) {
        return false;
      }
    }
    return true;
  }

  static bool _lengthOk(Face face, String answer, String value) =>
      switch (face) {
        Face.reading =>
          value.length >= max(1, answer.length - 1) &&
              value.length <= answer.length + 1,
        Face.kanji => value.length == answer.length,
        Face.gloss =>
          value.length <= min(maxGlossLength, max(12, answer.length * 3)),
      };

  static DecoyRejection? _glossRejection(String answer, String candidate) {
    final answers = glossSenses(answer);
    final candidates = glossSenses(candidate);
    if (candidates.isEmpty) return DecoyRejection.length;
    if (candidates.length > answers.length) {
      return DecoyRejection.tooManyMeanings;
    }
    for (final option in candidates) {
      for (final correct in answers) {
        if (_meaningOverlaps(correct, option)) return DecoyRejection.overlap;
      }
    }
    return null;
  }

  static bool _meaningOverlaps(String answer, String candidate) {
    final left = _splitContext(answer);
    final right = _splitContext(candidate);
    if (left.context.isNotEmpty &&
        right.context.isNotEmpty &&
        _normalize(left.context) != _normalize(right.context)) {
      // A different context makes a shared base a wrong meaning.
      return false;
    }
    return _overlaps(
      left.base.isEmpty ? answer : left.base,
      right.base.isEmpty ? candidate : right.base,
    );
  }

  static ({String base, String context}) _splitContext(String value) {
    final match = _trailingContext.firstMatch(value);
    if (match == null) return (base: value, context: '');
    return (
      base: value.substring(0, match.start).trim(),
      context: match.group(1)!.trim(),
    );
  }

  static final _trailingContext = RegExp(r'\(([^()]*)\)\s*$');

  /// Whether one meaning says no more than the other: every word of the shorter
  /// one is in the longer one. Sharing only some words is fine, so
  /// `adik perempuan` stays a Decoy for `kakak perempuan`.
  static bool _overlaps(String answer, String candidate) {
    if (_core(answer) == _core(candidate)) return true;
    final left = _words(answer);
    final right = _words(candidate);
    if (left.isEmpty || right.isEmpty) return false;
    bool within(Set<String> some, Set<String> all) =>
        some.every((word) => all.any((other) => _sameWord(word, other)));
    return within(left, right) || within(right, left);
  }

  static const _fillers = {'to', 'a', 'an', 'the', 'yang', 'dan', 'atau'};

  static Set<String> _words(String value) {
    final words = _normalize(value)
        .split(RegExp(r'[^a-z0-9]+'))
        .where((word) => word.isNotEmpty)
        .toSet();
    final content = words.difference(_fillers);
    return content.isEmpty ? words : content;
  }

  /// Matches inflected forms: `kucing` and `kucingan`, `makan` and `memakan`.
  static bool _sameWord(String a, String b) {
    if (_extends(a, b, 3)) return true;
    final others = _stems(b);
    return _stems(a)
        .any((stem) => others.any((other) => _extends(stem, other, 4)));
  }

  static bool _extends(String a, String b, int minLength) =>
      a == b ||
      min(a.length, b.length) >= minLength &&
          (a.startsWith(b) || b.startsWith(a));

  /// Indonesian prefixes with the consonant each one may have replaced, as in
  /// `tulis` and `menulis`.
  static const _prefixes = {
    'meng': 'k', 'meny': 's', 'mem': 'p', 'men': 't', 'me': '', //
    'peng': 'k', 'peny': 's', 'pem': 'p', 'pen': 't', 'per': '', 'pe': '',
    'ber': '', 'ter': '', 'di': '', 'ke': '', 'se': '',
  };

  static final _suffix = RegExp(r'(?<=.{4})(?:kan|an|nya|i)$');

  /// [word] and what is left without up to two prefixes and a suffix, as in
  /// `keberhasilan`.
  static Set<String> _stems(String word) {
    final stems = {word};
    for (var round = 0; round < 2; round++) {
      for (final stem in stems.toList()) {
        for (final MapEntry(key: prefix, value: lost) in _prefixes.entries) {
          if (stem.length < prefix.length + 3 || !stem.startsWith(prefix)) {
            continue;
          }
          final rest = stem.substring(prefix.length);
          stems.add(rest);
          if (lost.isNotEmpty) stems.add('$lost$rest');
        }
      }
    }
    return {...stems, for (final stem in stems) stem.replaceFirst(_suffix, '')};
  }

  static String _core(String value) =>
      _normalize(value).replaceAll(RegExp(r'[^a-z0-9]+'), '');
}
