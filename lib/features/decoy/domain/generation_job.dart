import '../../note/domain/face.dart';

/// Queued work that fills or upgrades a Decoy Pool.
class GenerationJob {
  const GenerationJob({
    required this.id,
    required this.entryId,
    required this.faces,
    this.attempts = 0,
    this.nextRetryAt,
    this.status = 'pending',
  });

  final int id;
  final int entryId;
  final List<Face> faces;
  final int attempts;
  final DateTime? nextRetryAt;
  final String status;
}
