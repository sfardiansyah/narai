import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';

import '../test/support/fake_llm_client.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('suggests multiple meanings with context and saves them', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final llm = FakeLlmClient(
      '{"gloss":"tenggelam (karena tidak bisa berenang); hanyut",'
      '"example":[["彼","かれ"],["は",""],["溺れた。",""]],'
      '"translation":"dia tenggelam.",'
      '"decoys":['
      '"tenggelam (karena berat); terbang",'
      '"anjing; burung","ikan; kuda","sapi; kambing"]}',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          readingSourceProvider.overrideWithValue(const _DrownReadingSource()),
          llmClientProvider.overrideWithValue(llm),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('deck.create')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('deck.name')), 'Device deck');
    await tester.tap(find.byKey(const Key('deck.language')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indonesian').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.save')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Device deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.addEntry')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('entry.kanji')), '溺れる');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('entry.suggest')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('entry.suggest')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry.suggest')));
    await tester.pumpAndSettle();

    expect(
      find.text('tenggelam (karena tidak bisa berenang); hanyut'),
      findsOneWidget,
    );
    expect(find.text('かれ'), findsOneWidget);
    expect(find.text('dia tenggelam.'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('かれ')).dy,
      lessThan(tester.getTopLeft(find.text('彼')).dy),
    );

    await tester.ensureVisible(find.byKey(const Key('entry.acceptSuggestion')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry.acceptSuggestion')));
    await tester.pumpAndSettle();

    final gloss = tester.widget<TextField>(
      find.byKey(const Key('entry.gloss')),
    );
    expect(
      gloss.controller!.text,
      'tenggelam (karena tidak bisa berenang); hanyut',
    );

    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();
    expect(find.text('溺れる'), findsOneWidget);
    expect(
      find.text('tenggelam (karena tidak bisa berenang); hanyut'),
      findsOneWidget,
    );
    expect(await db.select(db.cards).get(), hasLength(6));

    final entry = await db.select(db.entries).getSingle();
    final pool = await DriftDecoyRepository(db).poolFor(entry.id, Face.gloss);
    expect(pool?.decoys, [
      'tenggelam (karena berat); terbang',
      'anjing; burung',
      'ikan; kuda',
    ]);
  });
}

class _DrownReadingSource implements ReadingSource {
  const _DrownReadingSource();

  static const _word = DictionaryWord(
    headword: '溺れる',
    reading: 'おぼれる',
    partOfSpeech: ['v1', 'vi'],
    jlptLevel: 2,
    common: true,
    definition: 'to drown',
  );

  @override
  Future<List<DictionaryWord>> search(String text) async =>
      text == '溺れる' || text == 'おぼれる' ? const [_word] : const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}
