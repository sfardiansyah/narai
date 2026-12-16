import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/ruri/embedding_math.dart';
import '../data/ruri/ruri_assets.dart';
import '../data/ruri/ruri_embedder.dart';

/// Fixed list of common words whose nearest neighbours a human judges.
const _sampleWords = [
  '犬',
  '猫',
  '食べる',
  '飲む',
  '大きい',
  '小さい',
  '学校',
  '先生',
  '走る',
  '泳ぐ',
];

/// Candidate Pool for the spike, grouped by rough semantic domain so noise is
/// visible. The real pool ships precomputed vectors.
const _candidateWords = [
  '犬',
  '猫',
  '鳥',
  '魚',
  '馬',
  '牛',
  '豚',
  '羊',
  '兎',
  '狐',
  '狼',
  '熊',
  '食べる',
  '飲む',
  '料理',
  '水',
  '火',
  '走る',
  '歩く',
  '泳ぐ',
  '飛ぶ',
  '寝る',
  '大きい',
  '小さい',
  '広い',
  '狭い',
  '高い',
  '安い',
  '新しい',
  '古い',
  '暑い',
  '寒い',
  '本',
  '読む',
  '書く',
  '学校',
  '先生',
  '学生',
  '友達',
  '家族',
];

class EmbeddingSpikeScreen extends StatefulWidget {
  const EmbeddingSpikeScreen({super.key});

  @override
  State<EmbeddingSpikeScreen> createState() => _EmbeddingSpikeScreenState();
}

class _SpikeResult {
  const _SpikeResult({
    required this.downloadMs,
    required this.loadMs,
    required this.dimension,
    required this.modelBytes,
    required this.tokenizerBytes,
    required this.rssBeforeBytes,
    required this.rssAfterBytes,
    required this.rssPeakBytes,
    required this.latenciesMs,
    required this.rankings,
  });

  final int downloadMs;
  final int loadMs;
  final int dimension;
  final int modelBytes;
  final int tokenizerBytes;
  final int? rssBeforeBytes;
  final int? rssAfterBytes;
  final int? rssPeakBytes;
  final List<int> latenciesMs;
  final Map<String, List<RankedCandidate>> rankings;
}

class _EmbeddingSpikeScreenState extends State<EmbeddingSpikeScreen> {
  bool _running = false;
  double _downloadProgress = 0;
  String _phase = 'Idle';
  String? _error;
  _SpikeResult? _result;

  Future<void> _run() async {
    setState(() {
      _running = true;
      _error = null;
      _result = null;
      _downloadProgress = 0;
      _phase = 'Downloading model and tokenizer';
    });

    RuriEmbedder? embedder;
    try {
      final downloadWatch = Stopwatch()..start();
      final assets = await RuriAssets().ensure(
        onProgress: (progress) {
          if (!mounted || (progress - _downloadProgress).abs() < 0.005) return;
          setState(() => _downloadProgress = progress);
        },
      );
      final downloadMs = downloadWatch.elapsedMilliseconds;
      final modelBytes = File(assets.modelPath).lengthSync();
      final tokenizerBytes = File(assets.tokenizerPath).lengthSync();

      if (!mounted) return;
      setState(() => _phase = 'Loading model and tokenizer');
      final rssBeforeBytes = _residentBytes();
      final loadWatch = Stopwatch()..start();
      embedder = await RuriEmbedder.load(
        modelPath: assets.modelPath,
        tokenizerPath: assets.tokenizerPath,
      );
      final loadMs = loadWatch.elapsedMilliseconds;
      final rssAfterBytes = _residentBytes();

      if (!mounted) return;
      setState(
        () => _phase =
            'Embedding ${_candidateWords.length + _sampleWords.length} words',
      );
      final vectors = <String, List<double>>{};
      final latenciesMs = <int>[];
      var rssPeakBytes = rssAfterBytes;
      for (final word in {..._candidateWords, ..._sampleWords}) {
        final watch = Stopwatch()..start();
        vectors[word] = await embedder.embed(word);
        latenciesMs.add(watch.elapsedMilliseconds);
        final rss = _residentBytes();
        if (rss != null && (rssPeakBytes == null || rss > rssPeakBytes)) {
          rssPeakBytes = rss;
        }
      }

      final rankings = <String, List<RankedCandidate>>{};
      for (final word in _sampleWords) {
        final watch = Stopwatch()..start();
        final query = await embedder.embed(word, prefix: RuriPrefix.query);
        latenciesMs.add(watch.elapsedMilliseconds);
        rankings[word] = rankCandidates(query, vectors, exclude: word);
      }

      final result = _SpikeResult(
        downloadMs: downloadMs,
        loadMs: loadMs,
        dimension: vectors.values.first.length,
        modelBytes: modelBytes,
        tokenizerBytes: tokenizerBytes,
        rssBeforeBytes: rssBeforeBytes,
        rssAfterBytes: rssAfterBytes,
        rssPeakBytes: rssPeakBytes,
        latenciesMs: latenciesMs,
        rankings: rankings,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _phase = 'Done';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    } finally {
      await embedder?.dispose();
      if (mounted) setState(() => _running = false);
    }
  }

  int? _residentBytes() {
    try {
      final status = File('/proc/self/status').readAsStringSync();
      final match = RegExp(
        r'^VmRSS:\s+(\d+) kB$',
        multiLine: true,
      ).firstMatch(status);
      return match == null ? null : int.parse(match.group(1)!) * 1024;
    } on FileSystemException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Ruri embedding spike')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Risk gate: if the tokenizer cannot run here or these neighbours '
              'are noise, the gloss and kanji Decoy strategy needs re-planning.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _running ? null : _run,
              child: Text(_result == null ? 'Run spike' : 'Run again'),
            ),
            if (_running) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: _downloadProgress == 0 ? null : _downloadProgress,
              ),
              const SizedBox(height: 8),
              Text('$_phase (${(_downloadProgress * 100).round()}%)'),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            if (_result != null) ..._resultWidgets(theme, _result!),
          ],
        ),
      ),
    );
  }

  List<Widget> _resultWidgets(ThemeData theme, _SpikeResult result) {
    final latencies = result.latenciesMs;
    final average = latencies.isEmpty
        ? 0
        : latencies.reduce((a, b) => a + b) ~/ latencies.length;
    final fastest = latencies.reduce((a, b) => a < b ? a : b);
    final slowest = latencies.reduce((a, b) => a > b ? a : b);
    final rssDelta =
        result.rssBeforeBytes != null && result.rssAfterBytes != null
        ? result.rssAfterBytes! - result.rssBeforeBytes!
        : null;

    return [
      const SizedBox(height: 24),
      Text('Metrics', style: theme.textTheme.titleLarge),
      const SizedBox(height: 8),
      _metric('Vector dimension', '${result.dimension} (ticket says 768)'),
      _metric('Model', _megabytes(result.modelBytes)),
      _metric('Tokenizer', _megabytes(result.tokenizerBytes)),
      _metric('Download', '${result.downloadMs} ms'),
      _metric('Load (tokenizer + session)', '${result.loadMs} ms'),
      _metric('Resident memory before load', _megabytes(result.rssBeforeBytes)),
      _metric('Resident memory after load', _megabytes(result.rssAfterBytes)),
      _metric('Resident memory peak', _megabytes(result.rssPeakBytes)),
      _metric(
        'Resident memory delta',
        rssDelta == null ? 'n/a' : '+${_megabytes(rssDelta)}',
      ),
      _metric(
        'Embedding latency (${latencies.length} calls)',
        'avg $average ms, $fastest–$slowest ms',
      ),
      const SizedBox(height: 24),
      Text('Nearest neighbours', style: theme.textTheme.titleLarge),
      const SizedBox(height: 8),
      for (final entry in result.rankings.entries) ...[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.key,
                  locale: const Locale('ja'),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                for (var i = 0; i < entry.value.length; i++)
                  Text(
                    '${i + 1}. ${entry.value[i].word}  '
                    '${entry.value[i].score.toStringAsFixed(3)}',
                    locale: const Locale('ja'),
                    style: theme.textTheme.bodyMedium,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    ];
  }

  Widget _metric(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        Text(value, textAlign: TextAlign.end),
      ],
    ),
  );

  String _megabytes(int? bytes) =>
      bytes == null ? 'n/a' : '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
}
