import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/llm/data/llm_adapters.dart';
import 'package:narai/features/llm/domain/llm.dart';

import '../../../support/stalled_server.dart';

class _FakeTransport implements LlmTransport {
  _FakeTransport(this.responses);

  final List<LlmHttpResponse> responses;
  int calls = 0;
  Uri? url;
  Map<String, String>? headers;
  Map<String, Object?>? body;

  @override
  Future<LlmHttpResponse> post(
    Uri url,
    Map<String, String> headers,
    Object body,
  ) async {
    this.url = url;
    this.headers = headers;
    this.body = (body as Map).cast<String, Object?>();
    return responses[calls++];
  }
}

LlmProvider _provider(LlmProviderType type, {String? baseUrl}) =>
    LlmProvider(id: 1, type: type, label: type.label, baseUrl: baseUrl);

const _request = LlmRequest(
  task: LlmTask.decoys,
  system: 'Return one JSON object.',
  prompt: 'Word: 猫',
  maxTokens: 64,
  json: true,
);

void main() {
  test('only private addresses may be reached without HTTPS', () {
    for (final url in const [
      'https://api.example/v1',
      'http://localhost:8080/v1',
      'http://127.0.0.1/v1',
      'http://10.0.0.2/v1',
      'http://172.16.0.1/v1',
      'http://172.31.255.1/v1',
      'http://192.168.1.5:11434/v1',
      'http://ollama.local/v1',
      'http://[::1]:8080/v1',
      'http://[fd12::1]/v1',
    ]) {
      expect(isSafeEndpoint(url), isTrue, reason: url);
    }
    for (final url in const [
      'http://api.example/v1',
      'http://10.evil.example/v1',
      'http://localhost.evil.example/v1',
      'http://172.32.0.1/v1',
      'http://8.8.8.8/v1',
      'http://localhost@evil.example/v1',
      'http://[2001:db8::1]/v1',
      'api.example/v1',
      'https://',
      'ftp://localhost/v1',
      '',
    ]) {
      expect(isSafeEndpoint(url), isFalse, reason: url);
    }
  });

  test('a stored public http address never receives the key', () async {
    final transport = _FakeTransport([]);
    await expectLater(
      adapterFor(
        _provider(LlmProviderType.custom, baseUrl: 'http://llm.example/v1'),
        'sk-test',
        transport: transport,
      ).complete(_request),
      throwsA(
        isA<LlmFailure>().having(
          (failure) => failure.kind,
          'kind',
          LlmFailureKind.invalidRequest,
        ),
      ),
    );
    expect(transport.calls, 0);
  });

  test(
    'OpenAI-compatible sends a compact JSON request and reads usage',
    () async {
      final transport = _FakeTransport([
        const LlmHttpResponse(200, '''
        {"model":"gpt-4o-mini",
         "choices":[{"message":{"content":"{\\"decoys\\":[]}"}}],
         "usage":{"prompt_tokens":120,"completion_tokens":30,
                  "prompt_tokens_details":{"cached_tokens":20}}}
      '''),
      ]);

      final response = await adapterFor(
        _provider(LlmProviderType.openai),
        'sk-test',
        transport: transport,
      ).complete(_request);

      expect(transport.url!.path, '/v1/chat/completions');
      expect(transport.headers!['authorization'], 'Bearer sk-test');
      expect(transport.body!['model'], 'gpt-4o-mini');
      expect(transport.body!['max_completion_tokens'], 64);
      expect(transport.body, isNot(contains('max_tokens')));
      expect(transport.body, isNot(contains('temperature')));
      expect(transport.body!['response_format'], {'type': 'json_object'});
      expect(transport.body!['messages'], [
        {'role': 'system', 'content': 'Return one JSON object.'},
        {'role': 'user', 'content': 'Word: 猫'},
      ]);
      expect(response.text, '{"decoys":[]}');
      expect(response.usage.input, 120);
      expect(response.usage.cached, 20);
      expect(response.usage.output, 30);
    },
  );

  test(
    'DeepSeek adds the JSON keyword and retries once on empty content',
    () async {
      final transport = _FakeTransport([
        const LlmHttpResponse(
          200,
          '{"choices":[{"message":{"content":""}}],"usage":{}}',
        ),
        const LlmHttpResponse(
          200,
          '{"model":"deepseek-flash",'
          '"choices":[{"message":{"content":"{\\"decoys\\":[]}"}}],'
          '"usage":{"prompt_tokens":10,"completion_tokens":4}}',
        ),
      ]);

      final response =
          await adapterFor(
            _provider(LlmProviderType.deepseek),
            'sk-deepseek',
            transport: transport,
          ).complete(
            const LlmRequest(
              task: LlmTask.decoys,
              system: 'Return one object.',
              prompt: 'Word: 猫',
              json: true,
            ),
          );

      expect(transport.calls, 2);
      final messages = (transport.body!['messages'] as List).cast<Map>();
      expect(messages.first['content'], contains('JSON'));
      expect(response.text, '{"decoys":[]}');
    },
  );

  test('DeepSeek retries empty content outside JSON mode too', () async {
    final transport = _FakeTransport([
      const LlmHttpResponse(
        200,
        '{"choices":[{"message":{"content":""}}],"usage":{}}',
      ),
      const LlmHttpResponse(
        200,
        '{"model":"deepseek-flash",'
        '"choices":[{"message":{"content":"OK"}}],'
        '"usage":{"prompt_tokens":5,"completion_tokens":1}}',
      ),
    ]);

    final response =
        await adapterFor(
          _provider(LlmProviderType.deepseek),
          'sk-deepseek',
          transport: transport,
        ).complete(
          const LlmRequest(task: LlmTask.verify, prompt: 'Reply with OK.'),
        );

    expect(transport.calls, 2);
    expect(response.text, 'OK');
  });

  test('Anthropic uses the Messages API and counts cached input', () async {
    final transport = _FakeTransport([
      const LlmHttpResponse(200, '''
        {"model":"claude-haiku-5-5",
         "content":[{"type":"text","text":"{\\"decoys\\":[]}"}],
         "usage":{"input_tokens":100,"output_tokens":20,
                  "cache_read_input_tokens":40}}
      '''),
    ]);

    final response = await adapterFor(
      _provider(LlmProviderType.anthropic),
      'sk-ant',
      transport: transport,
    ).complete(_request);

    expect(transport.url!.path, '/v1/messages');
    expect(transport.headers!['x-api-key'], 'sk-ant');
    expect(transport.headers!['anthropic-version'], '2023-06-01');
    expect(transport.body!['system'], [
      {
        'type': 'text',
        'text': 'Return one JSON object.',
        'cache_control': {'type': 'ephemeral'},
      },
    ]);
    expect(transport.body!['model'], 'claude-haiku-5-5');
    expect(transport.body!['max_tokens'], 64);
    expect(transport.body, isNot(contains('temperature')));
    expect(transport.body!['messages'], [
      {'role': 'user', 'content': 'Word: 猫'},
    ]);
    expect(response.usage.input, 140);
    expect(response.usage.cached, 40);
    expect(response.usage.output, 20);
  });

  test('Gemini sets JSON mode and keeps the default thinking level', () async {
    final transport = _FakeTransport([
      const LlmHttpResponse(200, '''
        {"candidates":[{"content":{"parts":[{"text":"{\\"decoys\\":[]}"}]}}],
         "usageMetadata":{"promptTokenCount":80,
                          "cachedContentTokenCount":10,
                          "candidatesTokenCount":12,
                          "thoughtsTokenCount":5}}
      '''),
    ]);

    final response = await adapterFor(
      _provider(LlmProviderType.gemini),
      'gemini-key',
      transport: transport,
    ).complete(_request);

    expect(
      transport.url!.path,
      '/v1beta/models/gemini-3.5-flash-lite:generateContent',
    );
    expect(transport.headers!['x-goog-api-key'], 'gemini-key');
    expect(transport.body!['systemInstruction'], {
      'parts': [
        {'text': 'Return one JSON object.'},
      ],
    });
    final config = transport.body!['generationConfig'] as Map;
    expect(config['maxOutputTokens'], 64);
    expect(config['responseMimeType'], 'application/json');
    expect(config, isNot(contains('thinkingConfig')));
    expect(response.usage.input, 80);
    expect(response.usage.cached, 10);
    expect(response.usage.output, 17);
  });

  test('a custom OpenAI-compatible base URL gets the chat path', () async {
    final transport = _FakeTransport([
      const LlmHttpResponse(
        200,
        '{"choices":[{"message":{"content":"ok"}}],"usage":{}}',
      ),
    ]);

    await adapterFor(
      _provider(LlmProviderType.custom, baseUrl: 'http://localhost:8080/v1/'),
      'local',
      transport: transport,
    ).complete(_request);

    expect(
      transport.url.toString(),
      'http://localhost:8080/v1/chat/completions',
    );
    expect(transport.body!['max_tokens'], 64);
    expect(transport.body!['temperature'], 0);
  });

  for (final (status, kind) in [
    (401, LlmFailureKind.auth),
    (429, LlmFailureKind.rateLimit),
    (503, LlmFailureKind.server),
    (400, LlmFailureKind.invalidRequest),
  ]) {
    test('HTTP $status maps to ${kind.name}', () async {
      final transport = _FakeTransport([LlmHttpResponse(status, '{}')]);
      final adapter = adapterFor(
        _provider(LlmProviderType.openai),
        'sk-test',
        transport: transport,
      );

      await expectLater(
        adapter.complete(_request),
        throwsA(
          isA<LlmFailure>().having((failure) => failure.kind, 'kind', kind),
        ),
      );
    });
  }

  test('a stalled provider response times out as a network failure', () async {
    for (final sendHeaders in [false, true]) {
      final server = await StalledHttpServer.start(sendHeaders: sendHeaders);
      addTearDown(server.close);
      final transport = HttpLlmTransport(
        responseTimeout: const Duration(milliseconds: 100),
        streamTimeout: const Duration(milliseconds: 100),
      );
      final adapter = adapterFor(
        _provider(LlmProviderType.custom, baseUrl: server.baseUrl),
        'sk-test',
        transport: transport,
      );

      await expectLater(
        adapter.complete(_request),
        throwsA(
          isA<LlmFailure>().having(
            (failure) => failure.kind,
            'kind',
            LlmFailureKind.network,
          ),
        ),
        reason: sendHeaders ? 'stalled body' : 'stalled headers',
      );
      await server.close();
    }
  });

  test(
    'DeepSeek reports an invalid response after two empty answers',
    () async {
      final transport = _FakeTransport([
        const LlmHttpResponse(200, '{"choices":[{"message":{"content":""}}]}'),
        const LlmHttpResponse(200, '{"choices":[{"message":{"content":""}}]}'),
      ]);

      await expectLater(
        adapterFor(
          _provider(LlmProviderType.deepseek),
          'sk-deepseek',
          transport: transport,
        ).complete(_request),
        throwsA(
          isA<LlmFailure>().having(
            (failure) => failure.kind,
            'kind',
            LlmFailureKind.invalidResponse,
          ),
        ),
      );
    },
  );

  const emptyReplies = {
    LlmProviderType.openai:
        '{"choices":[{"message":{"content":""}}],'
        '"usage":{"prompt_tokens":10,"completion_tokens":4}}',
    LlmProviderType.anthropic:
        '{"content":[],"usage":{"input_tokens":10,"output_tokens":4}}',
    LlmProviderType.gemini:
        '{"candidates":[],"usageMetadata":'
        '{"promptTokenCount":10,"thoughtsTokenCount":4}}',
  };
  for (final MapEntry(key: type, value: body) in emptyReplies.entries) {
    test('${type.name} reports the usage of an empty reply', () async {
      await expectLater(
        adapterFor(
          _provider(type),
          'key',
          transport: _FakeTransport([LlmHttpResponse(200, body)]),
        ).complete(_request),
        throwsA(
          isA<LlmFailure>()
              .having((f) => f.kind, 'kind', LlmFailureKind.invalidResponse)
              .having((f) => f.usage.total, 'usage', 14),
        ),
      );
    });
  }

  group('DeepSeek counts its empty first try', () {
    final empty = LlmHttpResponse(200, emptyReplies[LlmProviderType.openai]!);
    Future<LlmResponse> complete(LlmHttpResponse second) => adapterFor(
      _provider(LlmProviderType.deepseek),
      'key',
      transport: _FakeTransport([empty, second]),
    ).complete(_request);

    test('when the retry succeeds', () async {
      final response = await complete(
        const LlmHttpResponse(
          200,
          '{"choices":[{"message":{"content":"{}"}}],'
          '"usage":{"prompt_tokens":10,"completion_tokens":6}}',
        ),
      );
      expect(response.usage.total, 30);
    });

    test('when the retry is empty too', () async {
      await expectLater(
        complete(empty),
        throwsA(isA<LlmFailure>().having((f) => f.usage.total, 'usage', 28)),
      );
    });

    test('when the retry fails', () async {
      await expectLater(
        complete(const LlmHttpResponse(503, '')),
        throwsA(
          isA<LlmFailure>()
              .having((f) => f.kind, 'kind', LlmFailureKind.server)
              .having((f) => f.usage.total, 'usage', 14),
        ),
      );
    });
  });
}
