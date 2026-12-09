import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../dictionary/domain/dictionary_status.dart';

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
    return switch (status) {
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
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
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
              LinearProgressIndicator(value: fraction),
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
  }
}

String _megabytes(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);
