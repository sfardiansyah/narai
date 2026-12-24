import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../../dictionary/domain/dictionary.dart';
import '../../llm/domain/llm.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import 'decoy_pool.dart';
import 'decoy_validator.dart';
import 'generation_job.dart';
import 'kanji_decoy_composer.dart';
import 'kanji_look_alikes.dart';
import 'repositories.dart';

/// Upgrades local Decoy Pools through the user's LLM: `fallback` meaning pools
/// and `fallback` or `dictionary` kanji pools. One call covers a batch of
/// Entries, keyed by Entry id. Local validation always runs before a candidate
/// is stored; the verifier can only drop candidates.
class UpgradeDecoyPools {
  UpgradeDecoyPools({
    required this.decoys,
    required this.llm,
    required this.readings,
    this.validator = const DecoyValidator(),
    this.batchSize = 10,
  });

  final DecoyRepository decoys;
  final LlmClient llm;
  final ReadingSource readings;
  final DecoyValidator validator;
  final int batchSize;

  static const promptVersion = 'decoys-v6';

  static const _candidateCount = 5;

  /// Thinking tokens share the output budget with the JSON reply, so the cap
  /// grows with the batch.
  static int _maxTokens(int entries) => max(8000, 3200 * entries);

  bool _running = false;
  Timer? _retryTimer;

  /// Static prefixes stay first so provider prompt caching applies.
  static const _meaningSystem =
      'You write wrong multiple-choice answers for a Japanese vocabulary '
      'quiz. Reply with one JSON object only.\n'
      'The user message maps Entry ids to Japanese words, readings and their '
      'correct meaning in a target language. The meaning may list several '
      'senses separated by ";", each with optional parenthetical context, '
      'for example "tenggelam (karena berat)". Return an object with the '
      'same ids as keys and, for each, exactly five short plausible but '
      'incorrect meanings in the target language. Keep every decoy to at '
      'most 48 characters and never use more ";"-separated meanings than '
      'the gloss. Match the word\'s part of speech and word '
      'form. Each meaning may add optional parenthetical context. A decoy '
      'may reuse the gloss\'s base word only with a different parenthetical '
      'context that makes it incorrect. Never use a correct translation, a '
      'synonym or another valid answer. No explanations and no markdown.';

  static const _kanjiSystem =
      'You write wrong Japanese spellings for a kanji quiz. Reply with one '
      'JSON object only.\n'
      'The user message maps Entry ids to Japanese words and readings, gives '
      'alternatives_per_position, and includes local_candidates from an '
      'offline look-alike table. Treat local_candidates as optional hints, '
      'not a fixed list: use them only when they are plausible, and also '
      'generate your own better alternatives from kanji components and '
      'visual similarity. Return an object with the same ids as keys and, '
      'for each, an array with one entry per kanji position in the word, in '
      'order; do not include kana positions. Each entry is an array of '
      'distinct single-kanji alternatives for that position, with '
      'alternatives_per_position entries. Keep every kana character exactly '
      'where it is in the correct spelling and replace only kanji characters '
      'with other kanji. Never return a real word read the same way as the '
      'correct word. No explanations and no markdown.';

  static const _verifierSystem =
      'You check multiple-choice options for a Japanese vocabulary quiz. '
      'Reply with one JSON object only.\n'
      'The user message maps Entry ids to the word, its correct meaning and '
      'the candidate options. Meanings may list several ";"-separated '
      'senses and include parenthetical context such as '
      '"tenggelam (karena berat)". Judge each meaning together with its '
      'context: a different context can make an option incorrect, while a '
      'matching meaning and context is correct. Return an object with the '
      'same ids as keys and, for each, an array of zero-based indices of '
      'options that could also be a correct translation. Flag an option if '
      'any of its meaning-and-context pairs is correct. Return an empty '
      'array when none are correct. Return indices only.';

  /// Drains every eligible batch and schedules the next backed-off retry.
  /// [now] also drives the retry backoff.
  Future<void> run(DateTime now) async {
    if (_running) return;
    _running = true;
    final generation = decoys.dataGeneration;
    try {
      await _drain(now, generation);
    } finally {
      _running = false;
      try {
        await _scheduleRetry(now);
      } catch (_) {
        // A missing retry schedule must not lose the upgrades already saved.
      }
    }
  }

  Future<void> _drain(DateTime now, int generation) async {
    while (decoys.dataGeneration == generation) {
      final targets = await decoys.upgradeTargets(now: now, limit: batchSize);
      if (targets.isEmpty) return;

      final byFace = <Face, List<DecoyUpgradeTarget>>{};
      for (final target in targets) {
        byFace.putIfAbsent(target.pool.answerFace, () => []).add(target);
      }
      var progressed = false;
      for (final entry in byFace.entries) {
        if (await _upgrade(entry.key, entry.value, now, generation)) {
          progressed = true;
        }
      }
      // A skipped batch stays eligible; stop instead of spinning on it.
      if (!progressed) return;
    }
  }

  Future<void> _scheduleRetry(DateTime now) async {
    _retryTimer?.cancel();
    final retryAt = await decoys.nextUpgradeRetryAt();
    if (retryAt == null) return;
    final delay = retryAt.difference(now);
    // A due retry that made no progress was skipped; do not spin on it.
    if (delay <= Duration.zero) return;
    _retryTimer = Timer(delay, () {
      unawaited(run(DateTime.now()));
    });
  }

  Future<bool> _upgrade(
    Face face,
    List<DecoyUpgradeTarget> targets,
    DateTime now,
    int generation,
  ) async {
    final forbidden = <int, Set<String>>{};
    final deckEntries = <int, List<Entry>>{};
    final eligible = <DecoyUpgradeTarget>[];
    for (final target in targets) {
      if (face == Face.kanji) {
        try {
          final words = await readings.homophones(target.entry.reading);
          forbidden[target.entry.id] = {
            for (final word in words)
              if (word.headword != target.entry.kanji) word.headword,
          };
        } on DictionaryNotReady {
          // The local dictionary retries; without it a same-reading real word
          // cannot be rejected, so this kanji pool must wait.
          continue;
        }
      } else {
        final others = deckEntries[target.deckId] ??= await decoys
            .entriesInDeck(target.deckId);
        forbidden.putIfAbsent(target.entry.id, () => {}).addAll([
          for (final other in others)
            if (other.id != target.entry.id &&
                other.reading == target.entry.reading)
              other.gloss,
        ]);
      }
      final reported = await decoys.reportedItems(target.pool.id);
      forbidden.putIfAbsent(target.entry.id, () => {}).addAll(reported);
      eligible.add(target);
    }
    if (eligible.isEmpty || decoys.dataGeneration != generation) return false;

    try {
      final generated = await _generate(face, eligible);
      if (decoys.dataGeneration != generation) return false;
      final validated = <int, List<String>>{};
      if (face == Face.kanji) {
        final alternatives = _parseKanjiAlternatives(generated.text);
        for (final target in eligible) {
          final id = target.entry.id;
          final leading = alternatives[id];
          if (leading == null) continue;
          final merged = mergeKanjiAlternatives(
            target.entry.kanji,
            leading: leading,
            spellings: [
              ...target.pool.decoys,
              ...kanjiCandidates(target.entry.kanji),
            ],
          );
          final candidates = composeKanjiCandidates(target.entry.kanji, merged);
          final valid = candidates.isEmpty
              ? const <String>[]
              : validator.valid(
                  face: face,
                  answer: target.entry.kanji,
                  candidates: candidates,
                  forbidden: forbidden[id] ?? const {},
                  limit: candidates.length,
                );
          validated[id] = selectKanjiDecoys(
            target.entry.kanji,
            valid,
            alternatives: merged,
            llmCounts: kanjiLlmCounts(target.entry.kanji, merged, leading),
          );
        }
      } else {
        final candidates = _parseCandidates(generated.text);
        for (final target in eligible) {
          final id = target.entry.id;
          validated[id] = validator.valid(
            face: face,
            answer: target.entry.valueFor(face),
            candidates: candidates[id] ?? const [],
            forbidden: forbidden[id] ?? const {},
            limit: _candidateCount,
          );
        }
      }
      if (decoys.dataGeneration != generation) return false;
      // Verification is meaning-only and may only remove options.
      final flagged = face == Face.gloss
          ? await _verify(eligible, validated)
          : const <int, Set<int>>{};
      if (decoys.dataGeneration != generation) return false;

      final failed = <DecoyUpgradeTarget>[];
      var progressed = false;
      for (final target in eligible) {
        final id = target.entry.id;
        final valid = validated[id] ?? const <String>[];
        final rejected = flagged[id] ?? const <int>{};
        final kept = [
          for (var index = 0; index < valid.length; index++)
            if (!rejected.contains(index)) valid[index],
        ];
        if (kept.length < 3) {
          failed.add(target);
          continue;
        }

        final replaced = await decoys.savePool(
          entryId: id,
          answerFace: face,
          lang: target.pool.lang,
          decoys: kept.take(3).toList(),
          status: DecoyPoolStatus.ready,
          source: DecoySources.llm,
          promptVersion: promptVersion,
          now: now,
          replaceSource: target.pool.source,
          expectedGeneration: generation,
          expectedEntry: target.entry,
        );
        if (!replaced) {
          if (decoys.dataGeneration != generation) return false;
          // The Entry or pool changed meanwhile; the next drain re-reads both.
          progressed = true;
          continue;
        }
        await _completeJob(id, face, generation);
        progressed = true;
      }
      if (failed.isNotEmpty) {
        await _fail(failed, face, now, generation);
        if (decoys.dataGeneration != generation) return false;
        progressed = true;
      }
      return progressed;
    } on LlmFailure catch (failure) {
      if (decoys.dataGeneration != generation) return false;
      if (_isProviderUnavailable(failure.kind)) return false;
      await _fail(eligible, face, now, generation);
      return decoys.dataGeneration == generation;
    } catch (_) {
      if (decoys.dataGeneration != generation) return false;
      await _fail(eligible, face, now, generation);
      return decoys.dataGeneration == generation;
    }
  }

  Future<LlmResponse> _generate(Face face, List<DecoyUpgradeTarget> targets) =>
      llm.complete(
        LlmRequest(
          task: LlmTask.decoys,
          system: face == Face.gloss ? _meaningSystem : _kanjiSystem,
          prompt: jsonEncode({
            for (final target in targets)
              '${target.entry.id}': {
                'word': target.entry.kanji,
                'reading': target.entry.reading,
                if (face == Face.kanji) ...{
                  'local_candidates': target.pool.decoys,
                  'alternatives_per_position': _alternativesPerPosition(
                    target.entry.kanji,
                  ),
                },
                if (face == Face.gloss) 'gloss': target.entry.gloss,
                if (face == Face.gloss)
                  'language': target.entry.glossLanguage.englishName,
                if (target.entry.partOfSpeech.isNotEmpty)
                  'part_of_speech': target.entry.partOfSpeech.join(','),
              },
          }),
          json: true,
          maxTokens: _maxTokens(targets.length),
        ),
      );

  static int _alternativesPerPosition(String spelling) =>
      kanjiPositions(spelling).length <= 3 ? 5 : 3;

  Future<Map<int, Set<int>>> _verify(
    List<DecoyUpgradeTarget> targets,
    Map<int, List<String>> options,
  ) async {
    final withOptions = [
      for (final target in targets)
        if ((options[target.entry.id] ?? const []).isNotEmpty) target,
    ];
    if (withOptions.isEmpty) return const {};

    try {
      final response = await llm.complete(
        LlmRequest(
          task: LlmTask.verify,
          system: _verifierSystem,
          prompt: jsonEncode({
            for (final target in withOptions)
              '${target.entry.id}': {
                'word': target.entry.kanji,
                'reading': target.entry.reading,
                'answer': target.entry.gloss,
                'language': target.entry.glossLanguage.englishName,
                'options': options[target.entry.id],
              },
          }),
          json: true,
          maxTokens: _maxTokens(withOptions.length),
        ),
      );
      return _parseFlags(response.text, options);
    } on LlmFailure {
      // The verifier only adds a filter; local validation already approved
      // these candidates.
      return const {};
    } catch (_) {
      return const {};
    }
  }

  /// Records a failed batch: already usable local pools stay reviewable,
  /// while pending ones surface `failed`. The Generation Job backs off.
  Future<void> _fail(
    List<DecoyUpgradeTarget> targets,
    Face face,
    DateTime now,
    int generation,
  ) async {
    if (decoys.dataGeneration != generation) return;
    for (final target in targets) {
      if (decoys.dataGeneration != generation) return;
      final id = target.entry.id;
      final current = await decoys.poolFor(id, face);
      if (decoys.dataGeneration != generation) return;
      if (current == null || !_isUpgradeableSource(current.source, face)) {
        continue;
      }
      if (current.status != DecoyPoolStatus.ready) {
        final replaced = await decoys.savePool(
          entryId: id,
          answerFace: face,
          lang: current.lang,
          decoys: current.decoys,
          status: DecoyPoolStatus.failed,
          source: current.source,
          promptVersion: current.promptVersion,
          now: now,
          replaceSource: current.source,
          expectedGeneration: generation,
        );
        if (!replaced) continue;
      }
      await _recordFailure(id, face, now, generation);
    }
  }

  static bool _isUpgradeableSource(String source, Face face) =>
      source == DecoySources.fallback ||
      (face == Face.kanji && source == DecoySources.dictionary);

  Future<void> _recordFailure(
    int entryId,
    Face face,
    DateTime now,
    int generation,
  ) async {
    if (decoys.dataGeneration != generation) return;
    var job = await decoys.jobFor(entryId);
    if (decoys.dataGeneration != generation) return;
    if (job == null) {
      await decoys.enqueueJob(entryId, [face], expectedGeneration: generation);
      if (decoys.dataGeneration != generation) return;
      job = await decoys.jobFor(entryId);
      if (job == null) return;
    }
    final faces = {...job.faces, face};
    final attempts = job.attempts + 1;
    await decoys.updateJob(
      id: job.id,
      faces: faces.toList(),
      status: generationRetryStatus(attempts),
      attempts: attempts,
      nextRetryAt: now.add(generationRetryDelay(attempts)),
      expectedGeneration: generation,
    );
  }

  Future<void> _completeJob(int entryId, Face face, int generation) async {
    if (decoys.dataGeneration != generation) return;
    final job = await decoys.jobFor(entryId);
    if (job == null || decoys.dataGeneration != generation) return;
    final remaining = [
      for (final other in job.faces)
        if (other != face) other,
    ];
    await decoys.updateJob(
      id: job.id,
      faces: remaining,
      status: remaining.isEmpty ? 'done' : 'pending',
      attempts: remaining.isEmpty ? 0 : job.attempts,
      expectedGeneration: generation,
    );
  }

  static bool _isProviderUnavailable(LlmFailureKind kind) => switch (kind) {
    LlmFailureKind.noProvider ||
    LlmFailureKind.consentRequired ||
    LlmFailureKind.capped => true,
    _ => false,
  };

  static Map<int, List<List<String>>> _parseKanjiAlternatives(String text) {
    final decoded = jsonDecode(text);
    if (decoded is! Map) throw const FormatException('Expected an object.');
    final out = <int, List<List<String>>>{};
    for (final entry in decoded.entries) {
      final id = int.tryParse('${entry.key}');
      if (id == null) continue;
      if (entry.value case final List<dynamic> positions) {
        out[id] = [
          for (final position in positions)
            if (position is List<dynamic>)
              [for (final item in position) ?singleKanjiAlternative(item)]
            else
              throw const FormatException('Expected position arrays.'),
        ];
      } else {
        throw const FormatException('Expected position arrays.');
      }
    }
    return out;
  }

  static Map<int, List<String>> _parseCandidates(String text) {
    final decoded = jsonDecode(text);
    if (decoded is! Map) throw const FormatException('Expected an object.');
    final entries = decoded['entries'] is Map
        ? decoded['entries'] as Map
        : decoded;
    final out = <int, List<String>>{};
    for (final entry in entries.entries) {
      final id = int.tryParse('${entry.key}');
      if (id == null) continue;
      final values = _strings(entry.value);
      if (values != null) out[id] = values.take(_candidateCount).toList();
    }
    return out;
  }

  static List<String>? _strings(Object? value) {
    if (value is List) {
      return [
        for (final item in value)
          if (item is String && item.trim().isNotEmpty) item.trim(),
      ];
    }
    if (value is Map) {
      for (final key in const ['decoys', 'candidates', 'options', 'values']) {
        if (value[key] case final List<dynamic> items) {
          return _strings(items);
        }
      }
    }
    return null;
  }

  static Map<int, Set<int>> _parseFlags(
    String text,
    Map<int, List<String>> options,
  ) {
    final decoded = jsonDecode(text);
    if (decoded is List && options.length == 1) {
      return {
        options.keys.single: _indices(decoded, options.values.single.length),
      };
    }
    if (decoded is! Map) return const {};
    final entries = decoded['flags'] is Map ? decoded['flags'] as Map : decoded;
    final out = <int, Set<int>>{};
    for (final entry in entries.entries) {
      final id = int.tryParse('${entry.key}');
      final count = options[id]?.length;
      if (id == null || count == null) continue;
      final raw = switch (entry.value) {
        final List<dynamic> values => values,
        final Map map => switch (map['indices'] ?? map['flags']) {
          final List<dynamic> values => values,
          _ => const <dynamic>[],
        },
        _ => const <dynamic>[],
      };
      final indices = _indices(raw, count);
      if (indices.isNotEmpty) out[id] = indices;
    }
    return out;
  }

  static Set<int> _indices(List<dynamic> values, int count) => {
    for (final value in values)
      if (int.tryParse('$value') case final index?
          when index >= 0 && index < count)
        index,
  };
}
