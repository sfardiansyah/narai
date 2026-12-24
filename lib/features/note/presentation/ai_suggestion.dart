import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/ai_consent_dialog.dart';
import '../../llm/domain/enrich.dart';
import '../../llm/domain/llm.dart';

const _suggestButton = Key('entry.suggest');
const _acceptSuggestionButton = Key('entry.acceptSuggestion');
const _suggestionCard = Key('entry.suggestion');

/// Requests an AI meaning for an Entry form and previews it. The form decides
/// what an accepted suggestion writes.
mixin AiSuggestion<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  int _request = 0;
  bool _suggesting = false;
  Enrichment? _suggestion;

  Enrichment? get suggestion => _suggestion;

  /// Drops the preview and any reply still loading. Call inside [setState].
  void clearSuggestion() {
    _request++;
    _suggestion = null;
    _suggesting = false;
  }

  Future<void> requestSuggestion(Future<Enrichment> Function() enrich) async {
    if (_suggesting) return;
    final request = ++_request;
    setState(() {
      _suggesting = true;
      _suggestion = null;
    });
    try {
      final suggestion = await enrich();
      if (!mounted || request != _request) return;
      setState(() {
        _suggesting = false;
        _suggestion = suggestion;
      });
    } on LlmFailure catch (failure) {
      if (!mounted || request != _request) return;
      setState(() => _suggesting = false);
      final id = failure.providerId;
      if (failure.kind == LlmFailureKind.consentRequired && id != null) {
        final provider = (await ref.read(llmRepositoryProvider).providers())
            .where((provider) => provider.id == id)
            .firstOrNull;
        if (!mounted || request != _request) return;
        if (provider != null &&
            await confirmAiConsent(context, provider: provider.label)) {
          await ref.read(llmRepositoryProvider).setConsent(id, true);
          if (!mounted) return;
          await requestSuggestion(enrich);
          return;
        }
      }
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      _showFailure(switch (failure.kind) {
        LlmFailureKind.capped => l10n.suggestDailyLimit,
        LlmFailureKind.noProvider ||
        LlmFailureKind.auth ||
        LlmFailureKind.invalidRequest ||
        LlmFailureKind.consentRequired => l10n.suggestSetupFailure,
        _ => l10n.suggestTemporaryFailure,
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() => _suggesting = false);
      _showFailure(AppLocalizations.of(context).suggestFailed);
    }
  }

  void _showFailure(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// The suggest button with the preview below it. A null [onSuggest] disables
  /// the button.
  Widget suggestionControls({
    required VoidCallback? onSuggest,
    required VoidCallback onAccept,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.tonalIcon(
          key: _suggestButton,
          onPressed: _suggesting ? null : onSuggest,
          icon: _suggesting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome),
          label: Text(AppLocalizations.of(context).suggestWithAi),
        ),
      ),
      if (_suggestion case final suggestion?)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: _AiSuggestionCard(suggestion: suggestion, onAccept: onAccept),
        ),
    ],
  );
}

class _AiSuggestionCard extends StatelessWidget {
  const _AiSuggestionCard({required this.suggestion, required this.onAccept});

  final Enrichment suggestion;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      key: _suggestionCard,
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(suggestion.gloss, style: theme.textTheme.titleMedium),
            if (suggestion.example.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _FuriganaText(suggestion.example),
              ),
            if (suggestion.translation.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  suggestion.translation,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: _acceptSuggestionButton,
                onPressed: onAccept,
                child: Text(l10n.useSuggestion),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders Enrich's per-segment readings above the kanji they spell.
class _FuriganaText extends StatelessWidget {
  const _FuriganaText(this.segments);

  final List<FuriganaSegment> segments;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        for (final segment in segments)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (segment.reading.isNotEmpty)
                Text(
                  segment.reading,
                  locale: const Locale('ja'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              Text(
                segment.text,
                locale: const Locale('ja'),
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
      ],
    );
  }
}
