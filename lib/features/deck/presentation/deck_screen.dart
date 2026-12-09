import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/load_error.dart';
import '../../dictionary/domain/dictionary_status.dart';
import 'dictionary_banner.dart';
import '../../note/domain/card.dart' as domain;
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import 'providers.dart';

class DeckScreen extends ConsumerWidget {
  const DeckScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final entries = ref.watch(entriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.deckTitle),
        actions: [
          IconButton(
            tooltip: l10n.attributionTitle,
            icon: const Icon(Icons.info_outline),
            onPressed: () =>
                Navigator.of(context).pushNamed(Routes.attribution),
          ),
          IconButton(
            tooltip: l10n.startReview,
            icon: const Icon(Icons.play_arrow),
            onPressed: () => Navigator.of(context).pushNamed(Routes.review),
          ),
          IconButton(
            tooltip: l10n.addEntry,
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Navigator.of(context).pushNamed(Routes.insert);
              ref.invalidate(entriesProvider);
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
              child: entries.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) =>
                    LoadError(onRetry: () => ref.invalidate(entriesProvider)),
                data: (entries) => entries.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l10n.noEntries,
                            textAlign: TextAlign.center,
                          ),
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
          ],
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
        '${_faceLabel(card.promptFace, l10n)} → '
            '${_faceLabel(card.answerFace, l10n)}',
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

String _faceLabel(Face face, AppLocalizations l10n) => switch (face) {
  Face.kanji => l10n.faceKanji,
  Face.reading => l10n.faceReading,
  Face.gloss => l10n.faceGloss,
};
