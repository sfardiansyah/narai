import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/empty_state.dart';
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
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: decks.length,
                        itemBuilder: (context, index) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _DeckTile(
                            summary: decks[index],
                            onTap: () => _open(context, ref, decks[index].deck),
                            onReview: () =>
                                _review(context, ref, decks[index].deck),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) =>
      _pushAndRefresh(context, ref, Routes.createDeck);

  Future<void> _open(BuildContext context, WidgetRef ref, Deck deck) =>
      _pushAndRefresh(context, ref, Routes.deck, deck);

  Future<void> _review(BuildContext context, WidgetRef ref, Deck deck) =>
      _pushAndRefresh(context, ref, Routes.review, deck);

  Future<void> _pushAndRefresh(
    BuildContext context,
    WidgetRef ref,
    String route, [
    Object? arguments,
  ]) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    ref.invalidate(decksProvider);
  }
}

class _EmptyDecks extends StatelessWidget {
  const _EmptyDecks({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.style_outlined,
      message: l10n.noDecks,
      action: FilledButton.icon(
        key: _createDeckButton,
        onPressed: onCreate,
        icon: const Icon(Icons.add),
        label: Text(l10n.createDeck),
      ),
    );
  }
}

class _DeckTile extends StatelessWidget {
  const _DeckTile({
    required this.summary,
    required this.onTap,
    required this.onReview,
  });

  final DeckWithCounts summary;
  final VoidCallback onTap;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final deck = summary.deck;
    final hasDue = summary.dueCount > 0;
    return Card(
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.style_outlined,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          deck.name,
                          locale: const Locale('ja'),
                          style: theme.textTheme.titleLarge,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          glossLanguageLabel(deck.language, l10n),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              l10n.entriesCount(summary.entryCount),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: hasDue
                                    ? scheme.primaryContainer
                                    : scheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                l10n.dueCount(summary.dueCount),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: hasDue
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
          if (hasDue)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: Key('deck.review.${deck.id}'),
                  onPressed: onReview,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(l10n.review),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
