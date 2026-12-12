import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/llm.dart';

final llmProvidersProvider = FutureProvider<List<LlmProvider>>(
  (ref) => ref.watch(llmRepositoryProvider).providers(),
);

final llmRoutesProvider = FutureProvider<List<LlmRoute>>(
  (ref) => ref.watch(llmRepositoryProvider).routes(),
);

final providerUsageProvider = FutureProvider.family<List<LlmTaskUsage>, int>(
  (ref, providerId) => ref
      .watch(llmRepositoryProvider)
      .usageFor(providerId, since: startOfLocalDay(DateTime.now())),
);
