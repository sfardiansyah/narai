import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/decoy/domain/upgrade_decoy_pools.dart';
import 'package:narai/features/llm/data/llm_adapters.dart';
import 'package:narai/features/llm/data/llm_repository.dart';
import 'package:narai/features/llm/data/secure_key_store.dart';
import 'package:narai/features/llm/domain/llm_service.dart';
import 'package:narai/main.dart';

import 'support/fake_llm_client.dart';

void main() {
  testWidgets('a failed startup shows retry and recovers', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var attempts = 0;
    final upgrade = UpgradeDecoyPools(
      decoys: DriftDecoyRepository(db),
      llm: FakeLlmClient('{}'),
      readings: const _EmptyReadingSource(),
    );

    final llmRepository = DriftLlmRepository(db);
    final llmKeys = SecureLlmKeyStore();
    final llm = LlmService(
      repository: llmRepository,
      keys: llmKeys,
      adapterFor: adapterFor,
    );

    await tester.pumpWidget(
      StartupApp(
        open: () async {
          attempts++;
          if (attempts == 1) throw StateError('no storage');
          return (
            db: db,
            reading: const _EmptyReadingSource(),
            dictionary: null,
            reminders: null,
            llmRepository: llmRepository,
            llmKeys: llmKeys,
            llm: llm,
            upgrade: upgrade,
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load the card.'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Decks'), findsOneWidget);
    // Startup and the screens share one job, so no batch is sent twice.
    final container = ProviderScope.containerOf(
      tester.element(find.text('Decks')),
    );
    expect(container.read(upgradeDecoyPoolsProvider), same(upgrade));
    expect(container.read(llmClientProvider), same(llm));
  });
}

class _EmptyReadingSource implements ReadingSource {
  const _EmptyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}
