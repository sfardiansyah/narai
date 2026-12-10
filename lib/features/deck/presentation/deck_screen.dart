import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/load_error.dart';
import '../../note/domain/card.dart' as domain;
import '../../note/domain/entry.dart';
import 'labels.dart';
import 'providers.dart';
import '../domain/deck.dart';

class DeckScreen extends ConsumerWidget {
  const DeckScreen({super.key, required this.deck});

  final Deck deck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(deckProvider(deck.id)).value ?? deck;
    final entries = ref.watch(entriesProvider(deck.id));

    return Scaffold(
      appBar: AppBar(
        title: Text(current.name),
        actions: [
          IconButton(
            tooltip: l10n.attributionTitle,
            icon: const Icon(Icons.info_outline),
            onPressed: () =>
                Navigator.of(context).pushNamed(Routes.attribution),
          ),
          IconButton(
            tooltip: l10n.deckSettings,
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.of(context)
                  .pushNamed(Routes.deckSettings, arguments: current);
              ref.invalidate(deckProvider(deck.id));
            },
          ),
          IconButton(
            tooltip: l10n.startReview,
            icon: const Icon(Icons.play_arrow),
            onPressed: () =>
                Navigator.of(context)
                    .pushNamed(Routes.review, arguments: current),
          ),
          IconButton(
            tooltip: l10n.addEntry,
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Navigator.of(context)
                  .pushNamed(Routes.insert, arguments: current);
              ref.invalidate(entriesProvider(deck.id));
            },
          ),
          if (kDebugMode)
            IconButton(
              tooltip: 'Model bake-off',
              icon: const Icon(Icons.science),
              onPressed: () => Navigator.of(context).pushNamed(Routes.bakeOff),
            ),
          if (kDebugMode)
            IconButton(
              tooltip: 'Ruri embedding spike',
              icon: const Icon(Icons.science_outlined),
              onPressed: () =>
                  Navigator.of(context).pushNamed(Routes.embeddingSpike),
            ),
        ],
      ),
      body: SafeArea(
        child: entries.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => LoadError(
            onRetry: () => ref.invalidate(entriesProvider(deck.id)),
          ),
          data: (entries) => entries.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(l10n.noEntries, textAlign: TextAlign.center),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: entries.length,
                  itemBuilder: (context, index) => _EntryTile(
                    entry: entries[index].entry,
                    cards: entries[index].cards,
                  ),
                ),
        ),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.cards});

  final Entry entry;
  final List<domain.Card> cards;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final directions = [
      for (final card in cards)
        '${faceLabel(card.promptFace, l10n)} → '
            '${faceLabel(card.answerFace, l10n)}',
    ].join(' · ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(entry.kanji, style: theme.textTheme.titleLarge),
                ),
                Text(
                  l10n.cardsCount(cards.length),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            if (entry.hasReading)
              Text(entry.reading, style: theme.textTheme.bodyMedium),
            Text(entry.gloss),
            if (directions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(directions, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
