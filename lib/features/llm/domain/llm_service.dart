import 'dart:convert';

import 'llm.dart';
import 'repositories.dart';

typedef LlmAdapterFactory = LlmClient Function(
  LlmProvider provider,
  String apiKey,
);

Future<void> _sleep(Duration duration) => Future<void>.delayed(duration);

/// Routes [LlmRequest]s across the user's providers: cache first, then the
/// per-task route, then provider priority. Auth, rate-limit and 5xx failures
/// fall through to the next provider, then the whole chain backs off; other
/// failures retry the same provider with backoff.
class LlmService implements LlmClient, LlmConnectionTester {
  LlmService({
    required this.repository,
    required this.keys,
    required this.adapterFor,
    DateTime Function()? clock,
    List<Duration>? retryDelays,
    Future<void> Function(Duration)? delay,
    this.onCapReached,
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

  /// Called when a cap stopped every provider that could serve a request.
  final Future<void> Function()? onCapReached;

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    final cacheKey = request.cacheKey;
    if (cacheKey != null) {
      final hit = await repository.cached(cacheKey);
      final text = hit == null ? null : _cachedText(hit, request.task);
      if (text != null) {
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

    LlmFailure? lastFailure;
    LlmProvider? capped;
    LlmProvider? needsConsent;
    for (var round = 0; ; round++) {
      LlmFailure? roundFailure;
      for (final provider in ordered) {
        final id = provider.id;
        if (id == null) continue;
        final apiKey = (await keys.read(id))?.trim();
        if (apiKey == null || apiKey.isEmpty) continue;
        if (!provider.aiConsented) {
          needsConsent ??= provider;
          continue;
        }

        final usage = _total(await repository.usageFor(id, since: dayStart));
        if (provider.isOverCap(usage)) {
          capped ??= provider;
          continue;
        }

        final model =
            request.model ??
            (route != null && route.providerId == id ? route.model : null) ??
            provider.model;
        final adapter = adapterFor(provider, apiKey);
        final effective = request.copyWith(model: model);

        for (var attempt = 0; ; attempt++) {
          try {
            final response = await adapter.complete(effective);
            await repository.recordUsage(
              providerId: id,
              task: request.task,
              usage: response.usage,
              at: _clock(),
            );
            if (cacheKey != null) {
              await repository.cache(
                cacheKey,
                jsonEncode({'task': request.task.name, 'text': response.text}),
              );
            }
            return response;
          } on LlmFailure catch (failure) {
            roundFailure = failure;
            if (failure.tryNextProvider) break;
            if (attempt >= _retryDelays.length) rethrow;
            await _delay(_retryDelays[attempt]);
          }
        }
      }

      lastFailure = roundFailure ?? lastFailure;
      if (roundFailure == null || !roundFailure.tryNextProvider) break;
      if (round >= _retryDelays.length) break;
      await _delay(_retryDelays[round]);
    }

    if (lastFailure == null && needsConsent != null) {
      throw LlmFailure(
        LlmFailureKind.consentRequired,
        'AI consent is required for ${needsConsent.label}.',
        providerId: needsConsent.id,
      );
    }
    if (capped != null) {
      await onCapReached?.call();
      if (lastFailure == null) {
        throw LlmFailure(
          LlmFailureKind.capped,
          'Daily limit reached for ${capped.label}. Jobs are paused until '
          'tomorrow.',
        );
      }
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
        maxTokens: 16,
      ),
    );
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
