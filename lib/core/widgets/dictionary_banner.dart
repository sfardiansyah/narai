import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/dictionary/domain/dictionary_status.dart';
import '../di/providers.dart';
import '../l10n/app_localizations.dart';

/// The [DictionaryDownloadBanner] wired to the running download service.
class DictionaryBanner extends ConsumerWidget {
  const DictionaryBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dictionary = ref.watch(dictionaryServiceProvider);
    if (dictionary == null) return const SizedBox.shrink();
    return StreamBuilder<DictionaryStatus>(
      initialData: dictionary.status,
      stream: dictionary.changes,
      builder: (context, snapshot) => DictionaryDownloadBanner(
        status: snapshot.data ?? const DictionaryChecking(),
        onRetry: dictionary.refresh,
        onCancel: dictionary.cancel,
      ),
    );
  }
}

/// Shows the background Dictionary Pack download, its size, and the controls
/// to cancel or resume it. A ready pack renders nothing.
class DictionaryDownloadBanner extends StatelessWidget {
  const DictionaryDownloadBanner({
    super.key,
    required this.status,
    required this.onRetry,
    required this.onCancel,
  });

  final DictionaryStatus status;
  final VoidCallback onRetry;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final content = switch (status) {
      DictionaryReady() => const SizedBox.shrink(),
      DictionaryChecking() => ListTile(
        key: const Key('dictionary.checking'),
        leading: const SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        title: Text(l10n.dictionaryChecking),
      ),
      DictionaryDownloading(:final received, :final total, :final fraction) =>
        Padding(
          key: const Key('dictionary.downloading'),
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${l10n.dictionaryDownloading} · '
                      '${_megabytes(received)} / ${_megabytes(total)} MB',
                    ),
                  ),
                  TextButton(
                    key: const Key('dictionary.cancel'),
                    onPressed: onCancel,
                    child: Text(l10n.dictionaryCancel),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ],
          ),
        ),
      DictionaryUnavailable(problem: DictionaryProblem.paused) => ListTile(
        key: const Key('dictionary.paused'),
        title: Text(l10n.dictionaryPaused),
        trailing: TextButton(
          key: const Key('dictionary.resume'),
          onPressed: onRetry,
          child: Text(l10n.dictionaryResume),
        ),
      ),
      DictionaryUnavailable(problem: DictionaryProblem.notDownloaded) =>
        ListTile(
          key: const Key('dictionary.notDownloaded'),
          title: Text(l10n.dictionaryNotDownloaded),
          trailing: TextButton(
            key: const Key('dictionary.download'),
            onPressed: onRetry,
            child: Text(l10n.dictionaryDownload),
          ),
        ),
      DictionaryUnavailable() => ListTile(
        key: const Key('dictionary.failed'),
        title: Text(l10n.dictionaryFailed),
        trailing: TextButton(
          key: const Key('dictionary.retry'),
          onPressed: onRetry,
          child: Text(l10n.retry),
        ),
      ),
    };
    if (status is DictionaryReady) return content;
    return Material(
      color: scheme.surfaceContainerLow,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          content,
          Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
        ],
      ),
    );
  }
}

String _megabytes(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);
