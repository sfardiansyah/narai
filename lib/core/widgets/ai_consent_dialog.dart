import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Asks before the first data-bearing call to [provider]. The caller persists
/// the answer per provider; declining leaves the provider unusable for AI.
Future<bool> confirmAiConsent(
  BuildContext context, {
  required String provider,
}) async {
  final l10n = AppLocalizations.of(context);
  final agreed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.aiConsentTitle),
      content: Text(l10n.aiConsentBody(provider)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.aiConsentDecline),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.aiConsentAgree),
        ),
      ],
    ),
  );
  return agreed ?? false;
}
