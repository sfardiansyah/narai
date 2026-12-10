import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/deck/domain/repositories.dart';
import '../../features/dictionary/domain/dictionary.dart';
import '../../features/dictionary/domain/dictionary_status.dart';
import '../../features/note/domain/repositories.dart';
import '../../features/review/domain/repositories.dart';
import '../../features/review/domain/scheduler.dart';
import '../../features/settings/domain/settings.dart';

final deckRepositoryProvider = Provider<DeckRepository>(
  (ref) =>
      throw UnimplementedError('deckRepositoryProvider must be overridden'),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) =>
      throw UnimplementedError('settingsRepositoryProvider must be overridden'),
);

final entryRepositoryProvider = Provider<EntryRepository>(
  (ref) =>
      throw UnimplementedError('entryRepositoryProvider must be overridden'),
);

final studyRepositoryProvider = Provider<StudyRepository>(
  (ref) =>
      throw UnimplementedError('studyRepositoryProvider must be overridden'),
);

final readingSourceProvider = Provider<ReadingSource>(
  (ref) => throw UnimplementedError('readingSourceProvider must be overridden'),
);

/// Null until the startup wires the download service; previews and widget
/// tests build the deck without one.
final dictionaryServiceProvider = Provider<DictionaryDownloads?>((ref) => null);

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) =>
      throw UnimplementedError('reviewRepositoryProvider must be overridden'),
);

final schedulerProvider = Provider<Scheduler>((ref) => FsrsScheduler());
