import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/deck/domain/deck.dart';
import 'package:narai/features/deck/presentation/deck_settings_screen.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/settings.dart';

const _saveButton = Key('settings.save');

void main() {
  late AppDatabase db;
  late Deck deck;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    deck = await DriftDeckRepository(
      db,
    ).create(name: 'Bahasa', language: GlossLanguage.id, now: DateTime.now());
  });

  tearDown(() => db.close());

  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: DeckSettingsScreen(deck: deck),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the Deck language is shown read-only with the reason', (
    tester,
  ) async {
    await pumpSettings(tester);

    expect(find.textContaining('Bahasa Indonesia'), findsOneWidget);
    expect(find.textContaining('tidak dapat diubah'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<GlossLanguage>), findsNothing);
  });

  testWidgets('saving persists directions and review settings', (tester) async {
    await pumpSettings(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('settings.roundSize')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byKey(const Key('settings.roundSize')), '9');
    await tester.enterText(find.byKey(const Key('settings.newEntries')), '12');
    await tester.enterText(find.byKey(const Key('settings.reviews')), '150');
    await tester.scrollUntilVisible(
      find.text('kanji → bacaan'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('kanji → bacaan'));
    await tester.pump();
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    final storedDeck = (await DriftDeckRepository(db).all(DateTime.now()))
        .single
        .deck;
    expect(storedDeck.enabledDirections, hasLength(5));
    expect(
      storedDeck.enabledDirections,
      isNot(contains(const CardDirection(Face.kanji, Face.reading))),
    );

    final stored = await DriftSettingsRepository(db).load();
    expect(stored.roundSize, 9);
    expect(stored.dailyNewEntries, 12);
    expect(stored.dailyReviews, 150);
  });

  testWidgets('saving a Deck keeps the settings it does not show', (
    tester,
  ) async {
    final repository = DriftSettingsRepository(db);
    await repository.save(const AppSettings(autoAdvance: true));
    await pumpSettings(tester);

    await tester.tap(find.byKey(const Key('settings.save')));
    await tester.pumpAndSettle();

    expect((await repository.load()).autoAdvance, isTrue);
  });

  testWidgets('the saved settings are shown again when reopened', (
    tester,
  ) async {
    await pumpSettings(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings.roundSize')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byKey(const Key('settings.roundSize')), '11');
    await tester.tap(find.byKey(_saveButton));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpSettings(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings.roundSize')),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    final field = tester.widget<TextField>(
      find.byKey(const Key('settings.roundSize')),
    );
    expect(field.controller!.text, '11');
  });
}
