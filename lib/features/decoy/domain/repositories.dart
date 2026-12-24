import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import 'decoy_pool.dart';
import 'generation_job.dart';

/// Persistence for Decoy Pools, bad-Decoy reports and Generation Jobs.
abstract interface class DecoyRepository {
  /// Changes when the database is replaced, invalidating older background work.
  int get dataGeneration;

  Future<DecoyPool?> poolFor(int entryId, Face answerFace);

  /// Replaces the pool for [entryId] and [answerFace], creating it if needed.
  /// With [replaceSource], only an existing pool with that source is replaced.
  /// A write with a stale [expectedGeneration] is refused, as is one whose
  /// [expectedEntry] no longer has the stored spelling, Reading and Gloss.
  Future<bool> savePool({
    required int entryId,
    required Face answerFace,
    required String lang,
    required List<String> decoys,
    required DecoyPoolStatus status,
    required String source,
    required String promptVersion,
    required DateTime now,
    String? replaceSource,
    int? expectedGeneration,
    Entry? expectedEntry,
  });

  Future<void> report(int poolId, String item, DateTime now);

  Future<List<String>> reportedItems(int poolId);

  Future<List<Entry>> entriesInDeck(int deckId);

  Future<Set<Face>> answerFacesFor(int entryId);

  Future<EntryWithDeck?> entryContext(int entryId);

  Future<GenerationJob?> jobFor(int entryId);

  Future<void> enqueueJob(
    int entryId,
    List<Face> faces, {
    int? expectedGeneration,
  });

  Future<void> updateJob({
    required int id,
    required List<Face> faces,
    required String status,
    required int attempts,
    DateTime? nextRetryAt,
    int? expectedGeneration,
  });

  Future<List<GenerationJob>> dueJobs(DateTime now);

  /// Up to [limit] `fallback` meaning pools or `fallback`/`dictionary` kanji
  /// pools whose Generation Job is not backing off past [now], for an LLM
  /// upgrade.
  Future<List<DecoyUpgradeTarget>> upgradeTargets({
    required DateTime now,
    int limit = 20,
  });

  /// The earliest backoff among upgradeable pools, or null when none waits.
  Future<DateTime?> nextUpgradeRetryAt();

  /// Holds pending and failed jobs until [until], when the provider's daily
  /// cap has reset.
  Future<void> pauseJobs(DateTime until);
}
