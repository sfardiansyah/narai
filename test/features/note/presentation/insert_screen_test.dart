import 'dart:async';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/features/llm/data/llm_repository.dart';
import 'package:narai/features/llm/domain/llm.dart';
import 'package:narai/features/llm/domain/repositories.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/presentation/insert_screen.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/core/di/providers.dart';

import '../../../support/fake_entry_repository.dart';
import '../../../support/fake_llm_client.dart';

const _kanjiField = Key('entry.kanji');
const _readingField = Key('entry.reading');
const _glossField = Key('entry.gloss');
const _kanjiEnabledField = Key('entry.kanjiEnabled');
const _saveButton = Key('entry.save');
const _suggestButton = Key('entry.suggest');
const _acceptSuggestionButton = Key('entry.acceptSuggestion');
const _suggestionCard = Key('entry.suggestion');

void main() {
  final deck = Deck(
    id: 1,
    name: 'Test deck',
    language: GlossLanguage.id,
    enabledDirections: allCardDirections.toSet(),
    createdAt: DateTime.utc(2026, 12, 8),
  );

  Widget app({
    ReadingSource source = const FakeReadingSource(),
    FakeEntryRepository? entries,
    LlmClient? llm,
    LlmRepository? llmRepository,
  }) => ProviderScope(
    overrides: [
      readingSourceProvider.overrideWithValue(source),
      entryRepositoryProvider.overrideWithValue(
        entries ?? FakeEntryRepository(),
      ),
      if (llm != null) llmClientProvider.overrideWithValue(llm),
      if (llmRepository != null)
        llmRepositoryProvider.overrideWithValue(llmRepository),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('id'),
      home: InsertScreen(deck: deck),
    ),
  );

  String textOf(WidgetTester tester, Key key) =>
      tester.widget<TextField>(find.byKey(key)).controller!.text;

  testWidgets('typing a kanji word suggests its Reading and part of speech', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('ねこ · kata benda · JLPT N5'), findsOneWidget);
    expect(find.text('cat'), findsOneWidget);
  });

  testWidgets('a word absent from the dictionary shows a clear empty result', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '犬');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada di kamus.'), findsOneWidget);
  });

  testWidgets('part-of-speech tags are grouped into a learner category', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '食べる');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('たべる · kata kerja · JLPT N5'), findsOneWidget);
  });

  testWidgets('a dictionary read failure shows an error instead of crashing', (
    tester,
  ) async {
    await tester.pumpWidget(app(source: const FailingReadingSource()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Kamus gagal dimuat.'), findsOneWidget);
  });

  testWidgets('a lookup before the download finishes asks for a Reading', (
    tester,
  ) async {
    final entries = FakeEntryRepository();
    await tester.pumpWidget(
      app(source: const NotReadyReadingSource(), entries: entries),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '犬');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(
      find.text('Kamus sedang diunduh. Ketik bacaan sendiri dulu.'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(_readingField), 'いぬ');
    await tester.enterText(find.byKey(_glossField), 'anjing');
    await tester.pump();
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    expect(entries.entries.single.reading, 'いぬ');
    expect(entries.cardsFor(entries.entries.single.id), hasLength(6));
  });

  testWidgets('a dictionary word prefills an editable Reading', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(textOf(tester, _readingField), 'ねこ');

    await tester.enterText(find.byKey(_readingField), 'ねこちゃん');
    expect(textOf(tester, _readingField), 'ねこちゃん');
  });

  testWidgets('tapping a suggestion fills the spelling and Reading', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), 'ねこ');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('猫'));
    await tester.pumpAndSettle();

    expect(textOf(tester, _kanjiField), '猫');
    expect(textOf(tester, _readingField), 'ねこ');
    expect(textOf(tester, _glossField), isEmpty);
  });

  testWidgets('a typed Gloss survives picking a suggestion', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), 'ねこ');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_glossField), 'kucing rumahan');

    await tester.tap(find.text('猫'));
    await tester.pumpAndSettle();

    expect(textOf(tester, _glossField), 'kucing rumahan');
  });

  testWidgets('saving a dictionary word creates six Cards', (tester) async {
    final entries = FakeEntryRepository();
    await tester.pumpWidget(app(entries: entries));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_glossField), 'kucing');
    await tester.pump();
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    expect(entries.entries, hasLength(1));
    expect(entries.entries.single.kanji, '猫');
    expect(entries.entries.single.reading, 'ねこ');
    expect(entries.entries.single.gloss, 'kucing');
    expect(entries.cardsFor(entries.entries.single.id), hasLength(6));
  });

  testWidgets('a word missing from the dictionary requires a Reading', (
    tester,
  ) async {
    final entries = FakeEntryRepository();
    await tester.pumpWidget(app(entries: entries));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '犬');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_glossField), 'anjing');
    await tester.pump();
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    expect(entries.entries, isEmpty);

    await tester.enterText(find.byKey(_readingField), 'いぬ');
    await tester.pump();
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    expect(entries.entries.single.kanji, '犬');
    expect(entries.entries.single.reading, 'いぬ');
    expect(entries.cardsFor(entries.entries.single.id), hasLength(6));
  });

  testWidgets('a new dictionary word replaces a manual Reading edit', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_readingField), 'ねこちゃん');

    await tester.enterText(find.byKey(_kanjiField), '食べる');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(textOf(tester, _readingField), 'たべる');
  });

  testWidgets('typing a kana Reading prefills the Reading field', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), 'ねこ');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(textOf(tester, _readingField), 'ねこ');
  });

  testWidgets('a pending lookup cannot overwrite a tapped suggestion', (
    tester,
  ) async {
    final source = PendingReadingSource();
    await tester.pumpWidget(app(source: source));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '食べる');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('猫'));
    await tester.pump();

    source.release();
    await tester.pumpAndSettle();

    expect(textOf(tester, _kanjiField), '猫');
    expect(textOf(tester, _readingField), 'ねこ');
  });

  testWidgets('lookup waits 200 ms after typing stops', (tester) async {
    final source = CountingReadingSource();
    await tester.pumpWidget(app(source: source));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 199));
    expect(source.calls, 0);

    await tester.pump(const Duration(milliseconds: 1));
    expect(source.calls, 1);
  });

  testWidgets('a composing IME does not trigger a lookup', (tester) async {
    final source = CountingReadingSource();
    await tester.pumpWidget(app(source: source));
    await tester.pumpAndSettle();

    await tester.showKeyboard(find.byKey(_kanjiField));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'ねこ',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(source.calls, 0);

    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '猫',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(source.calls, 1);
  });

  testWidgets('confirming kana unchanged looks it up once', (tester) async {
    final source = CountingReadingSource();
    await tester.pumpWidget(app(source: source));
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byKey(_kanjiField));
    const typed = TextEditingValue(
      text: 'ねこ',
      selection: TextSelection.collapsed(offset: 2),
      composing: TextRange(start: 0, end: 2),
    );
    tester.testTextInput.updateEditingValue(typed);
    await tester.pump(const Duration(milliseconds: 300));
    expect(source.calls, 0);

    // The IME commits the same text: only the composing range changes.
    tester.testTextInput.updateEditingValue(
      typed.copyWith(composing: TextRange.empty),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(source.calls, 1);
  });

  testWidgets('tapping a suggestion while composing keeps the selection', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '猫た',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 1, end: 2),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('猫'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(textOf(tester, _kanjiField), '猫');
    expect(textOf(tester, _readingField), 'ねこ');
  });

  testWidgets(
    'picking a candidate fills POS, writing type and the gloss hint',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(_kanjiField), 'た');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('沢山'));
      await tester.pumpAndSettle();

      expect(find.text('Kelas kata: kata benda, kata sifat'), findsOneWidget);
      expect(find.text('Biasanya kana'), findsOneWidget);
      expect(find.text('a lot'), findsOneWidget);
    },
  );

  testWidgets('a usually-kana word saves two Cards and can add kanji', (
    tester,
  ) async {
    final entries = FakeEntryRepository();
    await tester.pumpWidget(app(entries: entries));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), 'た');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('沢山'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_glossField), 'banyak');
    await tester.tap(find.byKey(_kanjiEnabledField));
    await tester.pump();
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    final saved = entries.entries.single;
    expect(entries.cardsFor(saved.id), hasLength(6));
  });

  testWidgets('manual meaning decoys are saved with the Entry', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entries = FakeEntryRepository();
    await tester.pumpWidget(app(entries: entries));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_glossField), 'kucing');
    await tester.tap(find.byKey(const Key('entry.decoys')));
    await tester.pump();
    for (var index = 0; index < 3; index++) {
      await tester.enterText(find.byKey(decoyField(index)), 'pengecoh $index');
    }
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    expect(entries.decoys[entries.entries.single.id], [
      'pengecoh 0',
      'pengecoh 1',
      'pengecoh 2',
    ]);
  });

  testWidgets('a rejected decoy keeps the form open and names it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entries = FakeEntryRepository();
    await tester.pumpWidget(app(entries: entries));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_glossField), 'kucing');
    await tester.tap(find.byKey(const Key('entry.decoys')));
    await tester.pump();
    await tester.enterText(find.byKey(decoyField(0)), 'kucingan');
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    expect(entries.entries, isEmpty);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.textContaining('kucingan'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('at most ten candidates are shown and exact matches come first', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app(source: ManyReadingSource()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    final suggestions = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .toList();
    expect(suggestions, hasLength(10));
    expect((suggestions.first.title! as Text).data, '猫');
  });

  testWidgets('a duplicate word shows a message and is not saved', (
    tester,
  ) async {
    final entries = FakeEntryRepository();
    await entries.add(
      deck.id,
      const Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      ),
      const [],
      DateTime.now(),
    );
    await tester.pumpWidget(app(entries: entries));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_glossField), 'kucing');
    await tester.pump();
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    expect(find.text('Kata ini sudah ada di dek.'), findsOneWidget);
    expect(entries.entries, hasLength(1));
  });

  testWidgets('Suggest with AI shows the Gloss, example and furigana', (
    tester,
  ) async {
    final client = FakeLlmClient(_enrichJson);
    await tester.pumpWidget(app(llm: client));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(_suggestButton),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(_suggestButton));
    await tester.pumpAndSettle();

    expect(find.byKey(_suggestionCard), findsOneWidget);
    expect(find.text('kucing'), findsOneWidget);
    expect(find.text('まいにち'), findsOneWidget);
    expect(find.text('bermain dengan kucing setiap hari'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('まいにち')).dy,
      lessThan(tester.getTopLeft(find.text('毎日')).dy),
    );
    expect(client.last?.task, LlmTask.enrich);
    expect(textOf(tester, _glossField), isEmpty);
  });

  testWidgets('Suggest asks for AI consent before the first call', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = DriftLlmRepository(db);
    final saved = await repository.saveProvider(
      const LlmProvider(
        type: LlmProviderType.deepseek,
        label: 'DeepSeek',
        defaultModel: 'deepseek-flash',
      ),
    );
    final client = ConsentLlmClient(saved.id!);
    await tester.pumpWidget(app(llm: client, llmRepository: repository));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(_suggestButton),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(_suggestButton));
    await tester.pumpAndSettle();

    expect(find.text('Izinkan AI?'), findsOneWidget);
    await tester.tap(find.text('Setuju'));
    await tester.pumpAndSettle();

    expect(find.byKey(_suggestionCard), findsOneWidget);
    expect((await repository.providers()).single.aiConsented, isTrue);
  });

  testWidgets('accepting a suggestion fills the Gloss and empty decoys', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final client = FakeLlmClient(_enrichJson);
    await tester.pumpWidget(app(llm: client));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry.decoys')));
    await tester.pump();
    await tester.enterText(find.byKey(decoyField(0)), 'pengecoh manual');

    await tester.ensureVisible(find.byKey(_suggestButton));
    await tester.tap(find.byKey(_suggestButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_acceptSuggestionButton));
    await tester.pumpAndSettle();

    expect(textOf(tester, _glossField), 'kucing');
    expect(textOf(tester, decoyField(0)), 'pengecoh manual');
    expect(textOf(tester, decoyField(1)), 'anjing');
    expect(textOf(tester, decoyField(2)), 'burung');
  });

  testWidgets('accepting keeps a typed Gloss and fills the decoys', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final client = FakeLlmClient(_enrichJson);
    await tester.pumpWidget(app(llm: client));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_glossField), 'arti sendiri');
    expect(find.byKey(decoyField(0)), findsNothing);

    await tester.ensureVisible(find.byKey(_suggestButton));
    await tester.tap(find.byKey(_suggestButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_acceptSuggestionButton));
    await tester.pumpAndSettle();

    expect(textOf(tester, _glossField), 'arti sendiri');
    expect(textOf(tester, decoyField(0)), 'anjing');
    expect(textOf(tester, decoyField(1)), 'burung');
    expect(textOf(tester, decoyField(2)), 'ikan');
  });

  testWidgets(
    'saving an accepted suggestion keeps its example and translation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final entries = FakeEntryRepository();
      final client = FakeLlmClient(_enrichJson);
      await tester.pumpWidget(app(entries: entries, llm: client));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(_kanjiField), '猫');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(_suggestButton));
      await tester.tap(find.byKey(_suggestButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_acceptSuggestionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_saveButton));
      await tester.pumpAndSettle();

      final saved = entries.entries.single;
      expect(saved.gloss, 'kucing');
      expect(saved.exampleJa, '毎日猫と遊ぶ。');
      expect(saved.exampleTr, 'bermain dengan kucing setiap hari');
    },
  );

  testWidgets('a failed suggestion leaves the manual flow intact', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entries = FakeEntryRepository();
    final client = FakeLlmClient(_enrichJson)
      ..error = const LlmFailure(LlmFailureKind.network, 'offline');
    await tester.pumpWidget(app(entries: entries, llm: client));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_glossField), 'kucing manual');
    await tester.tap(find.byKey(const Key('entry.decoys')));
    await tester.pump();
    await tester.enterText(find.byKey(decoyField(0)), 'burung');

    await tester.ensureVisible(find.byKey(_suggestButton));
    await tester.tap(find.byKey(_suggestButton));
    await tester.pumpAndSettle();

    expect(
      find.text('AI sedang tidak tersedia. Coba lagi atau ketik arti sendiri.'),
      findsOneWidget,
    );
    expect(textOf(tester, _glossField), 'kucing manual');
    expect(textOf(tester, decoyField(0)), 'burung');
    expect(find.byKey(_suggestionCard), findsNothing);

    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();
    expect(entries.entries.single.gloss, 'kucing manual');
  });

  testWidgets('a suggestion failure explains actionable problems', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final (kind, message) in [
      (
        LlmFailureKind.capped,
        'Batas harian penyedia AI sudah tercapai. Coba lagi besok atau ketik arti sendiri.',
      ),
      (
        LlmFailureKind.auth,
        'Penyedia AI tidak dapat digunakan. Periksa pengaturannya, atau ketik arti sendiri.',
      ),
    ]) {
      final client = FakeLlmClient(_enrichJson)
        ..error = LlmFailure(kind, 'failed');
      await tester.pumpWidget(app(llm: client));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(_kanjiField), '猫');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(_suggestButton));
      await tester.tap(find.byKey(_suggestButton));
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget, reason: kind.name);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  testWidgets('changing the word keeps typed text and drops AI text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app(llm: FakeLlmClient(_enrichJson)));
    await tester.pumpAndSettle();

    Future<void> type(Key key, String text) async {
      await tester.enterText(find.byKey(key), text);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    await type(_kanjiField, '猫');
    await tester.tap(find.byKey(const Key('entry.decoys')));
    await tester.pump();
    await type(decoyField(0), 'pengecoh manual');
    await tester.tap(find.byKey(_suggestButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_acceptSuggestionButton));
    await tester.pumpAndSettle();
    expect(textOf(tester, _glossField), 'kucing');

    await type(_kanjiField, '食べる');
    expect(textOf(tester, _glossField), isEmpty);
    expect(textOf(tester, decoyField(0)), 'pengecoh manual');
    expect(textOf(tester, decoyField(1)), isEmpty);

    await type(_glossField, 'makan');
    await type(_kanjiField, '猫');
    expect(textOf(tester, _glossField), 'makan');
  });

  testWidgets('save and add another empties the form for the next word', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final entries = FakeEntryRepository();
    await tester.pumpWidget(app(entries: entries));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_glossField), 'kucing');
    await tester.pump();
    await tester.tap(find.byKey(const Key('entry.saveAndAdd')));
    await tester.pumpAndSettle();

    expect(entries.entries.single.kanji, '猫');
    expect(find.text('猫 tersimpan.'), findsOneWidget);
    // The message must not cover the buttons for the next word.
    expect(
      tester.getRect(find.byType(SnackBar)).bottom,
      lessThanOrEqualTo(
        tester.getRect(find.byKey(const Key('entry.saveAndAdd'))).top,
      ),
    );
    for (final field in [_kanjiField, _readingField, _glossField]) {
      expect(textOf(tester, field), isEmpty);
    }
    expect(
      tester.widget<TextField>(find.byKey(_kanjiField)).focusNode!.hasFocus,
      isTrue,
    );
  });

  testWidgets('both save buttons stay above the keyboard at 2x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    for (final key in [_saveButton, const Key('entry.saveAndAdd')]) {
      expect(tester.getRect(find.byKey(key)).bottom, lessThanOrEqualTo(460));
    }
    expect(find.byKey(_kanjiField).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the save bar never covers the form in landscape', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(890, 411);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byKey(_saveButton).hitTestable(), findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 261);
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byKey(_kanjiField));
    expect(field.top, lessThan(150));
    expect(find.byKey(_kanjiField).hitTestable(), findsOneWidget);
    expect(
      tester.getRect(find.byKey(_saveButton)).top,
      greaterThanOrEqualTo(150),
    );

    // Closing the keyboard brings the buttons back.
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(find.byKey(_saveButton).hitTestable(), findsOneWidget);
  });

  testWidgets('Next moves from the word to its Reading and Gloss', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    bool focused(Key key) =>
        tester.widget<TextField>(find.byKey(key)).focusNode!.hasFocus;
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(focused(_readingField), isTrue);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(focused(_glossField), isTrue);
  });

  testWidgets('a suggestion for a previous word is discarded', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final client = PendingLlmClient();
    await tester.pumpWidget(app(llm: client));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(_kanjiField), '猫');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(_suggestButton));
    await tester.tap(find.byKey(_suggestButton));
    await tester.pump();

    await tester.enterText(find.byKey(_kanjiField), '食べる');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    client.finish(_enrichJson);
    await tester.pumpAndSettle();

    expect(find.byKey(_suggestionCard), findsNothing);
    expect(textOf(tester, _glossField), isEmpty);
  });
}

const _enrichJson =
    '{"gloss":"kucing",'
    '"example":[["毎日","まいにち"],["猫","ねこ"],["と遊ぶ。",""]],'
    '"translation":"bermain dengan kucing setiap hari",'
    '"decoys":["anjing","burung","ikan","kuda","sapi"]}';

class PendingLlmClient implements LlmClient {
  final _pending = Completer<LlmResponse>();

  void finish(String text) =>
      _pending.complete(LlmResponse(text: text, model: 'fake'));

  @override
  Future<LlmResponse> complete(LlmRequest request) => _pending.future;
}

class ConsentLlmClient implements LlmClient {
  ConsentLlmClient(this.providerId);

  final int providerId;
  var calls = 0;

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    if (calls++ == 0) {
      throw LlmFailure(
        LlmFailureKind.consentRequired,
        'consent required',
        providerId: providerId,
      );
    }
    return const LlmResponse(text: _enrichJson, model: 'fake');
  }
}

class FakeReadingSource implements ReadingSource {
  const FakeReadingSource();

  static const _cat = DictionaryWord(
    headword: '猫',
    reading: 'ねこ',
    partOfSpeech: ['n'],
    jlptLevel: 5,
    common: true,
    definition: 'cat',
  );

  static const _eat = DictionaryWord(
    headword: '食べる',
    reading: 'たべる',
    partOfSpeech: ['v1', 'vt'],
    jlptLevel: 5,
    common: true,
  );

  static const _lots = DictionaryWord(
    headword: '沢山',
    reading: 'たくさん',
    partOfSpeech: ['n', 'adj-na'],
    jlptLevel: 5,
    common: true,
    definition: 'a lot',
    uk: true,
  );

  @override
  Future<List<DictionaryWord>> search(String text) async => switch (text) {
    '猫' => const [_cat],
    'ねこ' => const [_cat],
    '食べる' => const [_eat],
    'た' => const [_lots],
    _ => const [],
  };

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}

class FailingReadingSource implements ReadingSource {
  const FailingReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async =>
      throw StateError('unreadable');

  @override
  Future<List<DictionaryWord>> homophones(String reading) async =>
      throw StateError('unreadable');
}

class NotReadyReadingSource implements ReadingSource {
  const NotReadyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async =>
      throw const DictionaryNotReady();

  @override
  Future<List<DictionaryWord>> homophones(String reading) async =>
      throw const DictionaryNotReady();
}

class PendingReadingSource implements ReadingSource {
  final _pending = Completer<void>();

  static const _cat = DictionaryWord(
    headword: '猫',
    reading: 'ねこ',
    partOfSpeech: ['n'],
    jlptLevel: 5,
    common: true,
    definition: 'cat',
  );

  static const _eat = DictionaryWord(
    headword: '食べる',
    reading: 'たべる',
    partOfSpeech: ['v1', 'vt'],
    jlptLevel: 5,
    common: true,
  );

  void release() => _pending.complete();

  @override
  Future<List<DictionaryWord>> search(String text) async {
    if (text == '食べる') {
      await _pending.future;
      return const [_eat];
    }
    return text == '猫' ? const [_cat] : const [];
  }

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}

class CountingReadingSource implements ReadingSource {
  int calls = 0;

  @override
  Future<List<DictionaryWord>> search(String text) async {
    calls++;
    return const [];
  }

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}

class ManyReadingSource implements ReadingSource {
  const ManyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => [
    for (var index = 0; index < 11; index++)
      DictionaryWord(
        headword: '猫$index',
        reading: 'ねこ$index',
        partOfSpeech: const ['n'],
      ),
    const DictionaryWord(
      headword: '猫',
      reading: 'ねこ',
      partOfSpeech: ['n'],
      common: true,
    ),
  ];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}
