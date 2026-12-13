import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/features/deck/domain/gloss_language.dart';
import 'package:seikai/features/llm/domain/enrich.dart';
import 'package:seikai/features/llm/domain/llm.dart';
import 'package:seikai/features/llm/domain/llm_service.dart';
import 'package:seikai/features/llm/domain/repositories.dart';

const _payload =
    '{"gloss":"pengalaman",'
    '"example":[["毎日","まいにち"],["経験","けいけん"],["を積む。",""]],'
    '"translation":"mengumpulkan pengalaman setiap hari",'
    '"decoys":["ingatan","pengetahuan","kebiasaan","kemampuan","kegiatan"]}';

class _FakeClient implements LlmClient {
  _FakeClient(this.text);

  final String text;
  final List<LlmRequest> requests = [];

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    requests.add(request);
    return LlmResponse(text: text, model: 'fake');
  }
}

/// Answers every cache lookup with [payload]; the provider path is never meant
/// to run.
class _CachedRepository implements LlmRepository {
  _CachedRepository(this.payload);

  final String payload;

  @override
  Future<String?> cached(LlmCacheKey key) async => payload;

  @override
  Future<void> cache(LlmCacheKey key, String payload) async {}

  @override
  Future<List<LlmProvider>> providers() => throw UnimplementedError();

  @override
  Future<LlmProvider> saveProvider(LlmProvider provider) =>
      throw UnimplementedError();

  @override
  Future<void> deleteProvider(int id) => throw UnimplementedError();

  @override
  Future<List<LlmRoute>> routes() => throw UnimplementedError();

  @override
  Future<void> saveRoute(LlmRoute route) => throw UnimplementedError();

  @override
  Future<void> clearRoute(LlmTask task) => throw UnimplementedError();

  @override
  Future<void> recordUsage({
    required int providerId,
    required LlmTask task,
    required LlmTokenUsage usage,
    required DateTime at,
  }) => throw UnimplementedError();

  @override
  Future<List<LlmTaskUsage>> usageFor(
    int providerId, {
    required DateTime since,
  }) => throw UnimplementedError();
}

class _NoKeys implements LlmKeyStore {
  const _NoKeys();

  @override
  Future<String?> read(int providerId) => throw UnimplementedError();

  @override
  Future<void> write(int providerId, String apiKey) =>
      throw UnimplementedError();

  @override
  Future<void> delete(int providerId) => throw UnimplementedError();
}

void main() {
  test('asks for one JSON Enrich response in the Gloss Language', () async {
    final client = _FakeClient(_payload);

    await EnrichEntry(client).call(
      word: '経験',
      reading: 'けいけん',
      language: GlossLanguage.id,
      partOfSpeech: const ['n'],
      senseHint: 'experience',
    );

    final request = client.requests.single;
    expect(request.task, LlmTask.enrich);
    expect(request.json, isTrue);
    expect(request.maxTokens, lessThanOrEqualTo(400));
    expect(request.system.toLowerCase(), contains('json'));
    expect(
      request.cacheKey,
      const LlmCacheKey(word: '経験', reading: 'けいけん', lang: 'id'),
    );

    final body = jsonDecode(request.prompt) as Map<String, dynamic>;
    expect(body['word'], '経験');
    expect(body['reading'], 'けいけん');
    expect(body['language'], 'Indonesian');
    expect(body['part_of_speech'], 'n');
    expect(body['sense_hint'], 'experience');
  });

  test('parses the Gloss, example segments, translation and Decoys', () async {
    final result = await EnrichEntry(
      _FakeClient(_payload),
    ).call(word: '経験', reading: 'けいけん', language: GlossLanguage.id);

    expect(result.gloss, 'pengalaman');
    expect(result.example.map((segment) => segment.text).join(), '毎日経験を積む。');
    expect(result.example[1].text, '経験');
    expect(result.example[1].reading, 'けいけん');
    expect(result.example[2].reading, isEmpty);
    expect(result.translation, 'mengumpulkan pengalaman setiap hari');
    expect(result.decoys, [
      'ingatan',
      'pengetahuan',
      'kebiasaan',
      'kemampuan',
      'kegiatan',
    ]);
  });

  test('an unreadable or empty response is an invalidResponse failure', () async {
    for (final text in ['not json', '{"gloss":""}', '{"decoys":[]}']) {
      await expectLater(
        EnrichEntry(
          _FakeClient(text),
        ).call(word: '経験', reading: 'けいけん', language: GlossLanguage.id),
        throwsA(
          isA<LlmFailure>().having(
            (failure) => failure.kind,
            'kind',
            LlmFailureKind.invalidResponse,
          ),
        ),
      );
    }
  });

  test('an English Deck asks for English', () async {
    final client = _FakeClient(_payload);

    await EnrichEntry(
      client,
    ).call(word: '経験', reading: 'けいけん', language: GlossLanguage.en);

    final body = jsonDecode(client.requests.single.prompt) as Map;
    expect(body['language'], 'English');
  });

  test('a cache hit makes no provider call', () async {
    var providerCalls = 0;
    final service = LlmService(
      repository: _CachedRepository(_payload),
      keys: const _NoKeys(),
      adapterFor: (provider, apiKey) {
        providerCalls++;
        return _FakeClient('unused');
      },
    );

    final result = await EnrichEntry(
      service,
    ).call(word: '経験', reading: 'けいけん', language: GlossLanguage.id);

    expect(result.gloss, 'pengalaman');
    expect(providerCalls, 0);
  });
}
