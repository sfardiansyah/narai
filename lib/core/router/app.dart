import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/deck/domain/deck.dart';
import '../../features/deck/presentation/create_deck_screen.dart';
import '../../features/deck/presentation/deck_list_screen.dart';
import '../../features/deck/presentation/deck_screen.dart';
import '../../features/deck/presentation/deck_settings_screen.dart';
import '../../features/decoy/presentation/bake_off_screen.dart';
import '../../features/decoy/presentation/embedding_spike_screen.dart';
import '../../features/dictionary/presentation/attribution_screen.dart';
import '../../features/llm/presentation/llm_providers_screen.dart';
import '../../features/note/presentation/edit_entry_screen.dart';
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
      home: const DeckListScreen(),
      routes: seikaiRoutes(),
    );
  }
}

Deck _deckArgument(BuildContext context) =>
    ModalRoute.of(context)!.settings.arguments as Deck;

Map<String, WidgetBuilder> seikaiRoutes() => {
  Routes.deck: (context) => DeckScreen(deck: _deckArgument(context)),
  Routes.createDeck: (_) => const CreateDeckScreen(),
  Routes.deckSettings: (context) =>
      DeckSettingsScreen(deck: _deckArgument(context)),
  Routes.insert: (context) => InsertScreen(deck: _deckArgument(context)),
  Routes.editEntry: (context) {
    final arguments =
        ModalRoute.of(context)!.settings.arguments as EditEntryArguments;
    return EditEntryScreen(deck: arguments.deck, entry: arguments.entry);
  },
  Routes.review: (context) => ReviewScreen(deckId: _deckArgument(context).id),
  Routes.attribution: (_) => const AttributionScreen(),
  Routes.llmProviders: (_) => const LlmProvidersScreen(),
  if (kDebugMode) Routes.bakeOff: (_) => const BakeOffScreen(),
  if (kDebugMode) Routes.embeddingSpike: (_) => const EmbeddingSpikeScreen(),
};
