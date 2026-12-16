import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/load_error.dart';
import '../../dictionary/domain/dictionary_status.dart';
import '../domain/deck.dart';
import 'dictionary_banner.dart';
import 'labels.dart';
import 'providers.dart';

const _createDeckButton = Key('deck.create');

class DeckListScreen extends ConsumerWidget {
  const DeckListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final decks = ref.watch(decksProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.decksTitle),
        actions: [
          IconButton(
            key: const Key('deck.settings'),
            tooltip: l10n.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).pushNamed(Routes.settings),
          ),
          IconButton(
            key: const Key('deck.about'),
            tooltip: l10n.attributionTitle,
            icon: const Icon(Icons.info_outline),
            onPressed: () =>
                Navigator.of(context).pushNamed(Routes.attribution),
          ),
          IconButton(
            key: const Key('deck.llmProviders'),
            tooltip: l10n.llmProviders,
            icon: const Icon(Icons.vpn_key_outlined),
            onPressed: () =>
                Navigator.of(context).pushNamed(Routes.llmProviders),
          ),
        ],
      ),
      floatingActionButton: decks.value?.isNotEmpty ?? false
          ? FloatingActionButton.extended(
              key: _createDeckButton,
              onPressed: () => _create(context, ref),
              icon: const Icon(Icons.add),
              label: Text(l10n.createDeck),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            if (ref.watch(dictionaryServiceProvider) case final dictionary?)
              StreamBuilder<DictionaryStatus>(
                initialData: dictionary.status,
                stream: dictionary.changes,
                builder: (context, snapshot) => DictionaryDownloadBanner(
                  status: snapshot.data ?? const DictionaryChecking(),
                  onRetry: dictionary.refresh,
                  onCancel: dictionary.cancel,
                ),
              ),
            Expanded(
              child: decks.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) =>
                    LoadError(onRetry: () => ref.invalidate(decksProvider)),
                data: (decks) => decks.isEmpty
                    ? _EmptyDecks(onCreate: () => _create(context, ref))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: decks.length,
                        itemBuilder: (context, index) => _DeckTile(
                          summary: decks[index],
                          onTap: () => _open(context, ref, decks[index].deck),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    await Navigator.of(context).pushNamed(Routes.createDeck);
    ref.invalidate(decksProvider);
  }

  Future<void> _open(BuildContext context, WidgetRef ref, Deck deck) async {
    await Navigator.of(context).pushNamed(Routes.deck, arguments: deck);
    ref.invalidate(decksProvider);
  }
}

class _EmptyDecks extends StatelessWidget {
  const _EmptyDecks({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.noDecks,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: _createDeckButton,
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: Text(l10n.createDeck),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeckTile extends StatelessWidget {
  const _DeckTile({required this.summary, required this.onTap});

  final DeckWithCounts summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final deck = summary.deck;
    return Card(
      child: ListTile(
        title: Text(deck.name, locale: const Locale('ja')),
        subtitle: Text(
          '${glossLanguageLabel(deck.language, l10n)}\n'
          '${l10n.deckDetails(summary.entryCount, summary.dueCount)}',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
