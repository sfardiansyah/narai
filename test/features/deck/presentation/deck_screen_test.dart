import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/features/deck/presentation/deck_screen.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/theme/question_font.dart';
import 'package:narai/features/settings/domain/settings.dart';

import '../../../support/seed.dart';

class _LoadedFontController extends QuestionFontController {
  @override
  String? familyFor(QuestionFont setting) =>
      setting == QuestionFont.mincho ? minchoFontFamily : null;
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<void> showDeck(
    WidgetTester tester,
    Deck deck, {
    QuestionFontController? fontController,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          if (fontController != null)
            questionFontControllerProvider.overrideWithValue(fontController),
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          readingSourceProvider.overrideWithValue(const _EmptyReadingSource()),
          decoyRepositoryProvider.overrideWithValue(DriftDecoyRepository(db)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: DeckScreen(deck: deck),
          routes: naraiRoutes(),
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
    expect(await db.select(db.cards).get(), hasLength(8));
    expect(find.textContaining('→'), findsNothing);

    // Regenerating is one step away from the tile, not a bare icon on it.
    expect(find.text('Buat ulang pengecoh'), findsNothing);
    await tester.tap(find.byTooltip('Tindakan lain').first);
    await tester.pumpAndSettle();
    expect(find.text('Buat ulang pengecoh'), findsOneWidget);
    await tester.tap(find.text('Ubah entri'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entry.gloss')), findsOneWidget);
  });

  testWidgets('searching narrows the deck to matching Entries', (tester) async {
    final entries = DriftEntryRepository(db);
    final deck = await seedDeck(db);
    for (final (kanji, reading, gloss) in [
      ('猫', 'ねこ', 'kucing'),
      ('犬', 'いぬ', 'anjing'),
    ]) {
      final word = Entry(
        id: 0,
        kanji: kanji,
        reading: reading,
        gloss: gloss,
        glossLanguage: GlossLanguage.id,
      );
      await entries.add(deck.id, word, materialiseCards(word), DateTime.now());
    }
    await showDeck(tester, deck);
    final search = find.byKey(const Key('deck.search'));

    await tester.enterText(search, 'anjing');
    await tester.pump();
    expect(find.text('犬'), findsOneWidget);
    expect(find.text('猫'), findsNothing);

    // The filtered tile opens its own Entry, and the search survives the trip.
    await tester.tap(find.byTooltip('Tindakan lain'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah entri'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('entry.gloss')))
          .controller
          ?.text,
      'anjing',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('犬'), findsOneWidget);
    expect(find.text('猫'), findsNothing);

    await tester.enterText(search, 'burung');
    await tester.pump();
    expect(
      find.text('Tidak ada entri yang cocok dengan pencarianmu.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pump();
    expect(find.text('犬'), findsOneWidget);
    expect(find.text('猫'), findsOneWidget);
  });

  testWidgets('entry kanji and reading use the loaded question font', (
    tester,
  ) async {
    final entries = DriftEntryRepository(db);
    final deck = await seedDeck(db);
    const word = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    await entries.add(deck.id, word, materialiseCards(word), DateTime.now());
    final fontController = _LoadedFontController();
    addTearDown(fontController.dispose);

    await showDeck(tester, deck, fontController: fontController);

    expect(
      tester.widget<Text>(find.text('猫')).style?.fontFamily,
      minchoFontFamily,
    );
    expect(
      tester.widget<Text>(find.text('ねこ')).style?.fontFamily,
      minchoFontFamily,
    );
    final gloss = tester.widget<Text>(find.text('kucing'));
    final systemFamily = Theme.of(tester.element(find.text('kucing')))
        .textTheme
        .bodyLarge
        ?.fontFamily;
    expect(gloss.style?.fontFamily, systemFamily);
  });

  testWidgets('an empty deck invites the user to add a word', (tester) async {
    await pumpDeck(tester);

    expect(
      find.text('Belum ada entri. Tambahkan kata untuk mulai.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('deck.search')), findsNothing);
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
          routes: naraiRoutes(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('deck.startReview')));
    await tester.pumpAndSettle();

    expect(find.text('猫'), findsOneWidget);
    expect(find.text('Pilih arti yang benar'), findsOneWidget);
  });

  testWidgets('Review shows its due count and steps back at zero', (
    tester,
  ) async {
    final deck = await seedReviewableEntry(db);
    await showDeck(tester, deck);
    final review = find.byKey(const Key('deck.startReview'));
    final add = find.byKey(const Key('deck.addEntry'));
    Finder filled(Finder button) =>
        find.descendant(of: button, matching: find.byType(FilledButton));

    expect(find.text('Ulasan (1)'), findsOneWidget);
    expect(filled(review), findsOneWidget);
    expect(filled(add), findsNothing);

    // Answering the only due Card updates the button on return.
    await tester.tap(review);
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Ulasan'), findsOneWidget);
    expect(filled(review), findsNothing);
    expect(filled(add), findsOneWidget);

    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada kartu yang jatuh tempo.'), findsOneWidget);
  });

  testWidgets('a failed Entry says so and can be tried again', (tester) async {
    final deck = await seedReviewableEntry(db);
    await db
        .update(db.decoyPools)
        .write(
          const DecoyPoolsCompanion(
            items: Value('[]'),
            status: Value('failed'),
          ),
        );
    for (final (kanji, reading, gloss) in [
      ('犬', 'いぬ', 'anjing'),
      ('鳥', 'とり', 'burung'),
      ('魚', 'さかな', 'ikan'),
    ]) {
      final word = Entry(
        id: 0,
        kanji: kanji,
        reading: reading,
        gloss: gloss,
        glossLanguage: GlossLanguage.id,
      );
      await DriftEntryRepository(db)
          .add(deck.id, word, materialiseCards(word), DateTime.now());
    }
    await showDeck(tester, deck);
    expect(find.text('Sebagian pengecoh gagal dibuat.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('entry.retry.1')));
    await tester.pumpAndSettle();

    expect(find.text('Sebagian pengecoh gagal dibuat.'), findsNothing);
    final pool = await DriftDecoyRepository(db).poolFor(1, Face.gloss);
    expect(pool!.decoys, unorderedEquals(['anjing', 'burung', 'ikan']));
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

    expect(await db.select(db.cards).get(), hasLength(5));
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
        child: const NaraiApp(),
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
    expect(await db.select(db.cards).get(), hasLength(6));
  });
}

class _EmptyReadingSource implements ReadingSource {
  const _EmptyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}
