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
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/deck/presentation/deck_list_screen.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/data/review_repository.dart';
import 'package:narai/features/review/data/study_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';

import '../../../support/seed.dart';

const _createButton = Key('deck.create');
const _nameField = Key('deck.name');
const _languageField = Key('deck.language');
const _saveButton = Key('deck.save');

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          studyRepositoryProvider.overrideWithValue(DriftStudyRepository(db)),
          reviewRepositoryProvider.overrideWithValue(DriftReviewRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: const DeckListScreen(),
          routes: naraiRoutes(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a fresh install has no Deck and offers to create one', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('Belum ada dek. Buat satu untuk mulai.'), findsOneWidget);
    expect(find.byKey(_createButton), findsOneWidget);
    expect(await db.select(db.decks).get(), isEmpty);
    expect(await db.select(db.cards).get(), isEmpty);
  });

  testWidgets('About is reachable before any Deck exists', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('deck.settings')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.about')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.about')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Zen Old Mincho'), findsOneWidget);
    expect(find.textContaining('SIL Open Font License'), findsOneWidget);
  });

  testWidgets('a Deck needs both a name and a Gloss Language', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(_createButton));
    await tester.pumpAndSettle();

    TextButton save() => tester.widget<TextButton>(find.byKey(_saveButton));
    expect(save().onPressed, isNull);

    await tester.enterText(find.byKey(_nameField), 'Bahasa');
    await tester.pump();
    expect(save().onPressed, isNull);

    await tester.tap(find.byKey(_languageField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bahasa Indonesia').last);
    await tester.pumpAndSettle();
    expect(save().onPressed, isNotNull);

    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.textContaining('Bahasa Indonesia'), findsOneWidget);
    expect(find.text('0 entri'), findsOneWidget);
    expect(find.text('0 jatuh tempo'), findsOneWidget);
  });

  testWidgets('a second Deck can show a different language', (tester) async {
    final decks = DriftDeckRepository(db);
    await decks.create(
      name: 'Bahasa',
      language: GlossLanguage.id,
      now: DateTime.now(),
    );
    await decks.create(
      name: 'English',
      language: GlossLanguage.en,
      now: DateTime.now(),
    );
    await pumpApp(tester);

    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.textContaining('Inggris'), findsOneWidget);
  });

  testWidgets('a due Deck can be reviewed directly from the list', (
    tester,
  ) async {
    final deck = await seedReviewableEntry(db);
    await pumpApp(tester);

    expect(find.text('1 jatuh tempo'), findsOneWidget);
    await tester.tap(find.byKey(Key('deck.review.${deck.id}')));
    await tester.pumpAndSettle();

    expect(find.text('Pilih arti yang benar'), findsOneWidget);
    await tester.tap(find.text('kucing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('review.done')));
    await tester.pumpAndSettle();

    expect(find.text('0 jatuh tempo'), findsOneWidget);
    expect(find.byKey(Key('deck.review.${deck.id}')), findsNothing);
  });

  testWidgets('a due Card that is still locked does not show as due', (
    tester,
  ) async {
    final deck = await seedReviewableEntry(db);
    final now = DateTime.now();
    final prompt = (await db.select(db.cards).get()).single;
    await (db.update(db.cards)..where((row) => row.id.equals(prompt.id))).write(
      CardsCompanion(due: Value(now.add(const Duration(days: 1)))),
    );
    await db
        .into(db.decoyPools)
        .insert(
          DecoyPoolsCompanion.insert(
            entryId: prompt.entryId,
            face: Face.kanji.name,
            items: jsonEncode(['犬', '鳥', '魚']),
            status: const Value('ready'),
            updatedAt: now,
          ),
        );
    await db
        .into(db.cards)
        .insert(
          CardsCompanion.insert(
            entryId: prompt.entryId,
            promptFace: Face.gloss.name,
            answerFace: Face.kanji.name,
            due: now.subtract(const Duration(minutes: 1)),
          ),
        );

    await pumpApp(tester);

    expect(find.text('0 jatuh tempo'), findsOneWidget);
    expect(find.byKey(Key('deck.review.${deck.id}')), findsNothing);
  });
}
