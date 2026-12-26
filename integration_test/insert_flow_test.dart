import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/core/di/providers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('creates a Deck, then inserts a word and lists its six cards', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    const dictionary = _CatReadingSource();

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
          readingSourceProvider.overrideWithValue(dictionary),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No decks yet. Create one to get started.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('deck.create')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('deck.name')), 'My deck');
    await tester.tap(find.byKey(const Key('deck.language')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indonesian').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.save')));
    await tester.pumpAndSettle();

    expect(find.text('My deck'), findsOneWidget);
    await tester.tap(find.text('My deck'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('deck.addEntry')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('entry.kanji')), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    final reading = tester.widget<TextField>(
      find.byKey(const Key('entry.reading')),
    );
    expect(reading.controller!.text, 'ねこ');
    final gloss = tester.widget<TextField>(
      find.byKey(const Key('entry.gloss')),
    );
    expect(gloss.controller!.text, isEmpty);

    await tester.enterText(find.byKey(const Key('entry.gloss')), 'kucing');
    await tester.pump();
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    expect(find.text('猫'), findsOneWidget);
    expect(await db.select(db.cards).get(), hasLength(6));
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
