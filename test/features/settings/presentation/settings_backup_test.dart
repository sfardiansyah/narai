import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/core/di/providers.dart';
import 'package:seikai/core/router/app.dart';
import 'package:seikai/features/deck/data/deck_repository.dart';
import 'package:seikai/features/note/data/entry_repository.dart';
import 'package:seikai/features/settings/data/database_backup.dart';
import 'package:seikai/features/settings/data/settings_repository.dart';
import 'package:seikai/features/settings/domain/backup.dart';
import 'package:seikai/features/settings/domain/settings.dart';

import '../../../support/seed.dart';

class _FakeFileStore implements BackupFileStore {
  Future<bool> Function(String fileName, String contents)? onSave;
  Future<String?> Function()? onRead;
  String? saved;
  String? readContents;

  @override
  Future<bool> save(String fileName, String contents) {
    saved = contents;
    return onSave?.call(fileName, contents) ?? Future.value(true);
  }

  @override
  Future<String?> read() async {
    if (onRead != null) return onRead!();
    return readContents;
  }
}

void main() {
  late AppDatabase db;
  late _FakeFileStore files;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    files = _FakeFileStore();
  });
  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
          backupRepositoryProvider.overrideWithValue(DatabaseBackup(db)),
          backupFileStoreProvider.overrideWithValue(files),
        ],
        child: const SeikaiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('deck.settings')));
    await tester.pumpAndSettle();
  }

  testWidgets('export writes the database file with progress and success', (
    tester,
  ) async {
    await seedDeck(db, name: 'Study');
    await pumpApp(tester);
    await openSettings(tester);

    final pending = Completer<bool>();
    files.onSave = (_, _) => pending.future;
    await tester.tap(find.byKey(const Key('settings.export')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const Key('settings.backupProgress')), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Export database'),
          )
          .onPressed,
      isNull,
    );
    final decoded = jsonDecode(files.saved!) as Map<String, dynamic>;
    expect(decoded['format'], DatabaseBackup.format);
    expect(decoded['schemaVersion'], db.schemaVersion);
    expect(
      (decoded['tables'] as Map<String, dynamic>).containsKey(
        'generation_jobs',
      ),
      isFalse,
    );

    pending.complete(true);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings.backupProgress')), findsNothing);
    expect(find.text('Backup saved.'), findsOneWidget);
  });

  testWidgets('export reports failure and re-enables actions', (tester) async {
    await pumpApp(tester);
    await openSettings(tester);

    files.onSave = (_, _) => Future.error(StateError('disk full'));
    await tester.tap(find.byKey(const Key('settings.export')));
    await tester.pumpAndSettle();

    expect(find.text('Could not export the database.'), findsOneWidget);
    expect(find.byKey(const Key('settings.backupProgress')), findsNothing);
  });

  testWidgets('import restores the backup and reloads settings', (
    tester,
  ) async {
    final source = AppDatabase(NativeDatabase.memory());
    addTearDown(source.close);
    await seedDeck(source, name: 'Restored');
    await DriftSettingsRepository(source)
        .save(const AppSettings(theme: ThemeSetting.dark));
    files.readContents = await DatabaseBackup(source).export();

    await pumpApp(tester);
    await openSettings(tester);
    await tester.tap(find.byKey(const Key('settings.import')));
    await tester.pumpAndSettle();
    expect(find.text('Restore backup?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings.importConfirm')));
    await tester.pumpAndSettle();

    expect(find.text('Backup restored.'), findsOneWidget);
    final decks = await DriftDeckRepository(db).all(DateTime.now());
    expect(decks.map((summary) => summary.deck.name), ['Restored']);
    expect((await DriftSettingsRepository(db).load()).theme, ThemeSetting.dark);
  });

  testWidgets('import shows a clear message for a mismatched schema version', (
    tester,
  ) async {
    final source = AppDatabase(NativeDatabase.memory());
    addTearDown(source.close);
    await seedDeck(source, name: 'Future');
    final decoded = jsonDecode(
      await DatabaseBackup(source).export(),
    ) as Map<String, dynamic>;
    decoded['schemaVersion'] = db.schemaVersion + 1;
    files.readContents = jsonEncode(decoded);

    await pumpApp(tester);
    await openSettings(tester);
    await tester.tap(find.byKey(const Key('settings.import')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.importConfirm')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Backup schema version 7 is not supported. '
        'This app uses version 6.',
      ),
      findsOneWidget,
    );
    expect(await db.select(db.decks).get(), isEmpty);
  });

  testWidgets('cancelled import leaves the database unchanged', (tester) async {
    await seedDeck(db, name: 'Current');
    await pumpApp(tester);
    await openSettings(tester);

    files.readContents = null;
    await tester.tap(find.byKey(const Key('settings.import')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.importConfirm')));
    await tester.pumpAndSettle();

    expect(find.text('Backup restored.'), findsNothing);
    expect(await db.select(db.decks).get(), hasLength(1));
  });
}
