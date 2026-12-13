import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../llm/domain/enrich.dart';
import '../application/insert_entry.dart';

final enrichEntryProvider = Provider<EnrichEntry>(
  (ref) => EnrichEntry(ref.watch(llmClientProvider)),
);

final insertEntryProvider = Provider<InsertEntry>((ref) {
  final fill = ref.watch(fillDecoyPoolsProvider);
  return InsertEntry(
    ref.watch(entryRepositoryProvider),
    onSaved: fill == null
        ? null
        : (entry, deckId, directions, now) async {
            await fill.forEntry(
              entry,
              deckId: deckId,
              answerFaces: {
                for (final direction in directions) direction.answer,
              },
              now: now,
            );
            // A pending meaning pool can become ready when this Entry's Gloss
            // joins the same Deck/POS pool.
            await fill.retryDue(now);
          },
  );
});
