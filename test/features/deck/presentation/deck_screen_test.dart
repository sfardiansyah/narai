import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seikai/features/note/domain/card.dart';
import 'package:seikai/features/dictionary/domain/dictionary.dart';
import 'package:seikai/features/note/domain/entry.dart';
import 'package:seikai/features/deck/domain/deck.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/features/deck/data/deck_repository.dart';
import 'package:seikai/features/note/data/entry_repository.dart';
import 'package:seikai/features/review/data/review_repository.dart';
import 'package:seikai/features/review/data/study_repository.dart';
import 'package:seikai/features/settings/data/settings_repository.dart';
import 'package:seikai/core/router/app.dart';
import 'package:seikai/features/deck/presentation/deck_screen.dart';
import 'package:seikai/core/l10n/app_localizations.dart';
import 'package:seikai/core/di/providers.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<void> showDeck(WidgetTester tester, Deck deck) async {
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
          readingSourceProvider.overrideWithValue(const _EmptyReadingSource()),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: DeckScreen(deck: deck),
          routes: seikaiRoutes(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<Deck> pumpDeck(
    WidgetTester tester, {
    String name = 'Test deck',
  }) async {
    final deck = await seedDeck(db, name: name);
    await showDeck(tester, deck);
    return deck;
  }

  testWidgets('the deck lists each Entry and its Cards', (tester) async {
    final entries = DriftEntryRepository(db);
    final deck = await seedDeck(db);
    final now = DateTime.now();
    const word = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    const bare = Entry(
      id: 0,
      kanji: 'きつね',
      reading: '',
      gloss: 'rubah',
      glossLanguage: GlossLanguage.id,
    );
    await entries.add(deck.id, word, materialiseCards(word), now);
    await entries.add(deck.id, bare, materialiseCards(bare), now);
    await showDeck(tester, deck);

    expect(find.text('猫'), findsOneWidget);
    expect(find.text('きつね'), findsOneWidget);
    expect(find.text('6 kartu'), findsOneWidget);
    expect(find.text('2 kartu'), findsOneWidget);
    expect(find.textContaining('bacaan → arti'), findsOneWidget);
    expect(find.text('kanji → arti · arti → kanji'), findsOneWidget);
  });

  testWidgets('an empty deck invites the user to add a word', (tester) async {
    await pumpDeck(tester);

    expect(
      find.text('Belum ada entri. Tambahkan kata untuk mulai.'),
      findsOneWidget,
    );
  });

  testWidgets('the review action shows due Cards', (tester) async {
    final deck = await seedReviewableEntry(db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: DeckScreen(deck: deck),
          routes: seikaiRoutes(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('猫'), findsOneWidget);
    expect(find.text('Pilih arti yang benar'), findsOneWidget);
  });

  testWidgets('directions saved in settings apply to the next Entry', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final deck = await seedDeck(db);
    await showDeck(tester, deck);

    await tester.tap(find.byKey(const Key('deck.menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengaturan dek'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kanji → bacaan'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('settings.save')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('deck.addEntry')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('entry.kanji')), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('entry.reading')), 'ねこ');
    await tester.enterText(find.byKey(const Key('entry.gloss')), 'kucing');
    await tester.pump();
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    expect(find.text('5 kartu'), findsOneWidget);
  });

  testWidgets('saving a word from the insert flow adds it to the deck', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await seedDeck(db);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          readingSourceProvider.overrideWithValue(const _EmptyReadingSource()),
        ],
        child: const SeikaiApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.addEntry')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('entry.kanji')), '犬');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('entry.reading')), 'いぬ');
    await tester.enterText(find.byKey(const Key('entry.gloss')), 'anjing');
    await tester.pump();
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    expect(find.text('犬'), findsOneWidget);
    expect(find.text('いぬ'), findsOneWidget);
    expect(find.text('6 kartu'), findsOneWidget);
  });
}

class _EmptyReadingSource implements ReadingSource {
  const _EmptyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}
