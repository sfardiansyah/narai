import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/decoy/data/decoy_repository.dart';
import 'package:narai/features/decoy/domain/decoy_pool.dart';
import 'package:narai/features/dictionary/domain/dictionary.dart';
import 'package:narai/features/llm/domain/llm.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/note/presentation/edit_entry_screen.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  testWidgets(
    'editing fields and a Decoy Pool saves both, marking the pool manual',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final deck = await seedDeck(db);
      final entries = DriftEntryRepository(db);
      const word = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
        partOfSpeech: ['n'],
      );
      final saved = await entries.add(
        deck.id,
        word,
        materialiseCards(word),
        DateTime.now(),
        manualDecoys: const ['anjing', 'burung', 'ikan'],
      );
      final decoys = DriftDecoyRepository(db);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
            settingsRepositoryProvider.overrideWithValue(
              DriftSettingsRepository(db),
            ),
            entryRepositoryProvider.overrideWithValue(entries),
            decoyRepositoryProvider.overrideWithValue(decoys),
            studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
            reviewRepositoryProvider.overrideWithValue(
              DriftReviewRepository(db),
            ),
            readingSourceProvider.overrideWithValue(const _NoReadings()),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('id'),
            home: EditEntryScreen(deck: deck, entry: saved),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('entry.gloss')),
        'kucing rumahan',
      );
      await tester.enterText(
        find.byKey(const Key('entry.partOfSpeech')),
        'n, adj-na',
      );
      await tester.enterText(find.byKey(const Key('entry.exampleJa')), '猫が寝る');
      await tester.enterText(
        find.byKey(const Key('entry.exampleTr')),
        'kucing tidur',
      );
      for (final (index, value) in const [
        (0, 'meja'),
        (1, 'kursi'),
        (2, 'pintu'),
      ]) {
        await tester.enterText(
          find.byKey(poolDecoyField(Face.gloss, index)),
          value,
        );
      }
      await tester.tap(find.byKey(const Key('entry.save')));
      await tester.pumpAndSettle();

      final stored = (await entries.all(deck.id)).single.entry;
      expect(stored.gloss, 'kucing rumahan');
      expect(stored.partOfSpeech, ['n', 'adj-na']);
      expect(stored.exampleJa, '猫が寝る');
      expect(stored.exampleTr, 'kucing tidur');
      final pool = (await decoys.poolFor(saved.id, Face.gloss))!;
      expect(pool.source, DecoySources.manual);
      expect(pool.decoys, ['meja', 'kursi', 'pintu']);
    },
  );

  testWidgets('the deck Entry tile opens the editor', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    final deck = await seedDeck(db);
    final entries = DriftEntryRepository(db);
    const word = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    await entries.add(deck.id, word, materialiseCards(word), DateTime.now());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
          entryRepositoryProvider.overrideWithValue(entries),
          decoyRepositoryProvider.overrideWithValue(DriftDecoyRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          readingSourceProvider.overrideWithValue(const _NoReadings()),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah entri'), findsWidgets);
    expect(find.byKey(const Key('entry.kanji')), findsOneWidget);

    // Nothing changed yet, so leaving needs no confirmation.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entry.kanji')), findsNothing);

    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('entry.gloss')), 'anjing');
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Buang perubahan?'), findsOneWidget);
    await tester.tap(find.text('Lanjut mengedit'));
    await tester.pumpAndSettle();
    expect(find.text('anjing'), findsOneWidget);

    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();
    expect(find.text('Buang perubahan?'), findsNothing);
    expect(find.byKey(const Key('entry.kanji')), findsNothing);
    expect(find.text('anjing'), findsOneWidget);
  });

  Future<_CandidateLlmClient> pumpUpgradeEditor(
    WidgetTester tester, {
    bool withLlm = true,
    List<String> manualDecoys = const [],
    bool readyPools = false,
    ({String status, List<String> items}) glossPool = (
      status: 'ready',
      items: const ['meja', 'kursi', 'pintu'],
    ),
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final deck = await seedDeck(db);
    final entries = DriftEntryRepository(db);
    const word = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
      partOfSpeech: ['n'],
    );
    final saved = await entries.add(
      deck.id,
      word,
      materialiseCards(word),
      DateTime.now(),
      manualDecoys: manualDecoys,
    );
    final decoys = DriftDecoyRepository(db);
    if (readyPools) {
      await db.delete(db.generationJobs).go();
      await db.delete(db.decoyPools).go();
      for (final (face, pool) in [
        (Face.kanji, (status: 'ready', items: ['犬', '鳥', '魚'])),
        (Face.reading, (status: 'ready', items: ['いぬ', 'とり', 'さかな'])),
        (Face.gloss, glossPool),
      ]) {
        await db
            .into(db.decoyPools)
            .insert(
              DecoyPoolsCompanion.insert(
                entryId: saved.id,
                face: face.name,
                items: jsonEncode(pool.items),
                status: Value(pool.status),
                source: const Value('manual'),
                updatedAt: DateTime.now(),
              ),
            );
      }
    }
    final llm = _CandidateLlmClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
          entryRepositoryProvider.overrideWithValue(entries),
          decoyRepositoryProvider.overrideWithValue(decoys),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          readingSourceProvider.overrideWithValue(const _NoReadings()),
          if (withLlm) llmClientProvider.overrideWithValue(llm),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: EditEntryScreen(deck: deck, entry: saved),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return llm;
  }

  final decoysToggle = find.byKey(const Key('entry.decoys'));
  final firstDecoy = find.byKey(poolDecoyField(Face.gloss, 0));

  testWidgets('healthy Decoys stay folded until opened or rejected', (
    tester,
  ) async {
    await pumpUpgradeEditor(tester, withLlm: false, readyPools: true);
    expect(firstDecoy, findsNothing);

    await tester.tap(decoysToggle);
    await tester.pump();
    await tester.enterText(firstDecoy, 'kucingan');
    await tester.tap(decoysToggle);
    await tester.pump();
    expect(firstDecoy, findsNothing);

    // Saving finds the bad Decoy inside the folded section.
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();
    expect(fieldText(tester, poolDecoyField(Face.gloss, 0)), 'kucingan');
  });

  for (final status in ['ready', 'failed']) {
    testWidgets('Decoys open for a $status pool that needs attention', (
      tester,
    ) async {
      await pumpUpgradeEditor(
        tester,
        withLlm: false,
        readyPools: true,
        glossPool: (
          status: status,
          items: status == 'failed'
              ? const ['meja', 'kursi', 'pintu']
              : const ['meja', 'kursi'],
        ),
      );
      expect(firstDecoy, findsOneWidget);
    });
  }

  testWidgets('an accepted suggestion shows the Decoys it changed', (
    tester,
  ) async {
    await pumpUpgradeEditor(tester, readyPools: true);
    expect(firstDecoy, findsNothing);
    await tester.tap(find.byKey(const Key('entry.suggest')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('entry.acceptSuggestion')));
    await tester.pump();
    expect(fieldText(tester, poolDecoyField(Face.gloss, 0)), 'anjing');
  });

  testWidgets('saving an edit schedules the LLM decoy upgrade', (tester) async {
    final llm = await pumpUpgradeEditor(tester);

    await tester.enterText(
      find.byKey(const Key('entry.gloss')),
      'kucing rumahan',
    );
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    expect(
      llm.requests.where((request) => request.task == LlmTask.decoys),
      isNotEmpty,
    );
  });

  testWidgets('a cleared Decoy is refilled on save', (tester) async {
    await pumpUpgradeEditor(tester, withLlm: false);
    await tester.tap(find.byKey(poolRegenerateButton(Face.reading)));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    final field = poolDecoyField(Face.reading, 0);
    final cleared = fieldText(tester, field);
    expect(cleared, isNotEmpty);

    await tester.enterText(find.byKey(field), '');
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    final pools = await db.select(db.decoyPools).get();
    final pool = pools.singleWhere((pool) => pool.face == Face.reading.name);
    expect(pool.status, DecoyPoolStatus.ready.stored);
    expect(jsonDecode(pool.items), hasLength(3));
    expect(jsonDecode(pool.items), isNot(contains(cleared)));
    expect(find.textContaining('tiga pengecoh'), findsNothing);
  });

  testWidgets('a pool that cannot be refilled says so', (tester) async {
    await pumpUpgradeEditor(
      tester,
      withLlm: false,
      manualDecoys: const ['meja', 'kursi', 'pintu'],
    );
    // The changed meaning rules out bringing the cleared Decoy back.
    await tester.enterText(find.byKey(const Key('entry.gloss')), 'kucing liar');
    await tester.enterText(find.byKey(poolDecoyField(Face.gloss, 0)), '');
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    expect(find.textContaining('tiga pengecoh'), findsOneWidget);
    final pools = await db.select(db.decoyPools).get();
    final pool = pools.singleWhere((pool) => pool.face == Face.gloss.name);
    expect(jsonDecode(pool.items), ['kursi', 'pintu']);
  });

  testWidgets('a rejected Decoy does not hide an unfilled pool', (
    tester,
  ) async {
    await pumpUpgradeEditor(
      tester,
      withLlm: false,
      manualDecoys: const ['meja', 'kursi', 'pintu'],
    );
    final reading = find.byKey(poolDecoyField(Face.reading, 0));
    await tester.enterText(find.byKey(const Key('entry.gloss')), 'kucing liar');
    await tester.enterText(find.byKey(poolDecoyField(Face.gloss, 0)), '');
    await tester.enterText(reading, 'abc');
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('tiga pengecoh'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.enterText(reading, '');
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('tiga pengecoh'), findsOneWidget);
  });

  testWidgets('a spelling fix still lets a cleared meaning come back', (
    tester,
  ) async {
    await pumpUpgradeEditor(
      tester,
      withLlm: false,
      manualDecoys: const ['meja', 'kursi', 'pintu'],
    );
    await tester.enterText(find.byKey(const Key('entry.kanji')), '描');
    await tester.enterText(find.byKey(poolDecoyField(Face.gloss, 0)), '');
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    final pools = await db.select(db.decoyPools).get();
    final pool = pools.singleWhere((pool) => pool.face == Face.gloss.name);
    expect(jsonDecode(pool.items), ['kursi', 'pintu', 'meja']);
  });

  testWidgets('a rejected Decoy keeps the editor open and names it', (
    tester,
  ) async {
    await pumpUpgradeEditor(tester);

    for (final (index, value) in const [
      (0, 'meja'),
      (1, 'kucingan'),
      (2, 'pintu'),
    ]) {
      await tester.enterText(
        find.byKey(poolDecoyField(Face.gloss, index)),
        value,
      );
    }
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('entry.save')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.textContaining('kucingan'),
      ),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(poolDecoyField(Face.gloss, 1)), 'kursi');
    await tester.pump();
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    final pools = await db.select(db.decoyPools).get();
    final gloss = pools.singleWhere((pool) => pool.face == Face.gloss.name);
    expect(jsonDecode(gloss.items), ['meja', 'kursi', 'pintu']);
    expect(gloss.source, DecoySources.manual);
  });

  testWidgets('a rejected Decoy still refreshes the pools the edit rewrote', (
    tester,
  ) async {
    await pumpUpgradeEditor(tester, withLlm: false);

    await tester.enterText(find.byKey(const Key('entry.reading')), 'いぬ');
    await tester.enterText(
      find.byKey(poolDecoyField(Face.gloss, 0)),
      'kucingan',
    );
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    String field(Face face, int index) => tester
        .widget<TextField>(find.byKey(poolDecoyField(face, index)))
        .controller!
        .text;
    final pools = await db.select(db.decoyPools).get();
    final reading = pools.singleWhere((pool) => pool.face == Face.reading.name);
    expect(jsonDecode(reading.items), hasLength(3));
    expect([
      for (var i = 0; i < 3; i++) field(Face.reading, i),
    ], jsonDecode(reading.items));
    expect(field(Face.gloss, 0), 'kucingan');
  });

  testWidgets('regenerating a pool keeps unsaved text in the other pools', (
    tester,
  ) async {
    await pumpUpgradeEditor(tester);
    final gloss = find.byKey(poolDecoyField(Face.gloss, 0));
    final kanji = find.byKey(poolDecoyField(Face.kanji, 0));
    await tester.enterText(gloss, 'meja');
    await tester.enterText(kanji, '机');

    await tester.tap(find.byKey(poolRegenerateButton(Face.gloss)));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(kanji).controller!.text, '机');
    expect(tester.widget<TextField>(gloss).controller!.text, isNot('meja'));
  });

  testWidgets('regenerating a pool schedules the LLM decoy upgrade', (
    tester,
  ) async {
    final llm = await pumpUpgradeEditor(tester);

    await tester.tap(find.byKey(poolRegenerateButton(Face.gloss)));
    await tester.pumpAndSettle();

    expect(
      llm.requests.where((request) => request.task == LlmTask.decoys),
      isNotEmpty,
    );
  });

  testWidgets('regenerating shows the LLM decoys once they arrive', (
    tester,
  ) async {
    final llm = await pumpUpgradeEditor(tester);
    llm.decoyGate = Completer<void>();

    await tester.tap(find.byKey(poolRegenerateButton(Face.gloss)));
    await tester.pumpAndSettle();
    expect(find.text('Meminta pengecoh yang lebih baik dari AI…'), findsOne);

    llm.decoyGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(poolNote(Face.gloss)), findsNothing);
    expect(fieldText(tester, poolDecoyField(Face.gloss, 0)), isNotEmpty);
  });

  testWidgets('regenerating says why the LLM decoys were rejected', (
    tester,
  ) async {
    final llm = await pumpUpgradeEditor(tester);
    llm.decoys = const ['kucingan'];

    await tester.tap(find.byKey(poolRegenerateButton(Face.gloss)));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('kucingan (terlalu mirip jawaban)'),
      findsOneWidget,
    );

    // The scheduled retry succeeds, which leaves no timer behind.
    llm.decoys = null;
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(EditEntryScreen)),
    );
    unawaited(
      scope
          .read(upgradeDecoyPoolsProvider)!
          .run(DateTime.now().add(const Duration(minutes: 2))),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('regenerating a manual pool asks first, then uses the LLM', (
    tester,
  ) async {
    await pumpUpgradeEditor(
      tester,
      manualDecoys: const ['meja', 'kursi', 'pintu'],
    );
    final first = poolDecoyField(Face.gloss, 0);

    await tester.tap(find.byKey(poolRegenerateButton(Face.gloss)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(fieldText(tester, first), 'meja');

    await tester.tap(find.byKey(poolRegenerateButton(Face.gloss)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pool.replaceManual')));
    await tester.pumpAndSettle();
    expect(fieldText(tester, first), 'merah');
  });

  testWidgets('decoys typed while the LLM works are kept', (tester) async {
    final llm = await pumpUpgradeEditor(tester);
    llm.decoyGate = Completer<void>();
    await tester.tap(find.byKey(poolRegenerateButton(Face.gloss)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(poolDecoyField(Face.gloss, 0)), 'meja');
    llm.decoyGate!.complete();
    await tester.pumpAndSettle();

    expect(fieldText(tester, poolDecoyField(Face.gloss, 0)), 'meja');
  });

  testWidgets('an accepted suggestion keeps every schedule and Review', (
    tester,
  ) async {
    final llm = await pumpUpgradeEditor(tester);
    final due = DateTime(2027, 3, 1);
    await db
        .update(db.cards)
        .write(
          CardsCompanion(
            due: Value(due),
            stability: const Value(12.5),
            difficulty: const Value(4.5),
            reps: const Value(3),
            state: const Value('review'),
            lastReview: Value(DateTime(2026, 12, 1)),
          ),
        );
    final cards = await db.select(db.cards).get();
    await db
        .into(db.reviewLogs)
        .insert(
          ReviewLogsCompanion.insert(
            cardId: cards.first.id,
            grade: 'good',
            correct: true,
            chosenOption: 'kucing',
            responseMs: 900,
            reviewedAt: DateTime(2026, 12, 1),
          ),
        );
    final logs = await db.select(db.reviewLogs).get();

    await tester.tap(find.byKey(const Key('entry.suggest')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entry.suggestion')), findsOneWidget);
    expect(fieldText(tester, const Key('entry.gloss')), 'kucing');
    expect(
      (jsonDecode(llm.requests.last.prompt) as Map)['current_gloss'],
      'kucing',
    );

    await tester.tap(find.byKey(const Key('entry.acceptSuggestion')));
    await tester.pump();
    expect((await db.select(db.entries).getSingle()).gloss, 'kucing');
    await tester.tap(find.byKey(const Key('entry.save')));
    await tester.pumpAndSettle();

    final entry = await db.select(db.entries).getSingle();
    expect(entry.gloss, 'meong');
    expect(entry.exampleJa, '猫と遊ぶ。');
    expect(entry.exampleTr, 'bermain dengan kucing');
    final pools = await db.select(db.decoyPools).get();
    final gloss = pools.singleWhere((pool) => pool.face == Face.gloss.name);
    expect(jsonDecode(gloss.items), ['anjing', 'burung', 'ikan']);
    expect(gloss.source, DecoySources.manual);
    expect(await db.select(db.cards).get(), cards);
    expect(await db.select(db.reviewLogs).get(), logs);
  });

  testWidgets('a suggestion for a changed Reading is discarded', (
    tester,
  ) async {
    final llm = await pumpUpgradeEditor(tester);
    final pending = llm.enrichGate = Completer<void>();

    await tester.tap(find.byKey(const Key('entry.suggest')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('entry.reading')), 'びょう');
    pending.complete();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('entry.suggestion')), findsNothing);
    expect(fieldText(tester, const Key('entry.gloss')), 'kucing');
  });
}

String fieldText(WidgetTester tester, Key key) =>
    tester.widget<TextField>(find.byKey(key)).controller!.text;

class _CandidateLlmClient implements LlmClient {
  final List<LlmRequest> requests = [];

  /// Holds the Enrich reply back until completed.
  Completer<void>? enrichGate;

  /// Holds the decoy reply back until completed.
  Completer<void>? decoyGate;

  /// Replaces the usual decoy reply for every Entry.
  List<String>? decoys;

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    requests.add(request);
    if (request.task == LlmTask.verify) {
      return const LlmResponse(text: '{}', model: 'fake');
    }
    if (request.task == LlmTask.enrich) {
      await enrichGate?.future;
      return const LlmResponse(
        text:
            '{"gloss":"meong","example":[["猫","ねこ"],["と遊ぶ。",""]],'
            '"translation":"bermain dengan kucing",'
            '"decoys":["anjing","burung","ikan","kuda"]}',
        model: 'fake',
      );
    }
    await decoyGate?.future;
    final payload = jsonDecode(request.prompt) as Map<String, dynamic>;
    if (decoys case final fixed?) {
      return LlmResponse(
        text: jsonEncode({for (final id in payload.keys) id: fixed}),
        model: 'fake',
      );
    }
    return LlmResponse(
      text: jsonEncode({
        for (final id in payload.keys)
          id: const ['merah', 'biru', 'hijau', 'putih', 'hitam'],
      }),
      model: 'fake',
    );
  }
}

class _NoReadings implements ReadingSource {
  const _NoReadings();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}
