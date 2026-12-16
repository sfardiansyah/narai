import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:material_ui/material_ui.dart';

/// Debug-only bake-off between an on-device LLM and an embedding model.
///
/// Not production code: it installs models, runs a handful of validation and
/// decoy cases, and prints raw output. Used to choose the decoy pipeline.
class BakeOffScreen extends StatefulWidget {
  const BakeOffScreen({super.key});

  @override
  State<BakeOffScreen> createState() => _BakeOffScreenState();
}

class _BakeOffScreenState extends State<BakeOffScreen> {
  static Future<void>? _initialization;

  static final _qwen = LiteRtLmModels.qwen3_0_6b.dynamicInt4;
  static final _embedder = LiteRtEmbedders.embeddinggemma2Text270m.generic;

  String _status = 'Idle';
  double _progress = 0;
  bool _busy = false;
  String? _error;
  InferenceModel? _model;
  EmbeddingModel? _embedding;
  final List<_CaseResult> _validation = [];
  final List<_DecoyResult> _decoys = [];
  final List<_EmbeddingResult> _embeddings = [];

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    if (!_isAndroid) {
      _status = 'Android only. iOS is buildable but the model is unsupported.';
    }
  }

  Future<void> _initialize() async {
    _initialization ??= FlutterEdgeAi.initialize(
      inferenceEngines: const [LiteRtLmEngine()],
      embeddingBackends: const [LiteRtEmbeddingBackend()],
    );
    await _initialization;
  }

  Future<void> _guard(Future<void> Function() work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _progress = 0;
    });
    try {
      await work();
    } catch (error) {
      _initialization = null;
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadModel() => _guard(() async {
    setState(() => _status = 'Preparing inference engine...');
    await _initialize();
    final installed = await FlutterEdgeAi.isModelInstalled(
      _qwen.file.installFilename,
    );
    if (!installed) {
      setState(() => _status = 'Downloading Qwen3 0.6B (345 MB)...');
      await FlutterEdgeAi.installModelFromCatalog(_qwen)
          .withProgress((percent) {
            if (mounted) setState(() => _progress = percent / 100);
          })
          .install();
    }
    setState(() => _status = 'Loading Qwen3 0.6B on CPU...');
    _model = await FlutterEdgeAi.getActiveModel(
      defaults: _qwen.runtimeDefaults,
      preferredBackend: PreferredBackend.cpu,
      maxTokens: 2048,
    );
    setState(() {
      _status =
          'Qwen3 0.6B ready. '
          'Structured output: ${_model!.structuredOutputSupport.isSupported}';
    });
  });

  Future<void> _loadEmbedder() => _guard(() async {
    setState(() => _status = 'Preparing embedding engine...');
    await _initialize();
    final installed = await FlutterEdgeAi.listInstalledModels();
    if (!installed.contains(_embedder.model.installFilename)) {
      setState(() => _status = 'Downloading EmbeddingGemma 2 (165 MB)...');
      await FlutterEdgeAi.installEmbedder().fromCatalog(_embedder).withProgress(
        (percent) {
          if (mounted) setState(() => _progress = percent / 100);
        },
      ).install();
    }
    setState(() => _status = 'Loading EmbeddingGemma 2 on CPU...');
    _embedding = await FlutterEdgeAi.getActiveEmbedder(
      preferredBackend: PreferredBackend.cpu,
    );
    setState(() {
      _status = 'EmbeddingGemma 2 ready. Dimension: ${_embedding!.dimension}';
    });
  });

  Future<void> _runValidation() => _guard(() async {
    final model = _model;
    if (model == null) throw StateError('Load Qwen3 0.6B first.');
    _validation.clear();
    for (final testCase in _validationCases) {
      if (!mounted) return;
      setState(() => _status = 'Checking ${testCase.kanji}...');
      _validation.add(await _checkCase(model, testCase));
    }
    setState(() => _status = 'Validation run complete.');
  });

  Future<void> _runDecoys() => _guard(() async {
    final model = _model;
    if (model == null) throw StateError('Load Qwen3 0.6B first.');
    _decoys.clear();
    for (final testCase in _validationCases.take(3)) {
      if (!mounted) return;
      setState(() => _status = 'Generating decoys for ${testCase.kanji}...');
      _decoys.add(await _generateDecoys(model, testCase));
    }
    setState(() => _status = 'Decoy run complete.');
  });

  Future<void> _runEmbeddings() => _guard(() async {
    final embedding = _embedding;
    if (embedding == null) throw StateError('Load EmbeddingGemma 2 first.');
    _embeddings.clear();
    for (final testCase in _embeddingCases) {
      if (!mounted) return;
      setState(() => _status = 'Embedding ${testCase.kanji}...');
      _embeddings.add(await _compareEmbeddings(embedding, testCase));
    }
    setState(() => _status = 'Embedding run complete.');
  });

  Future<_CaseResult> _checkCase(InferenceModel model, _Case testCase) async {
    final stopwatch = Stopwatch()..start();
    final raw = await _ask(
      model,
      system:
          'You check Japanese vocabulary flashcards. Reply with JSON only, '
          'no markdown fences.',
      prompt: _validationPrompt(testCase),
      maxOutputTokens: 160,
      responseFormat: _validationFormat,
    );
    final json = _extractJson(raw);
    return _CaseResult(
      testCase: testCase,
      raw: raw,
      readingOk: json?['reading_ok'] is bool
          ? json!['reading_ok'] as bool
          : null,
      meaningOk: json?['meaning_ok'] is bool
          ? json!['meaning_ok'] as bool
          : null,
      note: json?['note']?.toString(),
      elapsedMs: stopwatch.elapsedMilliseconds,
    );
  }

  Future<_DecoyResult> _generateDecoys(
    InferenceModel model,
    _Case testCase,
  ) async {
    final stopwatch = Stopwatch()..start();
    final raw = await _ask(
      model,
      system:
          'You generate wrong multiple-choice options for a Japanese '
          'vocabulary flashcard. Reply with JSON only, no markdown fences.',
      prompt: _decoyPrompt(testCase),
      maxOutputTokens: 260,
      responseFormat: _decoyFormat,
    );
    final json = _extractJson(raw);
    return _DecoyResult(
      testCase: testCase,
      raw: raw,
      json: json,
      elapsedMs: stopwatch.elapsedMilliseconds,
    );
  }

  Future<_EmbeddingResult> _compareEmbeddings(
    EmbeddingModel embedding,
    _EmbeddingCase testCase,
  ) async {
    final stopwatch = Stopwatch()..start();
    final scores = <String, double>{};
    final target = await embedding.embed(
      EmbeddingInput.text(testCase.gloss),
      taskType: TaskType.sentenceSimilarity,
    );
    for (final candidate in testCase.candidates) {
      final vector = await embedding.embed(
        EmbeddingInput.text(candidate),
        taskType: TaskType.sentenceSimilarity,
      );
      scores[candidate] = _cosine(target, vector);
    }
    return _EmbeddingResult(
      testCase: testCase,
      scores: scores,
      elapsedMs: stopwatch.elapsedMilliseconds,
    );
  }

  Future<String> _ask(
    InferenceModel model, {
    required String system,
    required String prompt,
    required int maxOutputTokens,
    ResponseFormat? responseFormat,
  }) async {
    final session = await model.openSession(
      systemInstruction: system,
      temperature: 0.2,
      topK: 20,
      topP: 0.8,
      maxOutputTokens: maxOutputTokens,
      responseFormat: responseFormat,
    );
    try {
      await session.addQueryChunk(Message.text(text: prompt, isUser: true));
      return await session.getResponse();
    } finally {
      await session.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Model bake-off')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!_isAndroid)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'This spike runs on Android only. iOS builds, but the '
                    'on-device model is unsupported.',
                  ),
                ),
              ),
            if (_isAndroid) ...[
              Text(_status, style: theme.textTheme.titleMedium),
              if (_busy) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: _progress == 0 ? null : _progress,
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: _busy ? null : _loadModel,
                    child: const Text('Load Qwen3 0.6B'),
                  ),
                  FilledButton.tonal(
                    onPressed: _busy ? null : _loadEmbedder,
                    child: const Text('Load EmbeddingGemma 2'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _busy || _model == null ? null : _runValidation,
                    child: const Text('Run validation cases'),
                  ),
                  OutlinedButton(
                    onPressed: _busy || _model == null ? null : _runDecoys,
                    child: const Text('Run decoy cases'),
                  ),
                  OutlinedButton(
                    onPressed: _busy || _embedding == null
                        ? null
                        : _runEmbeddings,
                    child: const Text('Run embedding cases'),
                  ),
                ],
              ),
            ],
            if (_validation.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Validation', style: theme.textTheme.titleLarge),
              for (final result in _validation) _ValidationTile(result: result),
            ],
            if (_decoys.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Decoys', style: theme.textTheme.titleLarge),
              for (final result in _decoys) _DecoyTile(result: result),
            ],
            if (_embeddings.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Embeddings', style: theme.textTheme.titleLarge),
              for (final result in _embeddings) _EmbeddingTile(result: result),
            ],
          ],
        ),
      ),
    );
  }
}

String _validationPrompt(_Case testCase) {
  final language = testCase.language == 'id' ? 'Indonesian' : 'English';
  return '''
Check this flashcard.
Kanji: ${testCase.kanji}
Reading: ${testCase.reading}
Meaning ($language): ${testCase.gloss}

Return only this JSON:
{"reading_ok": true/false, "meaning_ok": true/false, "note": "short reason"}

Rules:
- reading_ok is false only if the reading is clearly not a possible reading of the kanji or word.
- meaning_ok is false only if the meaning is clearly wrong for the Japanese word.
- If the word is a name, slang, or you are unsure, set both true and note "tidak dapat diverifikasi".
- The note is one short sentence in Indonesian.
''';
}

String _decoyPrompt(_Case testCase) {
  final language = testCase.language == 'id' ? 'Indonesian' : 'English';
  return '''
Target: ${testCase.kanji} (${testCase.reading}), meaning: "${testCase.gloss}" ($language).
Generate exactly 3 wrong options for each answer face.

Return only this JSON:
{"meaning": ["...", "...", "..."], "reading": ["...", "...", "..."], "kanji": ["...", "...", "..."]}

Rules:
- meaning: $language, same category, plausible but wrong; never a synonym of "${testCase.gloss}".
- reading: kana strings, plausible but never equal to "${testCase.reading}".
- kanji: real Japanese words, different from "${testCase.kanji}", same category.
- Exactly 3 each, no duplicates, no explanations.
''';
}

Map<String, Object?>? _extractJson(String raw) {
  final start = raw.indexOf('{');
  final end = raw.lastIndexOf('}');
  if (start < 0 || end <= start) return null;
  try {
    final value = jsonDecode(raw.substring(start, end + 1));
    return value is Map<String, Object?> ? value : null;
  } catch (_) {
    return null;
  }
}

final _validationFormat = ResponseFormat.jsonSchema({
  'type': 'object',
  'properties': {
    'reading_ok': {'type': 'boolean'},
    'meaning_ok': {'type': 'boolean'},
    'note': {'type': 'string'},
  },
  'required': ['reading_ok', 'meaning_ok', 'note'],
  'additionalProperties': false,
});

final _decoyFormat = ResponseFormat.jsonSchema({
  'type': 'object',
  'properties': {
    'meaning': _threeStrings,
    'reading': _threeStrings,
    'kanji': _threeStrings,
  },
  'required': ['meaning', 'reading', 'kanji'],
  'additionalProperties': false,
});

const _threeStrings = <String, Object?>{
  'type': 'array',
  'items': <String, Object?>{'type': 'string'},
  'minItems': 3,
  'maxItems': 3,
};

double _cosine(List<double> a, List<double> b) {
  var dot = 0.0;
  var normA = 0.0;
  var normB = 0.0;
  for (var i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    normA += a[i] * a[i];
    normB += b[i] * b[i];
  }
  if (normA == 0 || normB == 0) return 0;
  return dot / math.sqrt(normA * normB);
}

class _Case {
  const _Case(
    this.kanji,
    this.reading,
    this.gloss, {
    this.language = 'id',
    required this.readingOk,
    required this.meaningOk,
  });

  final String kanji;
  final String reading;
  final String gloss;
  final String language;
  final bool readingOk;
  final bool meaningOk;
}

class _CaseResult {
  const _CaseResult({
    required this.testCase,
    required this.raw,
    required this.readingOk,
    required this.meaningOk,
    required this.note,
    required this.elapsedMs,
  });

  final _Case testCase;
  final String raw;
  final bool? readingOk;
  final bool? meaningOk;
  final String? note;
  final int elapsedMs;

  bool get readingPass => readingOk == testCase.readingOk;
  bool get meaningPass => meaningOk == testCase.meaningOk;

  @override
  String toString() =>
      '${testCase.kanji}: reading ${readingOk == testCase.readingOk ? 'PASS' : 'FAIL'} '
      '(${readingOk ?? '?'}), meaning ${meaningOk == testCase.meaningOk ? 'PASS' : 'FAIL'} '
      '(${meaningOk ?? '?'}), ${elapsedMs}ms';
}

class _DecoyResult {
  const _DecoyResult({
    required this.testCase,
    required this.raw,
    required this.json,
    required this.elapsedMs,
  });

  final _Case testCase;
  final String raw;
  final Map<String, Object?>? json;
  final int elapsedMs;

  bool get shapeOk {
    final value = json;
    if (value == null) return false;
    for (final key in ['meaning', 'reading', 'kanji']) {
      final options = value[key];
      if (options is! List || options.length != 3) return false;
      final text = options.map((option) => option.toString().trim()).toList();
      if (text.toSet().length != 3 || text.any((option) => option.isEmpty)) {
        return false;
      }
      if (key == 'meaning' && text.contains(testCase.gloss)) return false;
      if (key == 'reading' && text.contains(testCase.reading)) return false;
      if (key == 'kanji' && text.contains(testCase.kanji)) return false;
    }
    return true;
  }

  @override
  String toString() =>
      '${testCase.kanji}: shape ${shapeOk ? 'PASS' : 'FAIL'}, ${elapsedMs}ms';
}

class _EmbeddingCase {
  const _EmbeddingCase(this.kanji, this.gloss, this.candidates);

  final String kanji;
  final String gloss;
  final List<String> candidates;
}

class _EmbeddingResult {
  const _EmbeddingResult({
    required this.testCase,
    required this.scores,
    required this.elapsedMs,
  });

  final _EmbeddingCase testCase;
  final Map<String, double> scores;
  final int elapsedMs;

  String get ranking {
    final sorted = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted
        .map((entry) => '${entry.key}: ${entry.value.toStringAsFixed(3)}')
        .join('\n');
  }
}

class _ValidationTile extends StatelessWidget {
  const _ValidationTile({required this.result});

  final _CaseResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pass = result.readingPass && result.meaningPass;
    return Card(
      child: ExpansionTile(
        title: Text(
          '${result.testCase.kanji} — ${pass ? 'PASS' : 'FAIL'}',
          locale: const Locale('ja'),
        ),
        subtitle: Text(
          '${result.elapsedMs} ms · reading ${result.readingOk ?? '?'} '
          '(expected ${result.testCase.readingOk}) · '
          'meaning ${result.meaningOk ?? '?'} '
          '(expected ${result.testCase.meaningOk})',
          style: theme.textTheme.bodySmall,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (result.note != null) Text('Note: ${result.note}'),
                const SizedBox(height: 8),
                SelectableText(
                  result.raw,
                  style: theme.textTheme.bodySmall?.copyWith(
                    locale: const Locale('ja'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DecoyTile extends StatelessWidget {
  const _DecoyTile({required this.result});

  final _DecoyResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ExpansionTile(
        title: Text(
          '${result.testCase.kanji} — '
          '${result.shapeOk ? 'SHAPE PASS' : 'SHAPE FAIL'}',
          locale: const Locale('ja'),
        ),
        subtitle: Text('${result.elapsedMs} ms'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              result.raw,
              style: theme.textTheme.bodySmall?.copyWith(
                locale: const Locale('ja'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmbeddingTile extends StatelessWidget {
  const _EmbeddingTile({required this.result});

  final _EmbeddingResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ExpansionTile(
        title: Text(
          '${result.testCase.kanji} — ${result.testCase.gloss}',
          locale: const Locale('ja'),
        ),
        subtitle: Text('${result.elapsedMs} ms'),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              result.ranking,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

const _validationCases = [
  _Case('高校生', 'こうこうせい', 'siswa SMA', readingOk: true, meaningOk: true),
  _Case('高校生', 'こうこうせい', 'mahasiswa', readingOk: true, meaningOk: false),
  _Case('高校生', 'こうこせい', 'siswa SMA', readingOk: false, meaningOk: true),
  _Case('猫', 'ねこ', 'kucing', readingOk: true, meaningOk: true),
  _Case('猫', 'ねこ', 'anjing', readingOk: true, meaningOk: false),
  _Case('友達', 'ともだち', 'teman', readingOk: true, meaningOk: true),
  _Case('友達', 'ともだち', 'musuh', readingOk: true, meaningOk: false),
  _Case('ここ', 'ここ', 'di sini', readingOk: true, meaningOk: true),
  _Case('はし', 'はし', 'jembatan', readingOk: true, meaningOk: true),
  _Case('タピオカ', 'タピオカ', 'minuman boba', readingOk: true, meaningOk: true),
  _Case(
    '学校',
    'がっこう',
    'school',
    language: 'en',
    readingOk: true,
    meaningOk: true,
  ),
  _Case(
    '学校',
    'がっこう',
    'hospital',
    language: 'en',
    readingOk: true,
    meaningOk: false,
  ),
];

const _embeddingCases = [
  _EmbeddingCase('高校生', 'siswa SMA', [
    'siswa SMA',
    'mahasiswa',
    'siswa SMP',
    'sekolah menengah atas',
  ]),
  _EmbeddingCase('猫', 'kucing', ['kucing', 'anjing', 'burung', 'hewan']),
  _EmbeddingCase('友達', 'teman', ['teman', 'musuh', 'keluarga', 'guru']),
];
