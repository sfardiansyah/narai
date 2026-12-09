import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/deck/presentation/deck_screen.dart';
import '../../features/decoy/presentation/bake_off_screen.dart';
import '../../features/decoy/presentation/embedding_spike_screen.dart';
import '../../features/dictionary/presentation/attribution_screen.dart';
import '../../features/note/presentation/insert_screen.dart';
import '../../features/review/presentation/review_screen.dart';
import '../l10n/app_localizations.dart';
import '../theme/theme.dart';
import 'routes.dart';

class SeikaiApp extends StatelessWidget {
  const SeikaiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: const [Locale('id'), Locale('en')],
      localeListResolutionCallback: (locales, supportedLocales) {
        for (final locale in locales ?? const <Locale>[]) {
          for (final supported in supportedLocales) {
            if (locale.languageCode == supported.languageCode) return supported;
          }
        }
        return const Locale('en');
      },
      theme: seikaiTheme(),
      home: const DeckScreen(),
      routes: seikaiRoutes(),
    );
  }
}

Map<String, WidgetBuilder> seikaiRoutes() => {
  Routes.insert: (_) => const InsertScreen(),
  Routes.review: (_) => const ReviewScreen(),
  Routes.attribution: (_) => const AttributionScreen(),
  if (kDebugMode) Routes.bakeOff: (_) => const BakeOffScreen(),
  if (kDebugMode) Routes.embeddingSpike: (_) => const EmbeddingSpikeScreen(),
};
