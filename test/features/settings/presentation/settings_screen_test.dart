import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/settings.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('id')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('theme and question font are saved and survive a restart', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('deck.settings')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings.theme')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gelap').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings.questionFont')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gaya buku teks').last);
    await tester.pumpAndSettle();

    final autoAdvance = find.byKey(const Key('settings.autoAdvance'));
    await tester.ensureVisible(autoAdvance);
    await tester.pumpAndSettle();
    await tester.tap(autoAdvance);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings.save')));
    await tester.pumpAndSettle();

    final stored = await DriftSettingsRepository(db).load();
    expect(stored.theme, ThemeSetting.dark);
    expect(stored.questionFont, QuestionFont.textbook);
    expect(stored.autoAdvance, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpApp(tester);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    await tester.tap(find.byKey(const Key('deck.settings')));
    await tester.pumpAndSettle();
    expect(find.text('Gaya buku teks'), findsOneWidget);
  });
}
