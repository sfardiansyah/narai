import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/llm.dart';

/// One HTTP response, kept small so adapters are testable without a server.
class LlmHttpResponse {
  const LlmHttpResponse(this.statusCode, this.body);

  final int statusCode;
  final String body;
}

/// The HTTP boundary for adapters.
abstract interface class LlmTransport {
  Future<LlmHttpResponse> post(
    Uri url,
    Map<String, String> headers,
    Object body,
  );
}

class HttpLlmTransport implements LlmTransport {
  const HttpLlmTransport({
    this.connectionTimeout = const Duration(seconds: 20),
    this.requestTimeout = const Duration(seconds: 20),
    // Thinking models can stay silent for minutes.
    this.responseTimeout = const Duration(minutes: 3),
    this.streamTimeout = const Duration(minutes: 3),
  });

  final Duration connectionTimeout;
  final Duration requestTimeout;
  final Duration responseTimeout;
  final Duration streamTimeout;

  @override
  Future<LlmHttpResponse> post(
    Uri url,
    Map<String, String> headers,
    Object body,
  ) async {
    final client = HttpClient()..connectionTimeout = connectionTimeout;
    try {
      final request = await client.postUrl(url).timeout(requestTimeout);
      request.headers.contentType = ContentType.json;
      for (final entry in headers.entries) {
        request.headers.set(entry.key, entry.value);
      }
      request.write(jsonEncode(body));
      final response = await request.close().timeout(responseTimeout);
      final text = await response
          .timeout(streamTimeout)
          .transform(utf8.decoder)
          .join();
      return LlmHttpResponse(response.statusCode, text);
    } on LlmFailure {
      rethrow;
    } on TimeoutException {
      throw const LlmFailure(
        LlmFailureKind.network,
        'The provider took too long to respond.',
      );
    } on Exception {
      throw const LlmFailure(
        LlmFailureKind.network,
        'Could not reach the provider.',
      );
    } finally {
      client.close(force: true);
    }
  }
}

/// The adapter for a provider's API format.
LlmClient adapterFor(
  LlmProvider provider,
  String apiKey, {
  LlmTransport transport = const HttpLlmTransport(),
}) => switch (provider.type) {
  LlmProviderType.deepseek ||
  LlmProviderType.openai ||
  LlmProviderType.custom => OpenAiCompatibleAdapter(
    provider,
    apiKey,
    transport,
  ),
  LlmProviderType.anthropic => AnthropicAdapter(provider, apiKey, transport),
  LlmProviderType.gemini => GeminiAdapter(provider, apiKey, transport),
};

abstract class _Adapter {
  const _Adapter(this.provider, this.transport);

  final LlmProvider provider;
  final LlmTransport transport;

  Future<Map<String, dynamic>> post(
    Uri url,
    Map<String, String> headers,
    Map<String, Object?> body,
  ) async {
    final response = await transport.post(url, headers, body);
    final failure = switch (response.statusCode) {
      401 || 402 || 403 => LlmFailureKind.auth,
      429 => LlmFailureKind.rateLimit,
      >= 500 => LlmFailureKind.server,
      >= 400 => LlmFailureKind.invalidRequest,
      _ => null,
    };
    if (failure != null) {
      throw LlmFailure(
        failure,
        '${provider.label} returned HTTP ${response.statusCode}.',
      );
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // Fall through to the shared invalid-response failure.
    }
    throw LlmFailure(
      LlmFailureKind.invalidResponse,
      '${provider.label} returned an unreadable response.',
    );
  }

  LlmFailure emptyResponse(LlmTokenUsage usage) => LlmFailure(
    LlmFailureKind.invalidResponse,
    '${provider.label} returned an empty response.',
    usage: usage,
  );

  Uri endpoint(String suffix) {
    final base = provider.endpointBase.trim().replaceFirst(RegExp(r'/+$'), '');
    if (base.isEmpty) {
      throw LlmFailure(
        LlmFailureKind.invalidRequest,
        '${provider.label} needs a base URL.',
      );
    }
    if (!isSafeEndpoint(base)) {
      // Providers saved before this rule may still hold a public http URL.
      throw LlmFailure(
        LlmFailureKind.invalidRequest,
        '${provider.label} needs an https:// base URL.',
      );
    }
    if (base.endsWith(suffix)) return Uri.parse(base);
    return Uri.parse('$base$suffix');
  }
}

class OpenAiCompatibleAdapter extends _Adapter implements LlmClient {
  const OpenAiCompatibleAdapter(super.provider, this.apiKey, super.transport);

  final String apiKey;

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    var system = request.system;
    if (request.json &&
        provider.type == LlmProviderType.deepseek &&
        !_mentionsJson('$system ${request.prompt}')) {
      // DeepSeek's JSON mode rejects a prompt that never says "JSON".
      system = system.isEmpty ? 'Return JSON.' : '$system\nReturn JSON.';
    }

    final body = <String, Object?>{
      'model': request.model ?? provider.model,
      'messages': [
        if (system.isNotEmpty) {'role': 'system', 'content': system},
        {'role': 'user', 'content': request.prompt},
      ],
      // OpenAI's reasoning models reject both max_tokens and a temperature.
      if (provider.type == LlmProviderType.openai)
        'max_completion_tokens': request.maxTokens
      else ...{
        'max_tokens': request.maxTokens,
        'temperature': 0,
      },
      'stream': false,
      if (request.json) 'response_format': {'type': 'json_object'},
    };
    final url = endpoint('/chat/completions');
    final headers = {HttpHeaders.authorizationHeader: 'Bearer $apiKey'};

    var usage = LlmTokenUsage.zero;
    for (var attempt = 0; ; attempt++) {
      final Map<String, dynamic> json;
      try {
        json = await post(url, headers, body);
      } on LlmFailure catch (failure) {
        throw LlmFailure(failure.kind, failure.message, usage: usage);
      }
      usage += _usage(json);
      final text = _content(json);
      if (text.isNotEmpty) {
        return LlmResponse(
          text: text,
          model: _string(json['model']) ?? request.model ?? provider.model,
          usage: usage,
        );
      }
      // DeepSeek intermittently answers with empty content, including the
      // minimal connection test, so give it one extra try.
      final retryEmpty = provider.type == LlmProviderType.deepseek;
      if (!retryEmpty || attempt > 0) {
        throw emptyResponse(usage);
      }
    }
  }

  static bool _mentionsJson(String text) =>
      RegExp('json', caseSensitive: false).hasMatch(text);

  static String _content(Map<String, dynamic> json) {
    final choices = json['choices'];
    if (choices is! List || choices.isEmpty) return '';
    final choice = choices.first;
    if (choice is! Map) return '';
    final message = choice['message'];
    if (message is! Map) return '';
    final content = message['content'];
    if (content is String) return content.trim();
    if (content is List) {
      return content
          .whereType<Map>()
          .map((part) => part['text'])
          .whereType<String>()
          .join()
          .trim();
    }
    return '';
  }

  static LlmTokenUsage _usage(Map<String, dynamic> json) {
    final usage = json['usage'];
    if (usage is! Map) return LlmTokenUsage.zero;
    final details = usage['prompt_tokens_details'];
    final cached = details is Map
        ? _int(details['cached_tokens'])
        : _int(usage['prompt_cache_hit_tokens']);
    return LlmTokenUsage(
      input: _int(usage['prompt_tokens']),
      cached: cached,
      output: _int(usage['completion_tokens']),
    );
  }
}

class AnthropicAdapter extends _Adapter implements LlmClient {
  const AnthropicAdapter(super.provider, this.apiKey, super.transport);

  final String apiKey;

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    final json = await post(
      endpoint('/messages'),
      {'x-api-key': apiKey, 'anthropic-version': '2023-06-01'},
      {
        'model': request.model ?? provider.model,
        'max_tokens': request.maxTokens,
        if (request.system.isNotEmpty)
          'system': [
            {
              'type': 'text',
              'text': request.system,
              // The system prompt is the stable prefix; ask Anthropic to cache
              // it across calls.
              'cache_control': {'type': 'ephemeral'},
            },
          ],
        'messages': [
          {'role': 'user', 'content': request.prompt},
        ],
      },
    );

    final raw = json['usage'];
    final input = raw is Map ? _int(raw['input_tokens']) : 0;
    final cached = raw is Map ? _int(raw['cache_read_input_tokens']) : 0;
    final usage = LlmTokenUsage(
      input: input + cached,
      cached: cached,
      output: raw is Map ? _int(raw['output_tokens']) : 0,
    );
    final text = _content(json);
    if (text.isEmpty) {
      throw emptyResponse(usage);
    }
    return LlmResponse(
      text: text,
      model: _string(json['model']) ?? request.model ?? provider.model,
      usage: usage,
    );
  }

  static String _content(Map<String, dynamic> json) {
    final content = json['content'];
    if (content is! List) return '';
    return content
        .whereType<Map>()
        .where((block) => block['type'] == 'text')
        .map((block) => block['text'])
        .whereType<String>()
        .join()
        .trim();
  }
}

class GeminiAdapter extends _Adapter implements LlmClient {
  const GeminiAdapter(super.provider, this.apiKey, super.transport);

  final String apiKey;

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    final model = request.model ?? provider.model;
    final json = await post(
      endpoint('/models/${Uri.encodeComponent(model)}:generateContent'),
      {'x-goog-api-key': apiKey},
      {
        if (request.system.isNotEmpty)
          'systemInstruction': {
            'parts': [
              {'text': request.system},
            ],
          },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': request.prompt},
            ],
          },
        ],
        'generationConfig': {
          'maxOutputTokens': request.maxTokens,
          'temperature': 0,
          if (request.json) 'responseMimeType': 'application/json',
        },
      },
    );

    final raw = json['usageMetadata'];
    final usage = raw is Map
        ? LlmTokenUsage(
            input: _int(raw['promptTokenCount']),
            cached: _int(raw['cachedContentTokenCount']),
            output:
                _int(raw['candidatesTokenCount']) +
                _int(raw['thoughtsTokenCount']),
          )
        : LlmTokenUsage.zero;
    final text = _content(json);
    if (text.isEmpty) {
      throw emptyResponse(usage);
    }
    return LlmResponse(text: text, model: model, usage: usage);
  }

  static String _content(Map<String, dynamic> json) {
    final candidates = json['candidates'];
    if (candidates is! List || candidates.isEmpty) return '';
    final candidate = candidates.first;
    if (candidate is! Map) return '';
    final content = candidate['content'];
    if (content is! Map) return '';
    final parts = content['parts'];
    if (parts is! List) return '';
    return parts
        .whereType<Map>()
        .map((part) => part['text'])
        .whereType<String>()
        .join()
        .trim();
  }
}

int _int(Object? value) => switch (value) {
  int number => number,
  num number => number.toInt(),
  _ => 0,
};

String? _string(Object? value) =>
    value is String && value.isNotEmpty ? value : null;
