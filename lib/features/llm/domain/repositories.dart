import 'llm.dart';

/// Persistence for provider settings, task routes, usage and the result cache.
abstract interface class LlmRepository {
  Future<List<LlmProvider>> providers();

  /// Inserts a provider when its id is null and returns the stored row.
  Future<LlmProvider> saveProvider(LlmProvider provider);

  /// Removes the provider with its routes and usage records.
  Future<void> deleteProvider(int id);

  /// Grants or revokes the AI data-sharing consent for one provider.
  Future<void> setConsent(int providerId, bool granted);

  Future<List<LlmRoute>> routes();

  Future<void> saveRoute(LlmRoute route);

  Future<void> clearRoute(LlmTask task);

  Future<void> recordUsage({
    required int providerId,
    required LlmTask task,
    required LlmTokenUsage usage,
    required DateTime at,
  });

  /// Usage grouped by task since [since].
  Future<List<LlmTaskUsage>> usageFor(
    int providerId, {
    required DateTime since,
  });

  Future<String?> cached(LlmCacheKey key);

  Future<void> cache(LlmCacheKey key, String payload);
}

/// The Keychain/Keystore boundary. Keys never touch the database.
abstract interface class LlmKeyStore {
  Future<String?> read(int providerId);

  Future<void> write(int providerId, String apiKey);

  Future<void> delete(int providerId);
}
