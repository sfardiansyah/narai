final _kanji = RegExp(r'[\u3400-\u9fff]');

/// A trimmed single-kanji alternative, or null for kana, original text, or
/// malformed values.
String? singleKanjiAlternative(Object? value) {
  if (value is! String) return null;
  final clean = value.trim();
  if (clean.length != 1 || !_kanji.hasMatch(clean)) return null;
  return clean;
}

/// Character indexes in [spelling] that are kanji; kana, iteration marks and
/// other characters are preserved in place.
List<int> kanjiPositions(String spelling) => [
  for (var index = 0; index < spelling.length; index++)
    if (_kanji.hasMatch(spelling[index])) index,
];

/// Alternatives for each kanji position in [spelling]. [leading] alternatives
/// stay first; [spellings] are complete local candidates whose changed kanji
/// characters fill later positions or add validation reserves.
List<List<String>> mergeKanjiAlternatives(
  String spelling, {
  Iterable<List<String>> leading = const [],
  Iterable<String> spellings = const [],
}) {
  final positions = kanjiPositions(spelling);
  final merged = [for (final _ in positions) <String>{}];

  void add(int positionIndex, Object? raw) {
    final value = singleKanjiAlternative(raw);
    if (value == null || value == spelling[positions[positionIndex]]) return;
    merged[positionIndex].add(value);
  }

  var index = 0;
  for (final group in leading) {
    if (index >= positions.length) break;
    for (final value in group) {
      add(index, value);
    }
    index++;
  }
  for (final candidate in spellings) {
    if (candidate.length != spelling.length) continue;
    for (
      var positionIndex = 0;
      positionIndex < positions.length;
      positionIndex++
    ) {
      add(positionIndex, candidate[positions[positionIndex]]);
    }
  }
  return [
    for (final alternatives in merged) alternatives.toList(growable: false),
  ];
}

/// How many leading alternatives per position came from the model in
/// [alternatives] produced by [mergeKanjiAlternatives].
List<int> kanjiLlmCounts(
  String spelling,
  List<List<String>> alternatives,
  Iterable<List<String>> leading,
) {
  final positions = kanjiPositions(spelling);
  final counts = <int>[];
  var index = 0;
  for (final group in leading) {
    if (index >= positions.length) break;
    final fromModel = <String>{
      for (final raw in group) ?singleKanjiAlternative(raw),
    };
    var count = 0;
    if (index < alternatives.length) {
      for (final alternative in alternatives[index]) {
        if (!fromModel.contains(alternative)) break;
        count++;
      }
    }
    counts.add(count);
    index++;
  }
  while (counts.length < positions.length) {
    counts.add(0);
  }
  return counts;
}

/// Complete candidate spellings from per-position alternatives, preserving all
/// non-kanji characters. Includes single-position changes and bounded balanced
/// combinations so three decoys can cover every kanji position.
List<String> composeKanjiCandidates(
  String spelling,
  List<List<String>> alternatives,
) {
  final positions = kanjiPositions(spelling);
  if (positions.isEmpty) return const [];
  final usable = [
    for (var index = 0; index < positions.length; index++)
      index < alternatives.length ? alternatives[index] : const <String>[],
  ];
  if (usable.any((options) => options.isEmpty)) return const [];

  final out = <String>{};
  void add(Map<int, String> changes) {
    var candidate = spelling;
    for (final change in changes.entries) {
      final index = positions[change.key];
      candidate = candidate.replaceRange(index, index + 1, change.value);
    }
    out.add(candidate);
  }

  for (var position = 0; position < positions.length; position++) {
    for (final alternative in usable[position]) {
      add({position: alternative});
    }
  }

  const slotLimit = 30;
  for (var slot = 0; slot < 3; slot++) {
    final slotPositions = [
      for (var position = 0; position < positions.length; position++)
        if (position % 3 == slot) position,
    ];
    if (slotPositions.length < 2) continue;
    for (final combination in _boundedCombinations([
      for (final position in slotPositions) usable[position],
    ], slotLimit)) {
      add({
        for (var index = 0; index < slotPositions.length; index++)
          slotPositions[index]: combination[index],
      });
    }
  }

  const pairLimit = 9;
  for (var first = 0; first < positions.length; first++) {
    for (var second = first + 1; second < positions.length; second++) {
      for (final combination in _boundedCombinations([
        usable[first],
        usable[second],
      ], pairLimit)) {
        add({first: combination[0], second: combination[1]});
      }
    }
  }

  if (positions.length == 2 || positions.length == 3) {
    for (final combination in _boundedCombinations(usable, slotLimit)) {
      add({
        for (var position = 0; position < positions.length; position++)
          position: combination[position],
      });
    }
  }
  return out.toList(growable: false);
}

/// Picks three valid candidates that collectively change every kanji position.
/// Coverage is required; ties prefer fewer total changes, a more even spread,
/// fewer local supplements, and earlier alternatives. Returns an empty list
/// when coverage is impossible.
List<String> selectKanjiDecoys(
  String spelling,
  Iterable<String> validCandidates, {
  List<List<String>> alternatives = const [],
  List<int> llmCounts = const [],
}) {
  final positions = kanjiPositions(spelling);
  if (positions.isEmpty) return const [];

  final buckets = <int, List<_ScoredKanjiCandidate>>{};
  var order = 0;
  for (final candidate in validCandidates) {
    final currentOrder = order++;
    if (candidate.length != spelling.length) continue;
    var mask = 0;
    var localUses = 0;
    var rankSum = 0;
    for (var index = 0; index < positions.length; index++) {
      final actual = candidate[positions[index]];
      if (actual == spelling[positions[index]]) continue;
      mask |= 1 << index;
      final options = index < alternatives.length
          ? alternatives[index]
          : const <String>[];
      final alternativeIndex = options.indexOf(actual);
      if (alternativeIndex < 0) continue;
      rankSum += alternativeIndex;
      final llmLimit = index < llmCounts.length ? llmCounts[index] : 0;
      if (alternativeIndex >= llmLimit) localUses++;
    }
    if (mask == 0) continue;
    buckets
        .putIfAbsent(mask, () => [])
        .add(
          _ScoredKanjiCandidate(
            value: candidate,
            mask: mask,
            count: _bitCount(mask),
            localUses: localUses,
            rankSum: rankSum,
            order: currentOrder,
          ),
        );
  }

  for (final bucket in buckets.values) {
    bucket.sort(_compareCandidates);
    if (bucket.length > 3) bucket.removeRange(3, bucket.length);
  }

  final all = (1 << positions.length) - 1;
  final entries = buckets.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  _KanjiSelection? best;
  for (var first = 0; first < entries.length; first++) {
    final a = entries[first];
    for (var second = first; second < entries.length; second++) {
      final b = entries[second];
      final pairMask = a.key | b.key;
      for (var third = second; third < entries.length; third++) {
        final c = entries[third];
        if ((pairMask | c.key) != all) continue;
        final List<_ScoredKanjiCandidate> picks;
        if (first == second && second == third) {
          if (a.value.length < 3) continue;
          picks = a.value.sublist(0, 3);
        } else if (first == second) {
          if (a.value.length < 2) continue;
          picks = [a.value[0], a.value[1], c.value[0]];
        } else if (second == third) {
          if (b.value.length < 2) continue;
          picks = [a.value[0], b.value[0], b.value[1]];
        } else {
          picks = [a.value[0], b.value[0], c.value[0]];
        }
        picks.sort((x, y) => x.order.compareTo(y.order));
        final selection = _KanjiSelection(picks);
        if (best == null || selection.compareTo(best) < 0) {
          best = selection;
        }
      }
    }
  }
  return best == null
      ? const []
      : [for (final candidate in best.candidates) candidate.value];
}

int _compareCandidates(_ScoredKanjiCandidate a, _ScoredKanjiCandidate b) {
  final local = a.localUses.compareTo(b.localUses);
  if (local != 0) return local;
  final rank = a.rankSum.compareTo(b.rankSum);
  if (rank != 0) return rank;
  return a.order.compareTo(b.order);
}

class _ScoredKanjiCandidate {
  const _ScoredKanjiCandidate({
    required this.value,
    required this.mask,
    required this.count,
    required this.localUses,
    required this.rankSum,
    required this.order,
  });

  final String value;
  final int mask;
  final int count;
  final int localUses;
  final int rankSum;
  final int order;
}

class _KanjiSelection {
  _KanjiSelection(this.candidates)
    : total = candidates.fold(0, (sum, candidate) => sum + candidate.count),
      spread =
          candidates
              .map((candidate) => candidate.count)
              .reduce((a, b) => a > b ? a : b) -
          candidates
              .map((candidate) => candidate.count)
              .reduce((a, b) => a < b ? a : b),
      localUses = candidates.fold(
        0,
        (sum, candidate) => sum + candidate.localUses,
      ),
      rankSum = candidates.fold(0, (sum, candidate) => sum + candidate.rankSum);

  final List<_ScoredKanjiCandidate> candidates;
  final int total;
  final int spread;
  final int localUses;
  final int rankSum;

  int compareTo(_KanjiSelection other) {
    final totalOrder = total.compareTo(other.total);
    if (totalOrder != 0) return totalOrder;
    final spreadOrder = spread.compareTo(other.spread);
    if (spreadOrder != 0) return spreadOrder;
    final localOrder = localUses.compareTo(other.localUses);
    if (localOrder != 0) return localOrder;
    final rankOrder = rankSum.compareTo(other.rankSum);
    if (rankOrder != 0) return rankOrder;
    for (var index = 0; index < candidates.length; index++) {
      final order = candidates[index].order.compareTo(
        other.candidates[index].order,
      );
      if (order != 0) return order;
    }
    return 0;
  }
}

Iterable<List<String>> _boundedCombinations(
  List<List<String>> options,
  int limit,
) sync* {
  if (options.isEmpty || options.any((option) => option.isEmpty)) return;
  final indexes = List<int>.filled(options.length, 0);
  var emitted = 0;
  while (emitted < limit) {
    yield [
      for (var index = 0; index < options.length; index++)
        options[index][indexes[index]],
    ];
    emitted++;
    var cursor = options.length - 1;
    while (cursor >= 0) {
      indexes[cursor]++;
      if (indexes[cursor] < options[cursor].length) break;
      indexes[cursor] = 0;
      cursor--;
    }
    if (cursor < 0) return;
  }
}

int _bitCount(int value) {
  var count = 0;
  while (value != 0) {
    count += value & 1;
    value >>= 1;
  }
  return count;
}
