import 'dart:async';
import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'core/database/database.dart';
import 'core/diagnostics/crash_reporting.dart';
import 'core/di/providers.dart';
import 'core/l10n/app_localizations.dart';
import 'core/router/app.dart';
import 'core/theme/question_font.dart';
import 'core/theme/theme.dart';
import 'core/widgets/load_error.dart';
import 'features/deck/data/deck_repository.dart';
import 'features/decoy/domain/fill_decoy_pools.dart';
import 'features/decoy/data/decoy_repository.dart';
import 'features/decoy/domain/upgrade_decoy_pools.dart';
import 'features/dictionary/data/dictionary_service.dart';
import 'features/dictionary/domain/dictionary.dart';
import 'features/dictionary/domain/dictionary_release.dart';
import 'features/dictionary/domain/dictionary_status.dart';
import 'features/llm/data/llm_adapters.dart';
import 'features/llm/data/llm_repository.dart';
import 'features/llm/data/secure_key_store.dart';
import 'features/llm/domain/llm.dart';
import 'features/llm/domain/llm_service.dart';
import 'features/note/data/entry_repository.dart';
import 'features/review/data/review_repository.dart';
import 'features/review/data/study_repository.dart';
import 'features/settings/data/backup_file_store.dart';
import 'features/settings/data/database_backup.dart';
import 'features/settings/data/local_reminder_scheduler.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/settings/domain/reminder.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await startCrashReporting();
  runApp(const StartupApp());
}

typedef AppServices = ({
  AppDatabase db,
  ReadingSource reading,
  DictionaryService? dictionary,
  ReminderService? reminders,
  UpgradeDecoyPools? upgrade,
});

/// Opens the local database and starts the background Dictionary Pack check.
/// The app never waits for the network to become usable.
Future<AppServices> openAppServices() async {
  // Persisted legacy filename; renaming it would orphan existing databases.
  final db = AppDatabase(driftDatabase(name: 'seikai'));
  try {
    final support = await getApplicationSupportDirectory();
    final dictionary = DictionaryService(
      db: db,
      directory: Directory('${support.path}/dictionary'),
      manifestUrl: Uri.parse(dictionaryManifestUrl),
      fullManifestUrl: Uri.parse(dictionaryFullManifestUrl),
    );
    await dictionary.start();
    unawaited(dictionary.refresh());
    final decoys = DriftDecoyRepository(db);
    final fill = FillDecoyPools(decoys: decoys, readings: dictionary);
    final llm = LlmService(
      repository: DriftLlmRepository(db),
      keys: SecureLlmKeyStore(),
      adapterFor: adapterFor,
      onCapReached: () => decoys.pauseJobs(
        startOfLocalDay(DateTime.now().add(const Duration(days: 1))),
      ),
    );
    final upgrade = UpgradeDecoyPools(
      decoys: decoys,
      llm: llm,
      readings: dictionary,
    );
    Future<void> retry() async {
      try {
        await fill.retryDue(DateTime.now());
      } catch (_) {
        // A failed pool retry must not stop startup.
      }
      try {
        await upgrade.run(DateTime.now());
      } catch (_) {
        // The LLM upgrade is best effort; every pool keeps its state.
      }
    }

    unawaited(retry());
    dictionary.changes.listen((status) {
      if (status is DictionaryReady) {
        unawaited(retry());
      }
    });
    final reminders = await _startReminders(db);
    return (
      db: db,
      reading: dictionary,
      dictionary: dictionary,
      reminders: reminders,
      upgrade: upgrade,
    );
  } catch (_) {
    await db.close();
    rethrow;
  }
}

/// Notifications are best effort: a platform that cannot schedule them must
/// not stop the app from opening.
Future<ReminderService?> _startReminders(AppDatabase db) async {
  try {
    final scheduler = LocalReminderScheduler();
    await scheduler.initialize();
    final reminders = ReminderService(
      study: DriftStudyRepository(db),
      reviews: DriftReviewRepository(db),
      scheduler: scheduler,
    );
    unawaited(
      DriftSettingsRepository(db).load().then(reminders.sync, onError: (_) {}),
    );
    return reminders;
  } catch (_) {
    return null;
  }
}

/// Shows a retry screen when startup fails instead of a blank app.
class StartupApp extends StatefulWidget {
  const StartupApp({super.key, this.open = openAppServices});

  final Future<AppServices> Function() open;

  @override
  State<StartupApp> createState() => _StartupAppState();
}

class _StartupAppState extends State<StartupApp> {
  late Future<AppServices> _services;
  final _questionFont = QuestionFontController();
  StreamSubscription<DictionaryStatus>? _dictionaryChanges;
  bool _fontStarted = false;

  @override
  void initState() {
    super.initState();
    _services = widget.open();
  }

  @override
  void dispose() {
    final changes = _dictionaryChanges;
    if (changes != null) unawaited(changes.cancel());
    _questionFont.dispose();
    super.dispose();
  }

  void _startQuestionFont(AppServices services) {
    if (_fontStarted) return;
    final dictionary = services.dictionary;
    if (dictionary == null) return;
    _fontStarted = true;
    unawaited(_questionFont.loadFromDirectory(dictionary.directory));
    _dictionaryChanges = dictionary.changes.listen((status) {
      if (status is DictionaryReady) {
        unawaited(_questionFont.loadFromDirectory(dictionary.directory));
      }
    });
  }

  void _retry() {
    setState(() {
      _services = widget.open();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppServices>(
      future: _services,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final services = snapshot.requireData;
          _startQuestionFont(services);
          final decoys = DriftDecoyRepository(services.db);
          final llmRepository = DriftLlmRepository(services.db);
          final llmKeys = SecureLlmKeyStore();
          final llm = LlmService(
            repository: llmRepository,
            keys: llmKeys,
            adapterFor: adapterFor,
            onCapReached: () => decoys.pauseJobs(
              startOfLocalDay(DateTime.now().add(const Duration(days: 1))),
            ),
          );
          return ProviderScope(
            overrides: [
              questionFontControllerProvider.overrideWithValue(_questionFont),
              deckRepositoryProvider.overrideWithValue(
                DriftDeckRepository(services.db),
              ),
              settingsRepositoryProvider.overrideWithValue(
                DriftSettingsRepository(services.db),
              ),
              backupRepositoryProvider.overrideWithValue(
                DatabaseBackup(services.db),
              ),
              backupFileStoreProvider.overrideWithValue(
                const DeviceBackupFileStore(),
              ),
              entryRepositoryProvider.overrideWithValue(
                DriftEntryRepository(services.db),
              ),
              studyRepositoryProvider.overrideWithValue(
                DriftStudyRepository(services.db),
              ),
              decoyRepositoryProvider.overrideWithValue(decoys),
              reviewRepositoryProvider.overrideWithValue(
                DriftReviewRepository(services.db),
              ),
              readingSourceProvider.overrideWithValue(services.reading),
              llmRepositoryProvider.overrideWithValue(llmRepository),
              llmKeyStoreProvider.overrideWithValue(llmKeys),
              llmClientProvider.overrideWithValue(llm),
              llmConnectionTesterProvider.overrideWithValue(llm),
              // One shared job: a second copy could send the same batch twice.
              if (services.upgrade case final upgrade?)
                upgradeDecoyPoolsProvider.overrideWithValue(upgrade),
              if (services.dictionary case final dictionary?)
                dictionaryServiceProvider.overrideWithValue(dictionary),
              if (services.reminders case final reminders?)
                reminderServiceProvider.overrideWithValue(reminders),
            ],
            child: const NaraiApp(),
          );
        }
        return _StartupFrame(
          child: snapshot.hasError
              ? SafeArea(child: LoadError(onRetry: _retry))
              : const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}

class _StartupFrame extends StatelessWidget {
  const _StartupFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: const [Locale('id'), Locale('en')],
    theme: naraiLightTheme(),
    darkTheme: naraiDarkTheme(),
    themeMode: ThemeMode.system,
    home: Scaffold(body: child),
  );
}
