import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Asks before the user leaves a form with unsaved changes. [isDirty] is read
/// again whenever [listenable] fires or the form rebuilds.
class UnsavedChangesScope extends StatelessWidget {
  const UnsavedChangesScope({
    super.key,
    required this.listenable,
    required this.isDirty,
    required this.child,
  });

  final Listenable listenable;
  final bool Function() isDirty;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: listenable,
    builder: (context, child) => PopScope(
      canPop: !isDirty(),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmDiscard(context)) navigator.pop();
      },
      child: child!,
    ),
    child: child,
  );
}

Future<bool> _confirmDiscard(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final discard = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.discardChangesTitle),
      content: Text(l10n.discardChangesBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.keepEditing),
        ),
        FilledButton(
          key: const Key('discard.confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.discardChanges),
        ),
      ],
    ),
  );
  return discard ?? false;
}
