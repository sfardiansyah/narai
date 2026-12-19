import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../note/domain/repositories.dart';
import '../../settings/domain/settings.dart';
import '../domain/deck.dart';

final decksProvider = FutureProvider<List<DeckWithCounts>>((ref) async {
  AppSettings settings;
  try {
    settings = await ref.read(settingsRepositoryProvider).load();
  } catch (_) {
    settings = const AppSettings();
  }
  return ref
      .watch(deckRepositoryProvider)
      .all(DateTime.now(), settings: settings);
});

final deckProvider = FutureProvider.family<Deck?, int>(
  (ref, id) => ref.watch(deckRepositoryProvider).byId(id),
);

final entriesProvider = FutureProvider.family<List<EntryWithCards>, int>(
  (ref, deckId) => ref.watch(entryRepositoryProvider).all(deckId),
);
