/// A unit of LLM work, used for routing and usage accounting.
enum LlmTask { decoys, verify, enrich }

/// The API formats the app can talk to.
enum LlmProviderType {
  deepseek(
    label: 'DeepSeek',
    baseUrl: 'https://api.deepseek.com',
    defaultModel: 'deepseek-flash',
    // Peak rates; off-peak is half, so a cost cap never under-counts.
    inputPerMillion: 0.30,
    cachedPerMillion: 0.006,
    outputPerMillion: 1.20,
    maxOutputTokens: 32000,
  ),
  openai(
    label: 'OpenAI',
    baseUrl: 'https://api.openai.com/v1',
    defaultModel: 'gpt-4o-mini',
    inputPerMillion: 0.15,
    cachedPerMillion: 0.075,
    outputPerMillion: 0.60,
    maxOutputTokens: 16384,
  ),
  anthropic(
    label: 'Anthropic',
    baseUrl: 'https://api.anthropic.com/v1',
    defaultModel: 'claude-haiku-5-5',
    inputPerMillion: 0.10,
    cachedPerMillion: 0.01,
    outputPerMillion: 0.50,
    maxOutputTokens: 32000,
  ),
  gemini(
    label: 'Google Gemini',
    baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
    defaultModel: 'gemini-3.5-flash-lite',
    inputPerMillion: 0.30,
    cachedPerMillion: 0.03,
    outputPerMillion: 2.50,
    maxOutputTokens: 32000,
  ),
  custom(
    label: 'Custom (OpenAI-compatible)',
    baseUrl: null,
    defaultModel: '',
    inputPerMillion: 0,
    cachedPerMillion: 0,
    outputPerMillion: 0,
    maxOutputTokens: 4096,
  );

  const LlmProviderType({
    required this.label,
    required this.baseUrl,
    required this.defaultModel,
    required this.inputPerMillion,
    required this.cachedPerMillion,
    required this.outputPerMillion,
    required this.maxOutputTokens,
  });

  final String label;

  /// The endpoint base for built-in providers; custom providers supply it.
  final String? baseUrl;

  final String defaultModel;

  /// Estimated US dollars per million tokens for [defaultModel]. Custom
  /// endpoints are unknown.
  final double inputPerMillion;
  final double cachedPerMillion;
  final double outputPerMillion;

  /// The largest output cap to request; a model may reject a higher one.
  /// Custom models are unknown, so theirs stays low.
  final int maxOutputTokens;
}

/// A configured provider. The API key lives in secure storage, never here.
class LlmProvider {
  const LlmProvider({
    this.id,
    required this.type,
    required this.label,
    this.baseUrl,
    this.defaultModel,
    this.priority = 0,
    this.enabled = true,
    this.dailyTokenCap,
    this.dailyCostCap,
    this.aiConsented = false,
  });

  /// Null until the provider has been saved.
  final int? id;
  final LlmProviderType type;
  final String label;
  final String? baseUrl;
  final String? defaultModel;

  /// Lower values are tried first.
  final int priority;
  final bool enabled;

  /// Both caps are optional; null means no cap.
  final int? dailyTokenCap;
  final double? dailyCostCap;

  /// True once the user accepted the AI notice for this provider. No
  /// data-bearing request is sent until it is true, and revoking stops them.
  final bool aiConsented;

  String get endpointBase {
    final own = baseUrl?.trim();
    if (own != null && own.isNotEmpty) return own;
    return type.baseUrl ?? '';
  }

  String get model {
    final own = defaultModel?.trim();
    if (own != null && own.isNotEmpty) return own;
    return type.defaultModel;
  }

  /// Whether today's [usage] has reached either optional daily cap.
  bool isOverCap(LlmTokenUsage usage) {
    final tokenCap = dailyTokenCap;
    if (tokenCap != null && tokenCap > 0 && usage.total >= tokenCap) {
      return true;
    }
    final costCap = dailyCostCap;
    if (costCap != null &&
        costCap > 0 &&
        estimateCost(this, usage) >= costCap) {
      return true;
    }
    return false;
  }

  LlmProvider copyWith({
    int? id,
    LlmProviderType? type,
    String? label,
    String? baseUrl,
    String? defaultModel,
    int? priority,
    bool? enabled,
    int? dailyTokenCap,
    double? dailyCostCap,
    bool? aiConsented,
    bool clearTokenCap = false,
    bool clearCostCap = false,
  }) => LlmProvider(
    id: id ?? this.id,
    type: type ?? this.type,
    label: label ?? this.label,
    baseUrl: baseUrl ?? this.baseUrl,
    defaultModel: defaultModel ?? this.defaultModel,
    priority: priority ?? this.priority,
    enabled: enabled ?? this.enabled,
    dailyTokenCap: clearTokenCap ? null : dailyTokenCap ?? this.dailyTokenCap,
    dailyCostCap: clearCostCap ? null : dailyCostCap ?? this.dailyCostCap,
    aiConsented: aiConsented ?? this.aiConsented,
  );
}

/// A task pinned to a provider, optionally with a different model.
class LlmRoute {
  const LlmRoute({required this.task, required this.providerId, this.model});

  final LlmTask task;
  final int providerId;
  final String? model;
}

/// One request through the [LlmClient] port.
class LlmRequest {
  const LlmRequest({
    required this.task,
    required this.prompt,
    this.system = '',
    this.model,
    this.maxTokens = 256,
    this.json = false,
    this.cacheKey,
    this.refresh = false,
  });

  final LlmTask task;

  /// The stable system prompt, sent first so providers can cache the prefix.
  final String system;
  final String prompt;

  /// Overrides the route or provider model when set.
  final String? model;
  final int maxTokens;
  final bool json;

  /// When set, a successful response is reused for the same word.
  final LlmCacheKey? cacheKey;

  /// Ignores a cached response; the new one still replaces it.
  final bool refresh;

  LlmRequest copyWith({String? model, int? maxTokens}) => LlmRequest(
    task: task,
    prompt: prompt,
    system: system,
    model: model ?? this.model,
    maxTokens: maxTokens ?? this.maxTokens,
    json: json,
    cacheKey: cacheKey,
    refresh: refresh,
  );
}

/// The result cache key: the same word in the same language reuses Decoys
/// across Decks.
class LlmCacheKey {
  const LlmCacheKey({
    required this.word,
    required this.reading,
    required this.lang,
  });

  final String word;
  final String reading;
  final String lang;

  @override
  bool operator ==(Object other) =>
      other is LlmCacheKey &&
      other.word == word &&
      other.reading == reading &&
      other.lang == lang;

  @override
  int get hashCode => Object.hash(word, reading, lang);
}

/// Token counts reported by a provider. [input] includes [cached].
class LlmTokenUsage {
  const LlmTokenUsage({this.input = 0, this.cached = 0, this.output = 0});

  static const zero = LlmTokenUsage();

  final int input;
  final int cached;
  final int output;

  int get total => input + output;

  LlmTokenUsage operator +(LlmTokenUsage other) => LlmTokenUsage(
    input: input + other.input,
    cached: cached + other.cached,
    output: output + other.output,
  );
}

class LlmResponse {
  const LlmResponse({
    required this.text,
    required this.model,
    this.usage = LlmTokenUsage.zero,
    this.cached = false,
  });

  final String text;
  final String model;
  final LlmTokenUsage usage;

  /// True when the result came from the local cache and cost nothing.
  final bool cached;
}

/// Usage for one task, as shown in settings.
class LlmTaskUsage {
  const LlmTaskUsage({required this.task, required this.usage});

  final LlmTask task;
  final LlmTokenUsage usage;
}

enum LlmFailureKind {
  noProvider,
  auth,
  rateLimit,
  server,
  network,
  invalidRequest,
  invalidResponse,
  capped,
  consentRequired,
}

class LlmFailure implements Exception {
  const LlmFailure(
    this.kind,
    this.message, {
    this.providerId,
    this.usage = LlmTokenUsage.zero,
  });

  final LlmFailureKind kind;
  final String message;

  /// The provider that needs the user's consent, when [kind] is
  /// [LlmFailureKind.consentRequired].
  final int? providerId;

  /// Tokens the provider billed before the call failed.
  final LlmTokenUsage usage;

  @override
  String toString() => 'LlmFailure(${kind.name}): $message';
}

/// The port every API adapter implements.
abstract interface class LlmClient {
  Future<LlmResponse> complete(LlmRequest request);
}

/// Sends a minimal request so the user can check a provider's key and URL.
abstract interface class LlmConnectionTester {
  Future<LlmResponse> test(LlmProvider provider, String apiKey);
}

/// Whether [url] keeps the API key private in transit: HTTPS anywhere, plain
/// HTTP only to this device or a private network.
bool isSafeEndpoint(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.host.isEmpty) return false;
  if (uri.isScheme('https')) return true;
  return uri.isScheme('http') && _isPrivateHost(uri.host);
}

bool _isPrivateHost(String host) {
  if (host == 'localhost' || host.endsWith('.local')) return true;
  try {
    if (host.contains(':')) {
      final bytes = Uri.parseIPv6Address(host);
      final loopback = bytes.last == 1 && bytes.take(15).every((b) => b == 0);
      return loopback || (bytes.first & 0xfe) == 0xfc;
    }
    return switch (Uri.parseIPv4Address(host)) {
      [127 || 10, ...] || [192, 168, ...] => true,
      [172, >= 16 && <= 31, ...] => true,
      _ => false,
    };
  } on FormatException {
    return false;
  }
}

/// Estimated spend in US dollars for [usage] on [provider], priced as its
/// type's default model.
double estimateCost(LlmProvider provider, LlmTokenUsage usage) {
  final type = provider.type;
  final cached = usage.cached.clamp(0, usage.input);
  final fresh = usage.input - cached;
  return (fresh * type.inputPerMillion +
          cached * type.cachedPerMillion +
          usage.output * type.outputPerMillion) /
      1000000;
}

DateTime startOfLocalDay(DateTime now) {
  final local = now.isUtc ? now.toLocal() : now;
  return DateTime(local.year, local.month, local.day);
}
