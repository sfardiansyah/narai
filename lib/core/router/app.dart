import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/deck/domain/deck.dart';
import '../../features/deck/presentation/create_deck_screen.dart';
import '../../features/deck/presentation/deck_list_screen.dart';
import '../../features/deck/presentation/deck_screen.dart';
import '../../features/deck/presentation/deck_settings_screen.dart';
import '../../features/dictionary/domain/dictionary_status.dart';
import '../../features/dictionary/presentation/attribution_screen.dart';
import '../../features/dictionary/presentation/dictionary_pack_screen.dart';
import '../../features/llm/presentation/llm_providers_screen.dart';
import '../../features/note/presentation/edit_entry_screen.dart';
import '../../features/note/presentation/insert_screen.dart';
import '../../features/review/presentation/review_screen.dart';
import '../../features/settings/domain/settings.dart';
import '../../features/settings/presentation/providers.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../di/providers.dart';
import '../l10n/app_localizations.dart';
import '../theme/theme.dart';
import 'routes.dart';

class NaraiApp extends ConsumerWidget {
  const NaraiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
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
      theme: naraiLightTheme(),
      darkTheme: naraiDarkTheme(),
      themeMode: switch (settings.theme) {
        ThemeSetting.system => ThemeMode.system,
        ThemeSetting.light => ThemeMode.light,
        ThemeSetting.dark => ThemeMode.dark,
      },
      home: const _Home(),
      routes: naraiRoutes(),
    );
  }
}

/// Asks for a Dictionary Pack once, then stays on the Deck list.
class _Home extends ConsumerWidget {
  const _Home();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dictionary = ref.watch(dictionaryServiceProvider);
    if (dictionary == null) return const DeckListScreen();
    return StreamBuilder<DictionaryStatus>(
      stream: dictionary.changes,
      builder: (context, _) => dictionary.pack == null
          ? const DictionaryPackScreen()
          : const DeckListScreen(),
    );
  }
}

Deck _deckArgument(BuildContext context) =>
    ModalRoute.of(context)!.settings.arguments as Deck;

Map<String, WidgetBuilder> naraiRoutes() => {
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
  Routes.dictionaryPack: (_) => const DictionaryPackScreen(),
  Routes.settings: (_) => const SettingsScreen(),
};
