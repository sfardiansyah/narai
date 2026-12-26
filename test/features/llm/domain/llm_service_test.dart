import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/llm/domain/enrich.dart';
import 'package:narai/features/llm/domain/llm.dart';
import 'package:narai/features/llm/domain/llm_service.dart';
import 'package:narai/features/llm/domain/repositories.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';

class _FakeRepository implements LlmRepository {
  _FakeRepository({
    this.providerList = const [],
    this.routeList = const [],
    this.usage = const {},
  });

  List<LlmProvider> providerList;
  List<LlmRoute> routeList;
  Map<int, List<LlmTaskUsage>> usage;
  final Map<LlmCacheKey, String> cacheMap = {};
  final List<({int providerId, LlmTask task, LlmTokenUsage usage})> recorded =
      [];
  DateTime? lastSince;

  @override
  Future<List<LlmProvider>> providers() async => providerList;

  @override
  Future<LlmProvider> saveProvider(LlmProvider provider) async => provider;

  @override
  Future<void> deleteProvider(int id) async {}

  @override
  Future<void> setConsent(int providerId, bool granted) async {
    providerList = [
      for (final provider in providerList)
        provider.id == providerId
            ? provider.copyWith(aiConsented: granted)
            : provider,
    ];
  }

  @override
  Future<List<LlmRoute>> routes() async => routeList;

  @override
  Future<void> saveRoute(LlmRoute route) async {}

  @override
  Future<void> clearRoute(LlmTask task) async {}

  @override
  Future<void> recordUsage({
    required int providerId,
    required LlmTask task,
    required LlmTokenUsage usage,
    required DateTime at,
  }) async {
    recorded.add((providerId: providerId, task: task, usage: usage));
    this.usage = {
      ...this.usage,
      providerId: [
        ...(this.usage[providerId] ?? const []),
        LlmTaskUsage(task: task, usage: usage),
      ],
    };
  }

  @override
  Future<List<LlmTaskUsage>> usageFor(
    int providerId, {
    required DateTime since,
  }) async {
    lastSince = since;
    return usage[providerId] ?? const [];
  }

  @override
  Future<String?> cached(LlmCacheKey key) async => cacheMap[key];

  @override
  Future<void> cache(LlmCacheKey key, String payload) async {
    cacheMap[key] = payload;
  }
}

class _FakeKeys implements LlmKeyStore {
  _FakeKeys(this.values);

  final Map<int, String> values;
  final List<int> deleted = [];

  @override
  Future<String?> read(int providerId) async => values[providerId];

  @override
  Future<void> write(int providerId, String apiKey) async {
    values[providerId] = apiKey;
  }

  @override
  Future<void> delete(int providerId) async {
    deleted.add(providerId);
    values.remove(providerId);
  }
}

class _FakeAdapter implements LlmClient {
  _FakeAdapter(this.onComplete);

  final Future<LlmResponse> Function(LlmRequest request) onComplete;
  final List<LlmRequest> requests = [];

  @override
  Future<LlmResponse> complete(LlmRequest request) {
    requests.add(request);
    return onComplete(request);
  }
}

LlmProvider _provider(
  int id, {
  int priority = 0,
  int? tokenCap,
  double? costCap,
  bool consented = true,
}) => LlmProvider(
  id: id,
  type: LlmProviderType.deepseek,
  label: 'Provider $id',
  defaultModel: 'model-$id',
  priority: priority,
  dailyTokenCap: tokenCap,
  dailyCostCap: costCap,
  aiConsented: consented,
);

const _response = LlmResponse(
  text: '{"decoys":["犬","鳥","魚"]}',
  model: 'model-2',
  usage: LlmTokenUsage(input: 100, cached: 20, output: 30),
);

const _enrichResponse = LlmResponse(
  text: '{"gloss":"kucing"}',
  model: 'model-1',
  usage: LlmTokenUsage(input: 50, output: 10),
);

void main() {
  const cacheKey = LlmCacheKey(word: '猫', reading: 'ねこ', lang: 'id');

  _FakeRepository repository({
    List<LlmProvider>? providers,
    List<LlmRoute>? routes,
    Map<int, List<LlmTaskUsage>>? usage,
  }) => _FakeRepository(
    providerList: providers ?? [_provider(1), _provider(2, priority: 1)],
    routeList: routes ?? const [],
    usage: usage ?? const {},
  );

  LlmService service(
    _FakeRepository repository,
    Map<int, LlmClient> adapters, {
    Map<int, String>? keys,
    List<Duration> retryDelays = const [],
    Future<void> Function(Duration)? delay,
  }) => LlmService(
    repository: repository,
    keys: _FakeKeys(keys ?? {1: 'key-1', 2: 'key-2'}),
    adapterFor: (provider, apiKey) => adapters[provider.id]!,
    clock: () => DateTime(2026, 12, 12, 10),
    retryDelays: retryDelays,
    delay: delay,
  );

  const request = LlmRequest(
    task: LlmTask.decoys,
    prompt: 'Word: 猫',
    cacheKey: cacheKey,
  );

  test('the output cap never exceeds what the provider allows', () async {
    for (final type in LlmProviderType.values) {
      final adapter = _FakeAdapter((_) async => _response);
      final provider = LlmProvider(
        id: 1,
        type: type,
        label: type.name,
        defaultModel: 'model',
        aiConsented: true,
      );
      await service(repository(providers: [provider]), {1: adapter}).complete(
        const LlmRequest(task: LlmTask.decoys, prompt: 'x', maxTokens: 1000000),
      );
      expect(adapter.requests.single.maxTokens, type.maxOutputTokens);
    }
  });

  for (final kind in [
    LlmFailureKind.auth,
    LlmFailureKind.rateLimit,
    LlmFailureKind.server,
  ]) {
    test('${kind.name} falls through to the next provider', () async {
      final first = _FakeAdapter((_) async => throw LlmFailure(kind, 'nope'));
      final second = _FakeAdapter((_) async => _response);
      final repo = repository();

      final response = await service(repo, {
        1: first,
        2: second,
      }).complete(request);

      expect(first.requests, hasLength(1));
      expect(second.requests, hasLength(1));
      expect(response.text, _response.text);
      expect(repo.recorded.single.providerId, 2);
      expect(repo.recorded.single.task, LlmTask.decoys);
      expect(repo.recorded.single.usage.output, 30);
    });
  }

  test(
    'a chain of fallthrough failures backs off and retries the chain',
    () async {
      final first = _FakeAdapter(
        (_) async => throw const LlmFailure(LlmFailureKind.rateLimit, 'slow'),
      );
      final second = _FakeAdapter(
        (_) async => throw const LlmFailure(LlmFailureKind.server, 'down'),
      );
      final delays = <Duration>[];

      await expectLater(
        service(
          repository(),
          {1: first, 2: second},
          retryDelays: const [Duration(milliseconds: 5)],
          delay: (duration) async => delays.add(duration),
        ).complete(request),
        throwsA(
          isA<LlmFailure>().having(
            (failure) => failure.kind,
            'kind',
            LlmFailureKind.server,
          ),
        ),
      );

      expect(first.requests, hasLength(2));
      expect(second.requests, hasLength(2));
      expect(delays, [const Duration(milliseconds: 5)]);
    },
  );

  test('other failures retry the same provider with backoff', () async {
    var attempts = 0;
    final first = _FakeAdapter((_) async {
      attempts++;
      if (attempts == 1) {
        throw const LlmFailure(LlmFailureKind.network, 'offline');
      }
      return _response;
    });
    final second = _FakeAdapter((_) async => _response);
    final delays = <Duration>[];

    final response = await service(
      repository(),
      {1: first, 2: second},
      retryDelays: const [Duration(milliseconds: 5)],
      delay: (duration) async => delays.add(duration),
    ).complete(request);

    expect(attempts, 2);
    expect(second.requests, isEmpty);
    expect(delays, [const Duration(milliseconds: 5)]);
    expect(response.text, _response.text);
  });

  test(
    'a transient failure retries the provider then falls back to the next',
    () async {
      final first = _FakeAdapter(
        (_) async => throw const LlmFailure(LlmFailureKind.network, 'offline'),
      );
      final second = _FakeAdapter((_) async => _response);

      final response = await service(
        repository(),
        {1: first, 2: second},
        retryDelays: const [Duration.zero],
      ).complete(request);

      expect(first.requests, hasLength(2));
      expect(second.requests, hasLength(1));
      expect(response.text, _response.text);
    },
  );

  test('transient failures on every provider are bounded', () async {
    final first = _FakeAdapter(
      (_) async => throw const LlmFailure(LlmFailureKind.network, 'offline'),
    );
    final second = _FakeAdapter(
      (_) async => throw const LlmFailure(LlmFailureKind.network, 'offline'),
    );

    await expectLater(
      service(
        repository(),
        {1: first, 2: second},
        retryDelays: const [Duration.zero],
      ).complete(request),
      throwsA(
        isA<LlmFailure>().having(
          (failure) => failure.kind,
          'kind',
          LlmFailureKind.network,
        ),
      ),
    );
    expect(first.requests, hasLength(2));
    expect(second.requests, hasLength(2));
  });

  test('permanent setup failures try each provider once', () async {
    final first = _FakeAdapter(
      (_) async => throw const LlmFailure(LlmFailureKind.auth, 'bad key'),
    );
    final second = _FakeAdapter(
      (_) async =>
          throw const LlmFailure(LlmFailureKind.invalidRequest, 'bad model'),
    );

    await expectLater(
      service(
        repository(),
        {1: first, 2: second},
        retryDelays: const [Duration.zero],
      ).complete(request),
      throwsA(
        isA<LlmFailure>().having(
          (failure) => failure.kind,
          'kind',
          LlmFailureKind.invalidRequest,
        ),
      ),
    );
    expect(first.requests, hasLength(1));
    expect(second.requests, hasLength(1));
  });

  test('consent revoked before a fallback stops the call', () async {
    final repo = repository();
    final first = _FakeAdapter(
      (_) async => throw const LlmFailure(LlmFailureKind.network, 'offline'),
    );
    final second = _FakeAdapter((_) async => _response);

    await expectLater(
      service(
        repo,
        {1: first, 2: second},
        retryDelays: const [Duration.zero],
        delay: (_) => repo.setConsent(2, false),
      ).complete(request),
      throwsA(
        isA<LlmFailure>().having(
          (failure) => failure.kind,
          'kind',
          LlmFailureKind.network,
        ),
      ),
    );
    expect(first.requests, hasLength(2));
    expect(second.requests, isEmpty);
  });

  test('the spending cap is rechecked before retrying a bad reply', () async {
    final repo = repository(providers: [_provider(1, tokenCap: 10)]);
    final adapter = _FakeAdapter(
      (_) async => const LlmResponse(
        text: 'not json',
        model: 'model-1',
        usage: LlmTokenUsage(input: 10),
      ),
    );

    await expectLater(
      EnrichEntry(
        service(repo, {1: adapter}, retryDelays: const [Duration.zero]),
      ).call(word: '猫', reading: 'ねこ', language: GlossLanguage.id),
      throwsA(isA<LlmFailure>()),
    );
    expect(adapter.requests, hasLength(1));
    expect(repo.recorded, hasLength(1));
  });

  test('a permanent failure is not retried in later chain rounds', () async {
    final first = _FakeAdapter(
      (_) async => throw const LlmFailure(LlmFailureKind.auth, 'bad key'),
    );
    final second = _FakeAdapter(
      (_) async => throw const LlmFailure(LlmFailureKind.server, 'down'),
    );

    await expectLater(
      service(
        repository(),
        {1: first, 2: second},
        retryDelays: const [Duration.zero],
      ).complete(request),
      throwsA(
        isA<LlmFailure>().having(
          (failure) => failure.kind,
          'kind',
          LlmFailureKind.server,
        ),
      ),
    );
    expect(first.requests, hasLength(1));
    expect(second.requests, hasLength(2));
  });

  test(
    'a transient failure retries when another provider is permanent',
    () async {
      var serverAttempts = 0;
      final first = _FakeAdapter((_) async {
        if (++serverAttempts == 1) {
          throw const LlmFailure(LlmFailureKind.server, 'down');
        }
        return _response;
      });
      final second = _FakeAdapter(
        (_) async => throw const LlmFailure(LlmFailureKind.auth, 'bad key'),
      );

      final response = await service(
        repository(),
        {1: first, 2: second},
        retryDelays: const [Duration.zero],
      ).complete(request);

      expect(first.requests, hasLength(2));
      expect(second.requests, hasLength(1));
      expect(response.text, _response.text);
    },
  );

  test('a refresh ignores the cached reply and replaces it', () async {
    final repo = repository()
      ..cacheMap[cacheKey] = jsonEncode({
        'task': LlmTask.enrich.name,
        'text': '{"gloss":"lama"}',
      });
    final adapter = _FakeAdapter((_) async => _enrichResponse);

    final result = await EnrichEntry(service(repo, {1: adapter})).call(
      word: '猫',
      reading: 'ねこ',
      language: GlossLanguage.id,
      currentGloss: 'lama',
    );

    expect(result.gloss, 'kucing');
    expect(adapter.requests, hasLength(1));
    final stored = jsonDecode(repo.cacheMap[cacheKey]!) as Map;
    expect(stored['text'], _enrichResponse.text);
  });

  test('a malformed enrichment cache entry is ignored and replaced', () async {
    final repo = repository()
      ..cacheMap[cacheKey] = jsonEncode({
        'task': LlmTask.enrich.name,
        'text': 'not json',
      });
    final adapter = _FakeAdapter((_) async => _enrichResponse);

    final result = await EnrichEntry(service(repo, {1: adapter}))
        .call(word: '猫', reading: 'ねこ', language: GlossLanguage.id);

    expect(result.gloss, 'kucing');
    expect(adapter.requests, hasLength(1));
    final stored = jsonDecode(repo.cacheMap[cacheKey]!) as Map;
    expect(stored['text'], _enrichResponse.text);
    expect(repo.recorded.single.task, LlmTask.enrich);
  });

  test(
    'a malformed live enrichment reply is retried without caching it',
    () async {
      var attempts = 0;
      final first = _FakeAdapter((_) async {
        attempts++;
        return attempts == 1
            ? const LlmResponse(
                text: 'not json',
                model: 'model-1',
                usage: LlmTokenUsage(input: 40, output: 5),
              )
            : _enrichResponse;
      });
      final repo = repository();
      final delays = <Duration>[];

      final result = await EnrichEntry(
        service(
          repo,
          {1: first},
          retryDelays: const [Duration(milliseconds: 5)],
          delay: (duration) async => delays.add(duration),
        ),
      ).call(word: '猫', reading: 'ねこ', language: GlossLanguage.id);

      expect(result.gloss, 'kucing');
      expect(attempts, 2);
      expect(delays, [const Duration(milliseconds: 5)]);
      expect(repo.recorded, hasLength(2));
      expect(repo.recorded.first.usage.input, 40);
      final stored = jsonDecode(repo.cacheMap[cacheKey]!) as Map;
      expect(stored['text'], _enrichResponse.text);
    },
  );

  test('an unusable enrichment reply is never cached', () async {
    final repo = repository(providers: [_provider(1)]);
    final adapter = _FakeAdapter(
      (_) async => const LlmResponse(
        text: '{"gloss":""}',
        model: 'model-1',
        usage: LlmTokenUsage(input: 30, output: 5),
      ),
    );

    await expectLater(
      EnrichEntry(
        service(repo, {1: adapter}, retryDelays: const [Duration.zero]),
      ).call(word: '猫', reading: 'ねこ', language: GlossLanguage.id),
      throwsA(
        isA<LlmFailure>().having(
          (failure) => failure.kind,
          'kind',
          LlmFailureKind.invalidResponse,
        ),
      ),
    );
    expect(repo.cacheMap, isEmpty);
    expect(repo.recorded, hasLength(2));
  });

  test('JSON inside a code block is unwrapped, used and cached', () async {
    for (final (open, close) in const [
      ('```json\n', '\n```'),
      ('```\n', '\n```\n'),
      ('', ''),
    ]) {
      final store = repository(providers: [_provider(1)]);
      final adapter = _FakeAdapter(
        (_) async => LlmResponse(
          text: '$open${_enrichResponse.text}$close',
          model: 'fake',
        ),
      );
      const request = LlmRequest(
        task: LlmTask.enrich,
        prompt: '{}',
        json: true,
        cacheKey: LlmCacheKey(word: '猫', reading: 'ねこ', lang: 'id'),
      );
      final llm = service(store, {1: adapter});

      expect((await llm.complete(request)).text, _enrichResponse.text);
      expect((await llm.complete(request)).cached, isTrue);
      expect(adapter.requests, hasLength(1));
    }
  });

  test('a malformed enrichment reply falls back to another provider', () async {
    final first = _FakeAdapter(
      (_) async => const LlmResponse(
        text: 'not json',
        model: 'model-1',
        usage: LlmTokenUsage(input: 40, output: 5),
      ),
    );
    final second = _FakeAdapter((_) async => _enrichResponse);
    final repo = repository();

    final result = await EnrichEntry(
      service(repo, {1: first, 2: second}, retryDelays: const [Duration.zero]),
    ).call(word: '猫', reading: 'ねこ', language: GlossLanguage.id);

    expect(result.gloss, 'kucing');
    expect(first.requests, hasLength(2));
    expect(second.requests, hasLength(1));
    expect(repo.recorded.map((usage) => usage.providerId), [1, 1, 2]);
    final stored = jsonDecode(repo.cacheMap[cacheKey]!) as Map;
    expect(stored['text'], _enrichResponse.text);
  });

  test('a cached result is reused without calling a provider', () async {
    final repo = repository()
      ..cacheMap[cacheKey] = jsonEncode({
        'task': LlmTask.decoys.name,
        'text': '{"cached":true}',
      });

    final response = await service(repo, {}).complete(request);

    expect(response.text, '{"cached":true}');
    expect(response.cached, isTrue);
    expect(repo.recorded, isEmpty);
  });

  test('a cached result for another task is a miss', () async {
    final repo = repository()
      ..cacheMap[cacheKey] = jsonEncode({
        'task': LlmTask.enrich.name,
        'text': '{"wrong":true}',
      });
    final adapter = _FakeAdapter((_) async => _response);

    final response = await service(repo, {
      1: adapter,
      2: adapter,
    }).complete(request);

    expect(adapter.requests, hasLength(1));
    expect(response.text, _response.text);
  });

  test('a successful result is written to the cache for its task', () async {
    final repo = repository();
    final adapter = _FakeAdapter((_) async => _response);

    await service(repo, {1: adapter, 2: adapter}).complete(request);

    final stored = jsonDecode(repo.cacheMap[cacheKey]!) as Map;
    expect(stored['task'], LlmTask.decoys.name);
    expect(stored['text'], _response.text);
  });

  test('a provider over its daily token cap is skipped', () async {
    final first = _FakeAdapter((_) async => _response);
    final second = _FakeAdapter((_) async => _response);
    final repo = repository(
      providers: [_provider(1, tokenCap: 100), _provider(2, priority: 1)],
      usage: {
        1: const [
          LlmTaskUsage(
            task: LlmTask.decoys,
            usage: LlmTokenUsage(input: 90, output: 20),
          ),
        ],
      },
    );

    final response = await service(repo, {
      1: first,
      2: second,
    }).complete(request);

    expect(first.requests, isEmpty);
    expect(second.requests, hasLength(1));
    expect(response.text, _response.text);
    expect(repo.lastSince, DateTime(2026, 12, 12));
  });

  test('all providers at their daily cap raise a cap failure', () async {
    final repo = repository(
      providers: [_provider(1, tokenCap: 10), _provider(2, costCap: 0.0001)],
      usage: {
        1: const [
          LlmTaskUsage(task: LlmTask.decoys, usage: LlmTokenUsage(input: 10)),
        ],
        2: const [
          LlmTaskUsage(
            task: LlmTask.decoys,
            usage: LlmTokenUsage(input: 1000, output: 1000),
          ),
        ],
      },
    );

    await expectLater(
      service(repo, {}).complete(request),
      throwsA(
        isA<LlmFailure>()
            .having((failure) => failure.kind, 'kind', LlmFailureKind.capped)
            .having(
              (failure) => failure.message,
              'message',
              contains('Provider 1'),
            ),
      ),
    );
  });

  test('a verify route picks its provider and cheaper model first', () async {
    final first = _FakeAdapter((_) async => _response);
    final second = _FakeAdapter((_) async => _response);
    final repo = repository(
      routes: const [
        LlmRoute(task: LlmTask.verify, providerId: 2, model: 'cheap-model'),
      ],
    );

    await service(repo, {
      1: first,
      2: second,
    }).complete(const LlmRequest(task: LlmTask.verify, prompt: 'check'));

    expect(first.requests, isEmpty);
    expect(second.requests.single.model, 'cheap-model');
  });

  test('a request model overrides the route model', () async {
    final adapter = _FakeAdapter((_) async => _response);
    final repo = repository(
      routes: const [
        LlmRoute(task: LlmTask.verify, providerId: 1, model: 'route-model'),
      ],
    );

    await service(repo, {1: adapter}).complete(
      const LlmRequest(
        task: LlmTask.verify,
        prompt: 'check',
        model: 'explicit-model',
      ),
    );

    expect(adapter.requests.single.model, 'explicit-model');
  });

  test('a provider without consent is not called', () async {
    final adapter = _FakeAdapter((_) async => _response);
    final repo = repository(providers: [_provider(1, consented: false)]);

    await expectLater(
      service(repo, {1: adapter}).complete(request),
      throwsA(
        isA<LlmFailure>()
            .having(
              (failure) => failure.kind,
              'kind',
              LlmFailureKind.consentRequired,
            )
            .having((failure) => failure.providerId, 'providerId', 1),
      ),
    );
    expect(adapter.requests, isEmpty);

    await repo.setConsent(1, true);
    final response = await service(repo, {1: adapter}).complete(request);
    expect(response.text, _response.text);
    expect(adapter.requests, hasLength(1));
  });

  test(
    'a consented provider is used when a higher-priority one lacks consent',
    () async {
      final first = _FakeAdapter((_) async => _response);
      final second = _FakeAdapter((_) async => _response);
      final repo = repository(
        providers: [_provider(1, consented: false), _provider(2, priority: 1)],
      );

      await service(repo, {1: first, 2: second}).complete(request);

      expect(first.requests, isEmpty);
      expect(second.requests, hasLength(1));
    },
  );

  test('no provider with a key raises noProvider', () async {
    await expectLater(
      service(repository(), {}, keys: {}).complete(request),
      throwsA(
        isA<LlmFailure>().having(
          (failure) => failure.kind,
          'kind',
          LlmFailureKind.noProvider,
        ),
      ),
    );
  });

  test(
    'testing a connection sends a minimal request and records no usage',
    () async {
      final adapter = _FakeAdapter(
        (_) async => const LlmResponse(text: 'OK', model: 'm'),
      );
      final repo = repository();

      final response = await service(repo, {
        1: adapter,
      }).test(_provider(1), 'key-1');

      expect(response.text, 'OK');
      expect(adapter.requests.single.prompt, 'Reply with OK.');
      expect(adapter.requests.single.maxTokens, 1024);
      expect(repo.recorded, isEmpty);
    },
  );

  test(
    'usage of a failed call counts towards the cap before a retry',
    () async {
      final repo = repository(providers: [_provider(1, tokenCap: 1000)]);
      final adapter = _FakeAdapter(
        (_) async => throw const LlmFailure(
          LlmFailureKind.invalidResponse,
          'empty',
          usage: LlmTokenUsage(input: 500, output: 100),
        ),
      );

      await expectLater(
        service(
          repo,
          {1: adapter},
          keys: const {1: 'key-1'},
          retryDelays: const [Duration.zero, Duration.zero, Duration.zero],
        ).complete(const LlmRequest(task: LlmTask.decoys, prompt: 'x')),
        throwsA(isA<LlmFailure>()),
      );

      expect(adapter.requests, hasLength(2));
      expect(repo.recorded.map((row) => row.usage.total), [600, 600]);
    },
  );
}
