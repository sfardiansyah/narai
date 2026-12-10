import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/build_session.dart';
import '../domain/submit_answer.dart';

final buildSessionProvider = Provider<BuildSession>(
  (ref) => BuildSession(ref.watch(studyRepositoryProvider)),
);

final submitAnswerProvider = Provider<SubmitAnswer>(
  (ref) => SubmitAnswer(
    reviews: ref.watch(reviewRepositoryProvider),
    scheduler: ref.watch(schedulerProvider),
  ),
);

final sessionProvider = FutureProvider.family<SessionCard?, int>(
  (ref, deckId) =>
      ref.watch(buildSessionProvider)(DateTime.now(), deckId: deckId),
);

final reviewCountProvider = FutureProvider<int>(
  (ref) => ref.watch(reviewRepositoryProvider).count(),
);
