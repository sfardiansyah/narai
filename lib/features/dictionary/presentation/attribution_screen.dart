import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';

/// Names the data sources and licences shipped through the Dictionary Pack.
class AttributionScreen extends StatelessWidget {
  const AttributionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodyMedium;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.attributionTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(l10n.attributionJmdict, style: style),
            const SizedBox(height: 16),
            Text(l10n.attributionJlpt, style: style),
            const SizedBox(height: 16),
            Text(l10n.attributionFont, style: style),
            const SizedBox(height: 16),
            Text(l10n.attributionChanges, style: style),
          ],
        ),
      ),
    );
  }
}
