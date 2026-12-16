import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/settings.dart';

/// App settings, defaulting when no repository is wired (previews and widget
/// tests without a database).
final appSettingsProvider = FutureProvider<AppSettings>((ref) async {
  try {
    return await ref.watch(settingsRepositoryProvider).load();
  } catch (_) {
    return const AppSettings();
  }
});
