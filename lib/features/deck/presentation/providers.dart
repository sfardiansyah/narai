import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../note/domain/repositories.dart';
import '../domain/deck.dart';

final decksProvider = FutureProvider<List<DeckWithCounts>>(
  (ref) => ref.watch(deckRepositoryProvider).all(DateTime.now()),
);

final deckProvider = FutureProvider.family<Deck?, int>(
  (ref, id) => ref.watch(deckRepositoryProvider).byId(id),
);

final entriesProvider = FutureProvider.family<List<EntryWithCards>, int>(
  (ref, deckId) => ref.watch(entryRepositoryProvider).all(deckId),
);
