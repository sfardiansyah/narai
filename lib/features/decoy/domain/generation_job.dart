import 'dart:math';

import '../../note/domain/face.dart';

/// Attempts before a Generation Job surfaces `failed`.
const generationMaxAttempts = 3;

/// The backoff after a failed attempt, shared by local fill and LLM upgrades.
/// It doubles up to one day.
Duration generationRetryDelay(int attempts) =>
    Duration(minutes: min(24 * 60, 1 << (attempts - 1).clamp(0, 11)));

/// The status a Generation Job gets after [attempts] failed attempts.
String generationRetryStatus(int attempts) =>
    attempts >= generationMaxAttempts ? 'failed' : 'pending';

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
