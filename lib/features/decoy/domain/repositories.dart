import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import 'decoy_pool.dart';
import 'generation_job.dart';

/// Persistence for Decoy Pools, bad-Decoy reports and Generation Jobs.
abstract interface class DecoyRepository {
  Future<DecoyPool?> poolFor(int entryId, Face answerFace);

  /// Replaces the pool for [entryId] and [answerFace], creating it if needed.
  Future<void> savePool({
    required int entryId,
    required Face answerFace,
    required String lang,
    required List<String> decoys,
    required DecoyPoolStatus status,
    required String source,
    required String promptVersion,
    required DateTime now,
  });

  Future<void> report(int poolId, String item, DateTime now);

  Future<List<String>> reportedItems(int poolId);

  Future<List<Entry>> entriesInDeck(int deckId);

  Future<Set<Face>> answerFacesFor(int entryId);

  Future<EntryWithDeck?> entryContext(int entryId);

  Future<GenerationJob?> jobFor(int entryId);

  Future<void> enqueueJob(int entryId, List<Face> faces);

  Future<void> updateJob({
    required int id,
    required List<Face> faces,
    required String status,
    required int attempts,
    DateTime? nextRetryAt,
  });

  Future<List<GenerationJob>> dueJobs(DateTime now);

  /// Holds pending and failed jobs until [until], when the provider's daily
  /// cap has reset.
  Future<void> pauseJobs(DateTime until);
}
