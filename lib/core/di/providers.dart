import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/deck/domain/repositories.dart';
import '../../features/decoy/domain/edit_decoy_pool.dart';
import '../../features/decoy/domain/fill_decoy_pools.dart';
import '../../features/decoy/domain/repositories.dart';
import '../../features/decoy/domain/upgrade_decoy_pools.dart';
import '../../features/dictionary/domain/dictionary.dart';
import '../../features/dictionary/domain/dictionary_status.dart';
import '../../features/llm/domain/enrich.dart';
import '../../features/llm/domain/llm.dart';
import '../../features/llm/domain/repositories.dart';
import '../../features/note/domain/repositories.dart';
import '../../features/review/domain/repositories.dart';
import '../../features/review/domain/scheduler.dart';
import '../../features/settings/domain/backup.dart';
import '../../features/settings/domain/reminder.dart';
import '../../features/settings/domain/settings.dart';
import '../theme/question_font.dart';

final deckRepositoryProvider = Provider<DeckRepository>(
  (ref) =>
      throw UnimplementedError('deckRepositoryProvider must be overridden'),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) =>
      throw UnimplementedError('settingsRepositoryProvider must be overridden'),
);

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) =>
      throw UnimplementedError('backupRepositoryProvider must be overridden'),
);

final backupFileStoreProvider = Provider<BackupFileStore>(
  (ref) =>
      throw UnimplementedError('backupFileStoreProvider must be overridden'),
);

/// The downloaded Mincho font registry. Startup overrides it with the loaded
/// instance; previews and tests get an unavailable controller.
final questionFontControllerProvider = Provider<QuestionFontController>((ref) {
  final controller = QuestionFontController();
  ref.onDispose(controller.dispose);
  return controller;
});

final entryRepositoryProvider = Provider<EntryRepository>(
  (ref) =>
      throw UnimplementedError('entryRepositoryProvider must be overridden'),
);

final studyRepositoryProvider = Provider<StudyRepository>(
  (ref) =>
      throw UnimplementedError('studyRepositoryProvider must be overridden'),
);

/// Null when a preview or widget test runs without a database; startup
/// overrides it with the Drift repository.
final decoyRepositoryProvider = Provider<DecoyRepository?>((ref) => null);

/// Null in previews and tests that do not wire a database.
final fillDecoyPoolsProvider = Provider<FillDecoyPools?>((ref) {
  final decoys = ref.watch(decoyRepositoryProvider);
  if (decoys == null) return null;
  return FillDecoyPools(
    decoys: decoys,
    readings: ref.watch(readingSourceProvider),
  );
});

/// Saves a directly edited Decoy Pool as `manual`; null without a database.
final editDecoyPoolProvider = Provider<EditDecoyPool?>((ref) {
  final decoys = ref.watch(decoyRepositoryProvider);
  return decoys == null
      ? null
      : EditDecoyPool(decoys, readings: ref.watch(readingSourceProvider));
});

final readingSourceProvider = Provider<ReadingSource>(
  (ref) => throw UnimplementedError('readingSourceProvider must be overridden'),
);

/// Null in previews and tests that do not wire a database or LLM.
final upgradeDecoyPoolsProvider = Provider<UpgradeDecoyPools?>((ref) {
  final decoys = ref.watch(decoyRepositoryProvider);
  if (decoys == null) return null;
  try {
    return UpgradeDecoyPools(
      decoys: decoys,
      llm: ref.watch(llmClientProvider),
      readings: ref.watch(readingSourceProvider),
    );
  } catch (_) {
    return null;
  }
});

/// Null until the startup wires the download service; previews and widget
/// tests build the deck without one.
final dictionaryServiceProvider = Provider<DictionaryDownloads?>((ref) => null);

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) =>
      throw UnimplementedError('reviewRepositoryProvider must be overridden'),
);

final schedulerProvider = Provider<Scheduler>((ref) => FsrsScheduler());

/// Null when startup did not wire platform notifications.
final reminderServiceProvider = Provider<ReminderService?>((ref) => null);

final llmRepositoryProvider = Provider<LlmRepository>(
  (ref) => throw UnimplementedError('llmRepositoryProvider must be overridden'),
);

final llmKeyStoreProvider = Provider<LlmKeyStore>(
  (ref) => throw UnimplementedError('llmKeyStoreProvider must be overridden'),
);

final llmClientProvider = Provider<LlmClient>(
  (ref) => throw UnimplementedError('llmClientProvider must be overridden'),
);

/// Composes the Enrich use case over the LLM port, like [fillDecoyPoolsProvider].
final enrichEntryProvider = Provider<EnrichEntry>(
  (ref) => EnrichEntry(ref.watch(llmClientProvider)),
);

final llmConnectionTesterProvider = Provider<LlmConnectionTester>(
  (ref) => throw UnimplementedError(
    'llmConnectionTesterProvider must be overridden',
  ),
);
