import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/llm/data/llm_repository.dart';
import 'package:narai/features/llm/domain/llm.dart';
import 'package:narai/features/llm/domain/repositories.dart';
import 'package:narai/features/llm/presentation/llm_providers_screen.dart';

import '../../../support/seed.dart';

class _FakeKeys implements LlmKeyStore {
  final Map<int, String> values = {};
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

class _FakeTester implements LlmConnectionTester {
  final List<LlmProvider> tested = [];
  final List<String> keys = [];

  @override
  Future<LlmResponse> test(LlmProvider provider, String apiKey) async {
    tested.add(provider);
    keys.add(apiKey);
    return const LlmResponse(text: 'OK', model: 'test-model');
  }
}

void main() {
  late AppDatabase db;
  late DriftLlmRepository repository;
  late _FakeKeys keys;
  late _FakeTester connection;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftLlmRepository(db);
    keys = _FakeKeys();
    connection = _FakeTester();
  });

  tearDown(() => db.close());

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          llmRepositoryProvider.overrideWithValue(repository),
          llmKeyStoreProvider.overrideWithValue(keys),
          llmConnectionTesterProvider.overrideWithValue(connection),
          decoyRepositoryProvider.overrideWithValue(DriftDecoyRepository(db)),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: const [Locale('id'), Locale('en')],
          home: const LlmProvidersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('adds, tests and deletes a provider', (tester) async {
    await pumpScreen(tester);

    expect(
      find.text('No providers yet. Add one to generate meaning decoys.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('llm.add')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('llm.label')), 'My DeepSeek');
    await tester.enterText(find.byKey(const Key('llm.key')), 'sk-secret');
    await tester.scrollUntilVisible(
      find.byKey(const Key('llm.test')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('llm.test')));
    await tester.pumpAndSettle();

    expect(find.text('Allow AI?'), findsOneWidget);
    expect(find.textContaining('My DeepSeek'), findsWidgets);
    await tester.tap(find.text('Agree'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Connection OK: OK'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Connection OK: OK'), findsOneWidget);
    expect(keys.values.containsValue('sk-secret'), isFalse);
    expect(connection.tested.single.label, 'My DeepSeek');

    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();

    expect(find.text('My DeepSeek'), findsOneWidget);
    final stored = (await repository.providers()).single;
    expect(stored.label, 'My DeepSeek');
    expect(stored.type, LlmProviderType.deepseek);
    expect(stored.aiConsented, isTrue);
    expect(keys.values[stored.id], 'sk-secret');
    expect(await db.select(db.llmProviders).get(), hasLength(1));
    final rows = await db.customSelect('SELECT * FROM llm_providers').get();
    expect(
      rows
          .expand((row) => row.data.values)
          .map((value) => '$value')
          .any((value) => value.contains('sk-secret')),
      isFalse,
    );

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete provider').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete provider'));
    await tester.pumpAndSettle();

    expect(await repository.providers(), isEmpty);
    expect(keys.deleted, [stored.id]);
  });

  testWidgets('edits a label without exposing the saved key', (tester) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.anthropic,
        label: 'Old label',
        defaultModel: 'claude-3-5-haiku-latest',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await pumpScreen(tester);

    expect(find.text('A key is saved. Leave blank to keep it.'), findsNothing);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit provider'));
    await tester.pumpAndSettle();

    expect(
      find.text('A key is saved. Leave blank to keep it.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('llm.label')), 'New label');
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();

    expect(find.text('New label'), findsOneWidget);
    expect(keys.values[saved.id], 'sk-stored');
    final stored = (await repository.providers()).single;
    expect(stored.label, 'New label');
    expect(stored.aiConsented, isTrue);
  });

  testWidgets('saving a provider clears waiting upgrades, leaving does not', (
    tester,
  ) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.deepseek,
        label: 'Mine',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await seedReviewableEntry(db);
    await db
        .into(db.generationJobs)
        .insert(
          GenerationJobsCompanion.insert(
            entryId: 1,
            faces: 'gloss',
            attempts: const Value(13),
            status: const Value('failed'),
            nextRetryAt: Value(DateTime.now().add(const Duration(days: 3))),
          ),
        );
    Future<GenerationJobRow> job() => db.select(db.generationJobs).getSingle();
    await pumpScreen(tester);

    Future<void> openForm() async {
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit provider'));
      await tester.pumpAndSettle();
    }

    await openForm();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect((await job()).nextRetryAt, isNotNull);

    await openForm();
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();
    expect((await job()).nextRetryAt, isNull);
    expect((await job()).attempts, 0);
  });

  testWidgets('changing a provider type resets consent and asks again', (
    tester,
  ) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.anthropic,
        label: 'Old label',
        defaultModel: 'claude-3-5-haiku-latest',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await pumpScreen(tester);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit provider'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('llm.type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OpenAI').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();

    expect(find.text('Allow AI?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    final stored = (await repository.providers()).single;
    expect(stored.type, LlmProviderType.openai);
    expect(stored.aiConsented, isFalse);
    expect(keys.values[saved.id], 'sk-stored');
  });

  testWidgets('changing a custom endpoint resets consent and asks again', (
    tester,
  ) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.custom,
        label: 'Custom',
        baseUrl: 'https://old.example/v1',
        defaultModel: 'model',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await pumpScreen(tester);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit provider'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('llm.baseUrl')),
      'https://new.example/v1',
    );
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();

    expect(find.text('Allow AI?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    final stored = (await repository.providers()).single;
    expect(stored.baseUrl, 'https://new.example/v1');
    expect(stored.aiConsented, isFalse);
    expect(keys.values[saved.id], 'sk-stored');
  });

  testWidgets('a custom provider needs HTTPS outside private networks', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tester.tap(find.byKey(const Key('llm.add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('llm.costCap')), findsOneWidget);
    await tester.tap(find.byKey(const Key('llm.type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom (OpenAI-compatible)').last);
    await tester.pumpAndSettle();

    // The price is unknown, so a dollar cap could never trigger.
    expect(find.byKey(const Key('llm.costCap')), findsNothing);
    expect(find.byKey(const Key('llm.tokenCap')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('llm.model')), 'model');
    await tester.enterText(
      find.byKey(const Key('llm.baseUrl')),
      'http://llm.example/v1',
    );
    await tester.enterText(find.byKey(const Key('llm.key')), 'sk-secret');
    await tester.scrollUntilVisible(
      find.byKey(const Key('llm.test')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('llm.test')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Use an https:// address'), findsOneWidget);
    expect(connection.tested, isEmpty);

    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();
    expect(await repository.providers(), isEmpty);

    await tester.scrollUntilVisible(
      find.byKey(const Key('llm.baseUrl')),
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.byKey(const Key('llm.baseUrl')),
      'http://192.168.1.5:11434/v1',
    );
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agree'));
    await tester.pumpAndSettle();
    expect(
      (await repository.providers()).single.baseUrl,
      'http://192.168.1.5:11434/v1',
    );
    expect(find.textContaining('Today: 0 tokens'), findsOneWidget);
    expect(find.textContaining(r'$'), findsNothing);
  });

  testWidgets('testing a provider after an endpoint change asks again', (
    tester,
  ) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.anthropic,
        label: 'Consented',
        defaultModel: 'claude-3-5-haiku-latest',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await pumpScreen(tester);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit provider'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('llm.type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OpenAI').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('llm.test')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('llm.test')));
    await tester.pumpAndSettle();

    expect(find.text('Allow AI?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(connection.tested, isEmpty);
  });

  testWidgets('declining the consent notice saves the provider unconsented', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('llm.add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('llm.label')), 'No AI');
    await tester.enterText(find.byKey(const Key('llm.key')), 'sk-secret');
    await tester.tap(find.byKey(const Key('llm.save')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect((await repository.providers()).single.aiConsented, isFalse);
    expect(find.textContaining('AI consent off'), findsOneWidget);
  });

  testWidgets('revokes AI consent from the provider menu', (tester) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.deepseek,
        label: 'Consented',
        aiConsented: true,
      ),
    );
    keys.values[saved.id!] = 'sk-stored';
    await pumpScreen(tester);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revoke AI consent'));
    await tester.pumpAndSettle();

    expect((await repository.providers()).single.aiConsented, isFalse);
    expect(find.text('AI consent revoked.'), findsOneWidget);
    expect(find.textContaining('AI consent off'), findsOneWidget);
  });

  testWidgets('reopening the screen shows usage recorded meanwhile', (
    tester,
  ) async {
    final provider = await repository.saveProvider(
      const LlmProvider(type: LlmProviderType.deepseek, label: 'DeepSeek'),
    );
    await pumpScreen(tester);
    expect(find.textContaining('130 tokens'), findsNothing);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const SizedBox()),
    );
    await tester.pumpAndSettle();
    await repository.recordUsage(
      providerId: provider.id!,
      task: LlmTask.decoys,
      usage: const LlmTokenUsage(input: 100, output: 30),
      at: DateTime.now(),
    );
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LlmProvidersScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('130 tokens'), findsOneWidget);
  });

  testWidgets('shows today usage, estimated spend and a reached cap', (
    tester,
  ) async {
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.deepseek,
        label: 'Capped',
        dailyTokenCap: 10,
      ),
    );
    await repository.recordUsage(
      providerId: saved.id!,
      task: LlmTask.decoys,
      usage: const LlmTokenUsage(input: 100, cached: 20, output: 30),
      at: DateTime.now(),
    );

    await pumpScreen(tester);

    expect(find.textContaining('Today: 130 tokens'), findsOneWidget);
    expect(
      find.textContaining('<\$0.01 (estimate, default model)'),
      findsOneWidget,
    );
    expect(find.textContaining('Decoy generation'), findsOneWidget);
    expect(
      find.text('Daily cap reached. AI requests can resume tomorrow.'),
      findsOneWidget,
    );
  });
}
