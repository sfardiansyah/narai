import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/core/di/providers.dart';
import 'package:seikai/core/router/app.dart';
import 'package:seikai/features/deck/data/deck_repository.dart';
import 'package:seikai/features/dictionary/domain/dictionary.dart';
import 'package:seikai/features/note/data/entry_repository.dart';
import 'package:seikai/features/review/data/review_repository.dart';
import 'package:seikai/features/review/data/study_repository.dart';
import 'package:seikai/features/settings/data/settings_repository.dart';

import '../test/support/fake_llm_client.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('suggests a Gloss with Furigana and saves it', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final llm = FakeLlmClient(
      '{"gloss":"kucing",'
      '"example":[["毎日","まいにち"],["猫","ねこ"],["と遊ぶ。",""]],'
      '"translation":"bermain dengan kucing setiap hari",'
      '"decoys":["anjing","burung","ikan","kuda","sapi"]}',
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
          readingSourceProvider.overrideWithValue(const _CatReadingSource()),
          llmClientProvider.overrideWithValue(llm),
        ],
        child: const SeikaiApp(),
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
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('entry.kanji')), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('entry.suggest')));
    await tester.tap(find.byKey(const Key('entry.suggest')));
    await tester.pumpAndSettle();

    expect(find.text('kucing'), findsOneWidget);
    expect(find.text('まいにち'), findsOneWidget);
    expect(find.text('bermain dengan kucing setiap hari'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('まいにち')).dy,
      lessThan(tester.getTopLeft(find.text('毎日')).dy),
    );

    await tester.tap(find.byKey(const Key('entry.acceptSuggestion')));
    await tester.pumpAndSettle();

    final gloss = tester.widget<TextField>(
      find.byKey(const Key('entry.gloss')),
    );
    expect(gloss.controller!.text, 'kucing');

    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();
    expect(find.text('猫'), findsOneWidget);
    expect(find.text('kucing'), findsOneWidget);
    expect(find.text('6 cards'), findsOneWidget);
  });
}

class _CatReadingSource implements ReadingSource {
  const _CatReadingSource();

  static const _cat = DictionaryWord(
    headword: '猫',
    reading: 'ねこ',
    partOfSpeech: ['n'],
    jlptLevel: 5,
    common: true,
    definition: 'cat',
  );

  @override
  Future<List<DictionaryWord>> search(String text) async =>
      text == '猫' || text == 'ねこ' ? const [_cat] : const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}
