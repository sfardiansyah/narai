import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/router/app.dart';
import 'package:narai/features/deck/data/deck_repository.dart';
import 'package:narai/features/dictionary/domain/dictionary_release.dart';
import 'package:narai/features/dictionary/domain/dictionary_status.dart';
import 'package:narai/features/settings/data/settings_repository.dart';

void main() {
  late AppDatabase db;
  late _FakeDownloads downloads;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    downloads = _FakeDownloads();
  });
  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester, {String language = 'en'}) async {
    tester.binding.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider.overrideWithValue(DriftDeckRepository(db)),
          settingsRepositoryProvider.overrideWithValue(
            DriftSettingsRepository(db),
          ),
          dictionaryServiceProvider.overrideWithValue(downloads),
        ],
        child: const NaraiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  final confirm = find.byKey(const Key('dictionaryPack.confirm'));

  Future<void> tapConfirm(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      confirm,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
  }

  testWidgets('a new install starts N5–N1 by default and opens the decks', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Decks'), findsNothing);

    await tapConfirm(tester);

    expect(downloads.pack, DictionaryPack.n5n1);
    expect(find.text('Decks'), findsOneWidget);
    expect(find.byKey(const Key('dictionary.downloading')), findsOneWidget);
  });

  testWidgets('a choice that cannot be saved stays on the page', (
    tester,
  ) async {
    downloads.failToSave = true;
    await pumpApp(tester);
    await tapConfirm(tester);

    expect(find.byType(SnackBar), findsOneWidget);
    expect(confirm, findsOneWidget);
  });

  for (final language in ['id', 'en']) {
    testWidgets('the full pack can be chosen at 2x text in $language', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpApp(tester, language: language);
      final full = find.byKey(const Key('dictionaryPack.full'));
      await tester.scrollUntilVisible(full, 100);
      await tester.ensureVisible(full);
      await tester.pumpAndSettle();
      await tester.tap(full);
      await tester.pumpAndSettle();
      await tapConfirm(tester);

      expect(downloads.pack, DictionaryPack.full);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Settings switches the pack and can go back', (tester) async {
    downloads
      ..pack = DictionaryPack.n5n1
      ..installedPack = DictionaryPack.n5n1
      ..status = const DictionaryReady('v1');
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('deck.settings')));
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('settings.dictionaryPack'));
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.descendant(of: row, matching: find.text('JLPT N5–N1')),
      findsOneWidget,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.tap(find.byKey(const Key('dictionaryPack.full')));
    await tester.pumpAndSettle();
    await tapConfirm(tester);
    expect(downloads.pack, DictionaryPack.full);
    expect(find.byKey(const Key('dictionary.downloading')), findsOneWidget);

    await tester.tap(find.byKey(const Key('dictionaryPack.n5n1')));
    await tester.pumpAndSettle();
    expect(find.text('Keep this dictionary'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('JLPT N5–N1 → Full JMdict'), findsOneWidget);
  });
}

class _FakeDownloads implements DictionaryDownloads {
  final _changes = StreamController<DictionaryStatus>.broadcast();
  bool failToSave = false;

  @override
  DictionaryPack? pack;

  @override
  DictionaryPack? installedPack;

  @override
  DictionaryStatus status = const DictionaryUnavailable(
    DictionaryProblem.notDownloaded,
  );

  @override
  Stream<DictionaryStatus> get changes => _changes.stream;

  @override
  void choose(DictionaryPack pack) {
    if (failToSave) throw StateError('disk full');
    this.pack = pack;
    status = const DictionaryDownloading(received: 1, total: 2);
    _changes.add(status);
  }

  @override
  Future<void> refresh() async {}

  @override
  void cancel() {}
}
