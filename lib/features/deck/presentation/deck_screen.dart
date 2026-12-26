import 'dart:async';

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
import '../../note/domain/repositories.dart';
import '../../review/presentation/providers.dart';
import '../../settings/domain/settings.dart';
import '../../settings/presentation/providers.dart';
import 'providers.dart';
import '../domain/deck.dart';

enum _DeckAction { settings, regenerate, about, delete }

enum _EntryAction { edit, regenerate, delete }

class DeckScreen extends ConsumerWidget {
  const DeckScreen({super.key, required this.deck});

  final Deck deck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(deckProvider(deck.id)).value ?? deck;
    final entries = ref.watch(entriesProvider(deck.id));
    final hasEntries = entries.value?.isNotEmpty ?? false;
    final fontController = ref.watch(questionFontControllerProvider);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();

    return Scaffold(
      appBar: AppBar(
        title: Text(current.name, locale: const Locale('ja')),
        actions: [
          PopupMenuButton<_DeckAction>(
            key: const Key('deck.menu'),
            onSelected: (action) => _onMenu(context, ref, current, action),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _DeckAction.settings,
                child: Text(l10n.deckSettings),
              ),
              PopupMenuItem(
                value: _DeckAction.regenerate,
                child: Text(l10n.regenerateDecoys),
              ),
              PopupMenuItem(
                value: _DeckAction.about,
                child: Text(l10n.attributionTitle),
              ),
              PopupMenuItem(
                value: _DeckAction.delete,
                child: Text(l10n.deleteDeck),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: hasEntries
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('deck.addEntry'),
                        onPressed: () => _addEntry(context, ref, current),
                        child: Text(l10n.addEntry),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        key: const Key('deck.startReview'),
                        onPressed: () =>
                            Navigator.of(context)
                                .pushNamed(Routes.review, arguments: current),
                        child: Text(l10n.review),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: ListenableBuilder(
        listenable: fontController,
        builder: (context, _) => SafeArea(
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
                      key: const Key('deck.addEntry'),
                      onPressed: () => _addEntry(context, ref, current),
                      icon: const Icon(Icons.note_add_outlined),
                      label: Text(l10n.addEntry),
                    ),
                  )
                : _EntryList(
                    entries: entries,
                    questionFamily: fontController.familyFor(
                      settings.questionFont,
                    ),
                    onEdit: (entry) async {
                      await Navigator.of(context).pushNamed(
                        Routes.editEntry,
                        arguments: (deck: current, entry: entry),
                      );
                      ref.invalidate(entriesProvider(deck.id));
                      ref.invalidate(deckProvider(deck.id));
                    },
                    onRegenerate: (entry) =>
                        _regenerateEntry(context, ref, current, entry),
                    onDelete: (entry) => _deleteEntry(context, ref, entry),
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _addEntry(BuildContext context, WidgetRef ref, Deck deck) async {
    await Navigator.of(context).pushNamed(Routes.insert, arguments: deck);
    ref.invalidate(entriesProvider(deck.id));
  }

  Future<void> _onMenu(
    BuildContext context,
    WidgetRef ref,
    Deck current,
    _DeckAction action,
  ) async {
    switch (action) {
      case _DeckAction.settings:
        await Navigator.of(context)
            .pushNamed(Routes.deckSettings, arguments: current);
        ref.invalidate(deckProvider(deck.id));
        ref.invalidate(entriesProvider(deck.id));
      case _DeckAction.regenerate:
        await _regenerateDeck(context, ref, current);
      case _DeckAction.about:
        await Navigator.of(context).pushNamed(Routes.attribution);
      case _DeckAction.delete:
        await _deleteDeck(context, ref, current);
    }
  }

  Future<void> _deleteEntry(
    BuildContext context,
    WidgetRef ref,
    Entry entry,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (!await _confirmDelete(
          context,
          title: l10n.deleteEntry,
          body: l10n.deleteEntryConfirm(entry.kanji),
        ) ||
        !context.mounted) {
      return;
    }
    try {
      await ref.read(entryRepositoryProvider).delete(entry.id);
      if (!context.mounted) return;
      ref.invalidate(entriesProvider(deck.id));
      _afterDelete(ref);
    } catch (_) {
      if (context.mounted) _showDeleteError(context, l10n);
    }
  }

  Future<void> _deleteDeck(
    BuildContext context,
    WidgetRef ref,
    Deck deck,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      final entries = await ref.read(entriesProvider(deck.id).future);
      if (!context.mounted ||
          !await _confirmDelete(
            context,
            title: l10n.deleteDeck,
            body: l10n.deleteDeckConfirm(deck.name, entries.length),
          ) ||
          !context.mounted) {
        return;
      }
      await ref.read(deckRepositoryProvider).delete(deck.id);
      if (!context.mounted) return;
      _afterDelete(ref);
      // The deck list reloads when this screen closes.
      Navigator.of(context).pop();
    } catch (_) {
      if (context.mounted) _showDeleteError(context, l10n);
    }
  }

  /// A planned reminder may count Cards that no longer exist.
  void _afterDelete(WidgetRef ref) {
    ref.invalidate(reviewCountProvider);
    final reminders = ref.read(reminderServiceProvider);
    if (reminders == null) return;
    unawaited(
      ref
          .read(appSettingsProvider.future)
          .then(reminders.sync)
          .catchError((_) {}),
    );
  }

  void _showDeleteError(BuildContext context, AppLocalizations l10n) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.deleteError)));

  Future<bool> _confirmDelete(
    BuildContext context, {
    required String title,
    required String body,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('deck.confirmDelete'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(title),
          ),
        ],
      ),
    );
    return confirmed ?? false;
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

class _EntryList extends StatefulWidget {
  const _EntryList({
    required this.entries,
    required this.questionFamily,
    required this.onEdit,
    required this.onRegenerate,
    required this.onDelete,
  });

  final List<EntryWithCards> entries;
  final String? questionFamily;
  final ValueChanged<Entry> onEdit;
  final ValueChanged<Entry> onRegenerate;
  final ValueChanged<Entry> onDelete;

  @override
  State<_EntryList> createState() => _EntryListState();
}

class _EntryListState extends State<_EntryList> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final found = [
      for (final item in widget.entries)
        if (item.entry.matches(_search.text)) item,
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            key: const Key('deck.search'),
            controller: _search,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l10n.searchEntries,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.clearSearch,
                      onPressed: () => setState(_search.clear),
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
        ),
        Expanded(
          child: found.isEmpty
              ? EmptyState(
                  icon: Icons.search_off,
                  message: l10n.noMatchingEntries,
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: found.length,
                  itemBuilder: (context, index) {
                    final EntryWithCards(:entry, :cards, :failedPools) =
                        found[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _EntryTile(
                        entry: entry,
                        cards: cards,
                        failedPools: failedPools,
                        questionFamily: widget.questionFamily,
                        onEdit: () => widget.onEdit(entry),
                        onRegenerate: () => widget.onRegenerate(entry),
                        onDelete: () => widget.onDelete(entry),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.cards,
    required this.failedPools,
    required this.questionFamily,
    required this.onEdit,
    required this.onRegenerate,
    required this.onDelete,
  });

  final Entry entry;
  final List<domain.Card> cards;
  final Set<Face> failedPools;
  final String? questionFamily;
  final VoidCallback onEdit;
  final VoidCallback onRegenerate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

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
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontFamily: questionFamily,
                          ),
                        ),
                        if (entry.hasReading) ...[
                          const SizedBox(height: 2),
                          Text(
                            entry.reading,
                            locale: const Locale('ja'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontFamily: questionFamily,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<_EntryAction>(
                    key: Key('entry.menu.${entry.id}'),
                    tooltip: l10n.moreActions,
                    onSelected: (action) => switch (action) {
                      _EntryAction.edit => onEdit(),
                      _EntryAction.regenerate => onRegenerate(),
                      _EntryAction.delete => onDelete(),
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: _EntryAction.edit,
                        child: Text(l10n.editEntry),
                      ),
                      PopupMenuItem(
                        value: _EntryAction.regenerate,
                        child: Text(l10n.regenerateDecoys),
                      ),
                      PopupMenuItem(
                        value: _EntryAction.delete,
                        child: Text(l10n.deleteEntry),
                      ),
                    ],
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
            ],
          ),
        ),
      ),
    );
  }
}
