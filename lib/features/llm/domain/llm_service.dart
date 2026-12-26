import 'dart:convert';
import 'dart:math';

import 'enrich.dart';
import 'llm.dart';
import 'repositories.dart';

typedef LlmAdapterFactory = LlmClient Function(
  LlmProvider provider,
  String apiKey,
);

Future<void> _sleep(Duration duration) => Future<void>.delayed(duration);

/// Routes [LlmRequest]s across the user's providers: cache first, then the
/// per-task route, then provider priority. Transient failures retry the same
/// provider with bounded backoff, then try the next eligible provider.
/// Rate-limit and 5xx failures fall through immediately and the whole chain
/// backs off; permanent setup failures are not retried on the same provider.
class LlmService implements LlmClient, LlmConnectionTester {
  LlmService({
    required this.repository,
    required this.keys,
    required this.adapterFor,
    DateTime Function()? clock,
    List<Duration>? retryDelays,
    Future<void> Function(Duration)? delay,
  }) : _clock = clock ?? DateTime.now,
       _retryDelays =
           retryDelays ??
           const [Duration(milliseconds: 400), Duration(seconds: 2)],
       _delay = delay ?? _sleep;

  final LlmRepository repository;
  final LlmKeyStore keys;
  final LlmAdapterFactory adapterFor;
  final DateTime Function() _clock;
  final List<Duration> _retryDelays;
  final Future<void> Function(Duration) _delay;

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    final cacheKey = request.cacheKey;
    if (cacheKey != null && !request.refresh) {
      final hit = await repository.cached(cacheKey);
      final text = hit == null ? null : _cachedText(hit, request.task);
      if (text != null && _usable(request.task, text)) {
        return LlmResponse(text: text, model: 'cache', cached: true);
      }
    }

    final providers = [...await repository.providers()]
      ..sort((a, b) {
        final byPriority = a.priority.compareTo(b.priority);
        return byPriority != 0 ? byPriority : (a.id ?? 0).compareTo(b.id ?? 0);
      });
    final enabled = providers.where((provider) => provider.enabled).toList();
    if (enabled.isEmpty) {
      throw const LlmFailure(
        LlmFailureKind.noProvider,
        'No LLM provider is configured.',
      );
    }

    final route = (await repository.routes())
        .where((route) => route.task == request.task)
        .firstOrNull;
    final ordered = _routeFirst(enabled, route?.providerId);
    final dayStart = startOfLocalDay(_clock());
    final stopped = <int>{};

    LlmFailure? lastFailure;
    LlmProvider? capped;
    LlmProvider? needsConsent;
    for (var round = 0; ; round++) {
      LlmFailure? roundFailure;
      var retryChain = false;
      for (final provider in ordered) {
        final id = provider.id;
        if (id == null || stopped.contains(id)) continue;

        for (var attempt = 0; ; attempt++) {
          final current = (await repository.providers())
              .where((candidate) => candidate.id == id)
              .firstOrNull;
          if (current == null || !current.enabled) {
            stopped.add(id);
            break;
          }
          final apiKey = (await keys.read(id))?.trim();
          if (apiKey == null || apiKey.isEmpty) {
            stopped.add(id);
            break;
          }
          if (!current.aiConsented) {
            needsConsent ??= current;
            stopped.add(id);
            break;
          }
          final usage = _total(await repository.usageFor(id, since: dayStart));
          if (current.isOverCap(usage)) {
            capped ??= current;
            stopped.add(id);
            break;
          }

          final model =
              request.model ??
              (route != null && route.providerId == id ? route.model : null) ??
              current.model;
          final adapter = adapterFor(current, apiKey);
          final effective = request.copyWith(
            model: model,
            maxTokens: min(request.maxTokens, current.type.maxOutputTokens),
          );

          try {
            final response = await adapter.complete(effective);
            await repository.recordUsage(
              providerId: id,
              task: request.task,
              usage: response.usage,
              at: _clock(),
            );
            final text = request.json
                ? _withoutCodeBlock(response.text)
                : response.text;
            _validate(request.task, text);
            if (cacheKey != null) {
              await repository.cache(
                cacheKey,
                jsonEncode({'task': request.task.name, 'text': text}),
              );
            }
            return LlmResponse(
              text: text,
              model: response.model,
              usage: response.usage,
            );
          } on LlmFailure catch (failure) {
            roundFailure = failure;
            if (failure.usage.total > 0) {
              await repository.recordUsage(
                providerId: id,
                task: request.task,
                usage: failure.usage,
                at: _clock(),
              );
            }
            if (_retriesSameProvider(failure.kind) &&
                attempt < _retryDelays.length) {
              await _delay(_retryDelays[attempt]);
              continue;
            }
            if (_permanentFailure(failure.kind)) stopped.add(id);
            if (_retriesChain(failure.kind)) retryChain = true;
            break;
          }
        }
      }

      lastFailure = roundFailure ?? lastFailure;
      if (!retryChain || round >= _retryDelays.length) break;
      await _delay(_retryDelays[round]);
    }

    if (lastFailure == null && needsConsent != null) {
      throw LlmFailure(
        LlmFailureKind.consentRequired,
        'AI consent is required for ${needsConsent.label}.',
        providerId: needsConsent.id,
      );
    }
    if (capped != null && lastFailure == null) {
      throw LlmFailure(
        LlmFailureKind.capped,
        'Daily limit reached for ${capped.label}. AI requests can resume '
        'tomorrow.',
      );
    }
    throw lastFailure ??
        const LlmFailure(
          LlmFailureKind.noProvider,
          'No provider with an API key is available.',
        );
  }

  @override
  Future<LlmResponse> test(LlmProvider provider, String apiKey) {
    final adapter = adapterFor(provider, apiKey);
    return adapter.complete(
      const LlmRequest(
        task: LlmTask.verify,
        prompt: 'Reply with OK.',
        // Models that think by default spend part of this before answering.
        maxTokens: 1024,
      ),
    );
  }

  static bool _retriesSameProvider(LlmFailureKind kind) =>
      kind == LlmFailureKind.network || kind == LlmFailureKind.invalidResponse;

  static bool _retriesChain(LlmFailureKind kind) =>
      kind == LlmFailureKind.rateLimit || kind == LlmFailureKind.server;

  static bool _permanentFailure(LlmFailureKind kind) =>
      kind == LlmFailureKind.auth || kind == LlmFailureKind.invalidRequest;

  static bool _usable(LlmTask task, String text) {
    try {
      _validate(task, text);
      return true;
    } on LlmFailure {
      return false;
    }
  }

  static final _codeBlock = RegExp(
    r'^\s*```\w*\s*(.*?)\s*```\s*$',
    dotAll: true,
  );

  /// Some models wrap JSON in a Markdown code block although told not to.
  static String _withoutCodeBlock(String text) =>
      _codeBlock.firstMatch(text)?.group(1) ?? text;

  static void _validate(LlmTask task, String text) {
    if (task == LlmTask.enrich) EnrichEntry.parse(text);
  }

  static List<LlmProvider> _routeFirst(
    List<LlmProvider> providers,
    int? providerId,
  ) {
    if (providerId == null) return providers;
    final routed = providers.where((provider) => provider.id == providerId);
    if (routed.isEmpty) return providers;
    return [
      ...routed,
      ...providers.where((provider) => provider.id != providerId),
    ];
  }

  /// The cache table holds one payload per word, so only the task that wrote
  /// it may read it. Foreign or older payloads are a miss.
  static String? _cachedText(String payload, LlmTask task) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map &&
          decoded['task'] == task.name &&
          decoded['text'] is String) {
        return decoded['text'] as String;
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  static LlmTokenUsage _total(List<LlmTaskUsage> usage) =>
      usage.fold(LlmTokenUsage.zero, (sum, row) => sum + row.usage);
}
