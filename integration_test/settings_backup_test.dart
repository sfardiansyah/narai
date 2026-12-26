import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/settings/data/database_backup.dart';
import 'package:narai/features/settings/data/settings_repository.dart';
import 'package:narai/features/settings/domain/backup.dart';
import 'package:narai/features/settings/domain/settings.dart';

import '../test/support/seed.dart';

class _FileBackupStore implements BackupFileStore {
  _FileBackupStore(this.file);

  final File file;

  @override
  Future<bool> save(String fileName, String contents) async {
    await file.writeAsString(contents);
    return true;
  }

  @override
  Future<String?> read() async =>
      await file.exists() ? file.readAsString() : null;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('exports to a file and restores it through Settings', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    final directory = await Directory.systemTemp.createTemp(
      'seikai_device_backup',
    );
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/narai-backup.json');
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedDeck(db, name: 'Device backup');
    await DriftSettingsRepository(db)
        .save(const AppSettings(theme: ThemeSetting.dark));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          entryRepositoryProvider.overrideWithValue(DriftEntryRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
          backupRepositoryProvider.overrideWithValue(DatabaseBackup(db)),
          backupFileStoreProvider.overrideWithValue(_FileBackupStore(file)),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deck.settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings.import')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings.export')));
    await tester.pumpAndSettle();
    expect(find.text('Backup saved.'), findsOneWidget);
    final decoded =
        jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    expect(decoded['format'], DatabaseBackup.format);
    expect(
      (decoded['tables'] as Map<String, dynamic>).containsKey(
        'generation_jobs',
      ),
      isTrue,
    );

    await db.delete(db.decks).go();
    await DriftSettingsRepository(db).save(const AppSettings());
    await tester.tap(find.byKey(const Key('settings.import')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.importConfirm')));
    await tester.pumpAndSettle();

    expect(find.text('Backup restored.'), findsOneWidget);
    final decks = await DriftDeckRepository(db).all(DateTime.now());
    expect(decks.map((summary) => summary.deck.name), ['Device backup']);
    expect((await DriftSettingsRepository(db).load()).theme, ThemeSetting.dark);
  });
}
