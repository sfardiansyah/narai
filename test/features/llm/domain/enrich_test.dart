import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/llm/domain/enrich.dart';
import 'package:narai/features/llm/domain/llm.dart';
import 'package:narai/features/llm/domain/llm_service.dart';
import 'package:narai/features/llm/domain/repositories.dart';

import '../../../support/fake_llm_client.dart';

const _payload =
    '{"gloss":"pengalaman",'
    '"example":[["毎日","まいにち"],["経験","けいけん"],["を積む。",""]],'
    '"translation":"mengumpulkan pengalaman setiap hari",'
    '"decoys":["ingatan","pengetahuan","kebiasaan","kemampuan","kegiatan"]}';

const _multiPayload =
    '{"gloss":"tenggelam (karena tidak bisa berenang); hanyut",'
    '"example":[["彼","かれ"],["は",""],["溺れた。",""]],'
    '"translation":"dia tenggelam.",'
    '"decoys":["tenggelam (karena berat); terbang",'
    '"anjing","burung","ikan","batu"]}';

/// Answers every cache lookup with [text] tagged for Enrich; the provider path
/// is never meant to run.
class _CachedRepository implements LlmRepository {
  _CachedRepository(String text)
    : payload = jsonEncode({'task': LlmTask.enrich.name, 'text': text});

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
  Future<void> setConsent(int providerId, bool granted) =>
      throw UnimplementedError();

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
    final client = FakeLlmClient(_payload);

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
    expect(request.maxTokens, 4096);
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
    expect(body, isNot(contains('current_gloss')));
    expect(request.refresh, isFalse);
  });

  test('a current Gloss is sent and asks for a fresh reply', () async {
    final client = FakeLlmClient(_payload);

    await EnrichEntry(client).call(
      word: '経験',
      reading: 'けいけん',
      language: GlossLanguage.id,
      currentGloss: ' pengalaman ',
    );

    final request = client.requests.single;
    expect((jsonDecode(request.prompt) as Map)['current_gloss'], 'pengalaman');
    expect(request.refresh, isTrue);
  });

  test('parses the Gloss, example segments, translation and Decoys', () async {
    final result = await EnrichEntry(FakeLlmClient(_payload))
        .call(word: '経験', reading: 'けいけん', language: GlossLanguage.id);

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

  test('preserves multiple meanings and parenthetical context', () async {
    final client = FakeLlmClient(_multiPayload);
    final result = await EnrichEntry(client)
        .call(word: '溺れる', reading: 'おぼれる', language: GlossLanguage.id);

    final system = client.requests.single.system;
    expect(system, contains('separate them with ";"'));
    expect(system, contains('parenthetical context'));
    expect(system, contains('48 characters'));
    expect(system, isNot(contains('at most two')));
    expect(system, isNot(contains('same number of ";"-separated meanings')));
    expect(result.gloss, 'tenggelam (karena tidak bisa berenang); hanyut');
    expect(result.decoys.first, 'tenggelam (karena berat); terbang');
    expect(result.decoys, hasLength(5));
  });

  test('rejects a suggested Gloss over 48 characters', () async {
    for (final gloss in ['${'a' * 20}; ${'b' * 20}; ccccc', 'a' * 49]) {
      final client = FakeLlmClient(jsonEncode({'gloss': gloss}));
      await expectLater(
        EnrichEntry(client)
            .call(word: '経験', reading: 'けいけん', language: GlossLanguage.id),
        throwsA(
          isA<LlmFailure>().having(
            (failure) => failure.kind,
            'kind',
            LlmFailureKind.invalidResponse,
          ),
        ),
      );
    }

    final result = await EnrichEntry(
      FakeLlmClient(jsonEncode({'gloss': 'satu; dua; tiga'})),
    ).call(word: '経験', reading: 'けいけん', language: GlossLanguage.id);
    expect(result.gloss, 'satu; dua; tiga');
  });

  test('drops invalid suggested decoys individually', () async {
    final client = FakeLlmClient(
      jsonEncode({
        'gloss': 'kucing',
        'decoys': [
          'anjing',
          'x' * 49,
          'burung; ikan',
          'burung',
          'anjing',
          'ikan',
        ],
      }),
    );

    final result = await EnrichEntry(client)
        .call(word: '猫', reading: 'ねこ', language: GlossLanguage.id);

    expect(result.gloss, 'kucing');
    expect(result.decoys, ['anjing', 'burung', 'ikan']);
  });

  test(
    'an unreadable or empty response is an invalidResponse failure',
    () async {
      for (final text in ['not json', '{"gloss":""}', '{"decoys":[]}']) {
        await expectLater(
          EnrichEntry(FakeLlmClient(text))
              .call(word: '経験', reading: 'けいけん', language: GlossLanguage.id),
          throwsA(
            isA<LlmFailure>().having(
              (failure) => failure.kind,
              'kind',
              LlmFailureKind.invalidResponse,
            ),
          ),
        );
      }
    },
  );

  test('an English Deck asks for English', () async {
    final client = FakeLlmClient(_payload);

    await EnrichEntry(client)
        .call(word: '経験', reading: 'けいけん', language: GlossLanguage.en);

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
        return FakeLlmClient('unused');
      },
    );

    final result = await EnrichEntry(service)
        .call(word: '経験', reading: 'けいけん', language: GlossLanguage.id);

    expect(result.gloss, 'pengalaman');
    expect(providerCalls, 0);
  });
}
