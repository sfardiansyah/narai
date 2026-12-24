import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/llm/data/llm_repository.dart';
import 'package:narai/features/llm/domain/llm.dart';

void main() {
  late AppDatabase db;
  late DriftLlmRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftLlmRepository(db);
  });

  tearDown(() => db.close());

  LlmProvider provider({
    String label = 'DeepSeek',
    int priority = 0,
    int? tokenCap,
    double? costCap,
  }) => LlmProvider(
    type: LlmProviderType.deepseek,
    label: label,
    defaultModel: 'deepseek-flash',
    priority: priority,
    dailyTokenCap: tokenCap,
    dailyCostCap: costCap,
  );

  test('provider settings round-trip and sort by priority', () async {
    final later = await repository.saveProvider(
      provider(label: 'Second', priority: 5, tokenCap: 100000, costCap: 1.5),
    );
    final earlier = await repository.saveProvider(
      provider(label: 'First', priority: 1),
    );

    final stored = await repository.providers();

    expect(stored.map((row) => row.label), ['First', 'Second']);
    expect(stored.last.id, later.id);
    expect(stored.last.dailyTokenCap, 100000);
    expect(stored.last.dailyCostCap, 1.5);
    expect(stored.first.id, earlier.id);
    expect(stored.first.dailyTokenCap, isNull);
  });

  test('a saved retired Anthropic default uses the current model', () async {
    await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.anthropic,
        label: 'Anthropic',
        defaultModel: 'claude-3-5-haiku-latest',
      ),
    );

    expect((await repository.providers()).single.model, 'claude-haiku-5-5');
  });

  test('consent is stored per provider and can be revoked', () async {
    final first = await repository.saveProvider(provider(label: 'First'));
    final second = await repository.saveProvider(provider(label: 'Second'));

    await repository.setConsent(first.id!, true);

    expect((await repository.providers()).first.aiConsented, isTrue);
    expect((await repository.providers()).last.aiConsented, isFalse);

    await repository.setConsent(first.id!, false);

    expect((await repository.providers()).first.aiConsented, isFalse);
    expect(second.id, isNotNull);
  });

  test('updating a provider can clear its caps', () async {
    final saved = await repository.saveProvider(
      provider(tokenCap: 500, costCap: 2),
    );

    await repository.saveProvider(
      saved.copyWith(clearTokenCap: true, clearCostCap: true),
    );

    final stored = (await repository.providers()).single;
    expect(stored.dailyTokenCap, isNull);
    expect(stored.dailyCostCap, isNull);
  });

  test('usage is summed per task since the requested day', () async {
    final saved = await repository.saveProvider(provider());
    final at = DateTime(2026, 12, 12, 9);
    await repository.recordUsage(
      providerId: saved.id!,
      task: LlmTask.decoys,
      usage: const LlmTokenUsage(input: 100, cached: 20, output: 30),
      at: at,
    );
    await repository.recordUsage(
      providerId: saved.id!,
      task: LlmTask.decoys,
      usage: const LlmTokenUsage(input: 50, cached: 5, output: 10),
      at: at.add(const Duration(hours: 1)),
    );
    await repository.recordUsage(
      providerId: saved.id!,
      task: LlmTask.verify,
      usage: const LlmTokenUsage(input: 10, output: 2),
      at: at,
    );
    await repository.recordUsage(
      providerId: saved.id!,
      task: LlmTask.verify,
      usage: const LlmTokenUsage(input: 999, output: 999),
      at: at.subtract(const Duration(days: 1)),
    );

    final usage = await repository.usageFor(
      saved.id!,
      since: DateTime(2026, 12, 12),
    );

    final decoys = usage.singleWhere((row) => row.task == LlmTask.decoys);
    expect(decoys.usage.input, 150);
    expect(decoys.usage.cached, 25);
    expect(decoys.usage.output, 40);
    final verify = usage.singleWhere((row) => row.task == LlmTask.verify);
    expect(verify.usage.input, 10);
    expect(verify.usage.output, 2);
  });

  test('routes are upserted per task and cleared', () async {
    final saved = await repository.saveProvider(provider());

    await repository.saveRoute(
      LlmRoute(task: LlmTask.verify, providerId: saved.id!, model: 'cheap'),
    );
    await repository.saveRoute(
      LlmRoute(task: LlmTask.verify, providerId: saved.id!, model: 'cheaper'),
    );

    var routes = await repository.routes();
    expect(routes, hasLength(1));
    expect(routes.single.model, 'cheaper');

    await repository.clearRoute(LlmTask.verify);
    routes = await repository.routes();
    expect(routes, isEmpty);
  });

  test('deleting a provider also removes its routes and usage', () async {
    final saved = await repository.saveProvider(provider());
    await repository.saveRoute(
      LlmRoute(task: LlmTask.decoys, providerId: saved.id!),
    );
    await repository.recordUsage(
      providerId: saved.id!,
      task: LlmTask.decoys,
      usage: const LlmTokenUsage(input: 1),
      at: DateTime(2026, 12, 12),
    );

    await repository.deleteProvider(saved.id!);

    expect(await repository.providers(), isEmpty);
    expect(await repository.routes(), isEmpty);
    expect(
      await repository.usageFor(saved.id!, since: DateTime(2026, 12, 12)),
      isEmpty,
    );
  });

  test('cached payloads round-trip by word, reading and language', () async {
    const key = LlmCacheKey(word: '猫', reading: 'ねこ', lang: 'id');
    const other = LlmCacheKey(word: '猫', reading: 'ねこ', lang: 'en');

    await repository.cache(key, '{"decoys":[]}');

    expect(await repository.cached(key), '{"decoys":[]}');
    expect(await repository.cached(other), isNull);
  });
}
