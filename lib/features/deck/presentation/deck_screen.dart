import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/load_error.dart';
import '../../note/domain/card.dart' as domain;
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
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
        title: Text(current.name, locale: const Locale('ja')),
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
            tooltip: l10n.regenerateDecoys,
            icon: const Icon(Icons.refresh),
            onPressed: () => _regenerateDeck(context, ref, current),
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
              ? EmptyState(
                  icon: Icons.menu_book_outlined,
                  message: l10n.noEntries,
                  action: FilledButton.icon(
                    onPressed: () async {
                      await Navigator.of(context)
                          .pushNamed(Routes.insert, arguments: current);
                      ref.invalidate(entriesProvider(deck.id));
                    },
                    icon: const Icon(Icons.note_add_outlined),
                    label: Text(l10n.addEntry),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: entries.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _EntryTile(
                      entry: entries[index].entry,
                      cards: entries[index].cards,
                      failedPools: entries[index].failedPools,
                      onEdit: () async {
                        await Navigator.of(context).pushNamed(
                          Routes.editEntry,
                          arguments: (
                            deck: current,
                            entry: entries[index].entry,
                          ),
                        );
                        ref.invalidate(entriesProvider(deck.id));
                        ref.invalidate(deckProvider(deck.id));
                      },
                      onRegenerate: () => _regenerateEntry(
                        context,
                        ref,
                        current,
                        entries[index].entry,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _regenerateDeck(
    BuildContext context,
    WidgetRef ref,
    Deck deck,
  ) async {
    final fill = ref.read(fillDecoyPoolsProvider);
    if (fill == null) return;
    final upgrade = ref.read(upgradeDecoyPoolsProvider);
    final l10n = AppLocalizations.of(context);
    try {
      final now = DateTime.now();
      await fill.regenerateDeck(deck.id, now);
      if (upgrade != null) unawaited(upgrade.run(now));
      ref.invalidate(entriesProvider(deck.id));
      ref.invalidate(deckProvider(deck.id));
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.decoysRegenerated)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.regenerateError)));
      }
    }
  }

  Future<void> _regenerateEntry(
    BuildContext context,
    WidgetRef ref,
    Deck deck,
    Entry entry,
  ) async {
    final fill = ref.read(fillDecoyPoolsProvider);
    if (fill == null) return;
    final upgrade = ref.read(upgradeDecoyPoolsProvider);
    final l10n = AppLocalizations.of(context);
    try {
      final now = DateTime.now();
      await fill.forEntry(entry, deckId: deck.id, now: now, regenerate: true);
      if (upgrade != null) unawaited(upgrade.run(now));
      ref.invalidate(entriesProvider(deck.id));
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.decoysRegenerated)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.regenerateError)));
      }
    }
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.cards,
    required this.failedPools,
    required this.onEdit,
    required this.onRegenerate,
  });

  final Entry entry;
  final List<domain.Card> cards;
  final Set<Face> failedPools;
  final VoidCallback onEdit;
  final VoidCallback onRegenerate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final directions = [
      for (final card in cards)
        '${faceLabel(card.promptFace, l10n)} → '
            '${faceLabel(card.answerFace, l10n)}',
    ].join(' · ');

    return Card(
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.kanji,
                          locale: const Locale('ja'),
                          style: theme.textTheme.titleLarge,
                        ),
                        if (entry.hasReading) ...[
                          const SizedBox(height: 2),
                          Text(
                            entry.reading,
                            locale: const Locale('ja'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.editEntry,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    tooltip: l10n.regenerateDecoys,
                    icon: const Icon(Icons.refresh, size: 20),
                    onPressed: onRegenerate,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(entry.gloss, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      l10n.cardsCount(cards.length),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                  if (failedPools.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Tooltip(
                      message: l10n.decoyPoolFailed,
                      child: Icon(
                        Icons.error_outline,
                        size: 18,
                        color: scheme.error,
                      ),
                    ),
                  ],
                ],
              ),
              if (directions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  directions,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
