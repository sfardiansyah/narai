import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../decoy/domain/fill_decoy_pools.dart';
import '../../decoy/domain/upgrade_decoy_pools.dart';
import '../../review/domain/repositories.dart';
import '../application/edit_entry.dart';
import '../application/insert_entry.dart';
import '../domain/card.dart';

final insertEntryProvider = Provider<InsertEntry>((ref) {
  final fill = ref.watch(fillDecoyPoolsProvider);
  final upgrade = ref.watch(upgradeDecoyPoolsProvider);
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
            // The save does not wait for other Entries' pools.
            unawaited(_completeOthers(fill, upgrade, deckId, now));
          },
  );
});

/// A pending meaning pool can become ready when a new Entry's Gloss joins the
/// same Deck/POS pool. The LLM upgrade runs after, so it sees the result.
Future<void> _completeOthers(
  FillDecoyPools fill,
  UpgradeDecoyPools? upgrade,
  int deckId,
  DateTime now,
) async {
  try {
    await fill.retryMeanings(deckId, now);
    await upgrade?.run(now);
  } catch (_) {
    // Best effort: unfinished jobs are retried on the next launch.
  }
}

final editEntryProvider = Provider<EditEntry>((ref) {
  final fill = ref.watch(fillDecoyPoolsProvider);
  final upgrade = ref.watch(upgradeDecoyPoolsProvider);
  ReviewRepository? reviews;
  try {
    reviews = ref.watch(reviewRepositoryProvider);
  } catch (_) {
    // Previews and widget tests may not wire a Review repository.
  }
  return EditEntry(
    ref.watch(entryRepositoryProvider),
    reviews: reviews,
    onEdited: fill == null
        ? null
        : (original, updated, deckId, changedFaces, now) async {
            if (changedFaces.isNotEmpty) {
              await fill.forEntry(
                updated,
                deckId: deckId,
                answerFaces: changedFaces,
                now: now,
                regenerate: true,
                entryChanged: true,
              );
            }
            final addedFaces =
                {
                  for (final direction in materialiseCards(updated))
                    direction.answer,
                }.difference({
                  for (final direction in materialiseCards(original))
                    direction.answer,
                });
            if (addedFaces.isNotEmpty) {
              await fill.forEntry(
                updated,
                deckId: deckId,
                answerFaces: addedFaces,
                now: now,
              );
            }
            if (upgrade != null) unawaited(upgrade.run(now));
          },
  );
});
