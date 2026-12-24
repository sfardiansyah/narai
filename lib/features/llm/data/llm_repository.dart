import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../domain/llm.dart';
import '../domain/repositories.dart';

class DriftLlmRepository implements LlmRepository {
  const DriftLlmRepository(this.db);

  final AppDatabase db;

  @override
  Future<List<LlmProvider>> providers() async {
    final rows = await (db.select(
      db.llmProviders,
    )..orderBy([(row) => OrderingTerm.asc(row.priority)])).get();
    return [for (final row in rows) _toProvider(row)];
  }

  @override
  Future<LlmProvider> saveProvider(LlmProvider provider) async {
    final values = LlmProvidersCompanion(
      type: Value(provider.type.name),
      label: Value(provider.label.trim()),
      baseUrl: Value(_clean(provider.baseUrl)),
      defaultModel: Value(_clean(provider.defaultModel)),
      priority: Value(provider.priority),
      enabled: Value(provider.enabled),
      dailyTokenCap: Value(provider.dailyTokenCap),
      dailyCostCap: Value(provider.dailyCostCap),
      aiConsented: Value(provider.aiConsented),
    );
    final id = provider.id;
    if (id == null) {
      final inserted = await db.into(db.llmProviders).insert(values);
      return provider.copyWith(id: inserted);
    }
    await (db.update(
      db.llmProviders,
    )..where((row) => row.id.equals(id))).write(values);
    return provider;
  }

  @override
  Future<void> deleteProvider(int id) => db.transaction(() async {
    await (db.delete(
      db.llmRoutes,
    )..where((row) => row.providerId.equals(id))).go();
    await (db.delete(
      db.llmUsage,
    )..where((row) => row.providerId.equals(id))).go();
    await (db.delete(db.llmProviders)..where((row) => row.id.equals(id))).go();
  });

  @override
  Future<void> setConsent(int providerId, bool granted) =>
      (db.update(db.llmProviders)..where((row) => row.id.equals(providerId)))
          .write(LlmProvidersCompanion(aiConsented: Value(granted)));

  @override
  Future<List<LlmRoute>> routes() async {
    final rows = await db.select(db.llmRoutes).get();
    return [
      for (final row in rows)
        if (LlmTask.values.asNameMap()[row.task] case final task?)
          LlmRoute(task: task, providerId: row.providerId, model: row.model),
    ];
  }

  @override
  Future<void> saveRoute(LlmRoute route) => db
      .into(db.llmRoutes)
      .insertOnConflictUpdate(
        LlmRoutesCompanion.insert(
          task: route.task.name,
          providerId: route.providerId,
          model: Value(route.model),
        ),
      );

  @override
  Future<void> clearRoute(LlmTask task) => (db.delete(
    db.llmRoutes,
  )..where((row) => row.task.equals(task.name))).go();

  @override
  Future<void> recordUsage({
    required int providerId,
    required LlmTask task,
    required LlmTokenUsage usage,
    required DateTime at,
  }) => db
      .into(db.llmUsage)
      .insert(
        LlmUsageCompanion.insert(
          providerId: providerId,
          task: task.name,
          inputTokens: Value(usage.input),
          cachedTokens: Value(usage.cached),
          outputTokens: Value(usage.output),
          createdAt: at,
        ),
      );

  @override
  Future<List<LlmTaskUsage>> usageFor(
    int providerId, {
    required DateTime since,
  }) async {
    final rows =
        await (db.select(db.llmUsage)..where(
              (row) =>
                  row.providerId.equals(providerId) &
                  row.createdAt.isBiggerOrEqualValue(since),
            ))
            .get();
    final totals = <LlmTask, LlmTokenUsage>{};
    for (final row in rows) {
      final task = LlmTask.values.asNameMap()[row.task];
      if (task == null) continue;
      final usage = LlmTokenUsage(
        input: row.inputTokens,
        cached: row.cachedTokens,
        output: row.outputTokens,
      );
      totals[task] = (totals[task] ?? LlmTokenUsage.zero) + usage;
    }
    return [
      for (final entry in totals.entries)
        LlmTaskUsage(task: entry.key, usage: entry.value),
    ];
  }

  @override
  Future<String?> cached(LlmCacheKey key) async {
    final row =
        await (db.select(db.decoyCache)..where(
              (row) =>
                  row.word.equals(key.word) &
                  row.reading.equals(key.reading) &
                  row.lang.equals(key.lang),
            ))
            .getSingleOrNull();
    return row?.payload;
  }

  @override
  Future<void> cache(LlmCacheKey key, String payload) => db
      .into(db.decoyCache)
      .insertOnConflictUpdate(
        DecoyCacheCompanion.insert(
          word: key.word,
          reading: key.reading,
          lang: key.lang,
          payload: payload,
        ),
      );

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  LlmProvider _toProvider(LlmProviderRow row) => LlmProvider(
    id: row.id,
    type:
        LlmProviderType.values.asNameMap()[row.type] ?? LlmProviderType.custom,
    label: row.label,
    baseUrl: row.baseUrl,
    // Anthropic retired this former default; fall back to the current one.
    defaultModel:
        row.type == LlmProviderType.anthropic.name &&
            row.defaultModel == 'claude-3-5-haiku-latest'
        ? null
        : row.defaultModel,
    priority: row.priority,
    enabled: row.enabled,
    dailyTokenCap: row.dailyTokenCap,
    dailyCostCap: row.dailyCostCap,
    aiConsented: row.aiConsented,
  );
}
