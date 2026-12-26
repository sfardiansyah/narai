import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/page_body.dart';
import '../domain/deck.dart';
import 'labels.dart';

const _nameField = Key('deck.name');
const _languageField = Key('deck.language');
const _saveButton = Key('deck.save');

class CreateDeckScreen extends ConsumerStatefulWidget {
  const CreateDeckScreen({super.key});

  @override
  ConsumerState<CreateDeckScreen> createState() => _CreateDeckScreenState();
}

class _CreateDeckScreenState extends ConsumerState<CreateDeckScreen> {
  final _name = TextEditingController();
  GlossLanguage? _language;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canSave =>
      !_saving && _name.text.trim().isNotEmpty && _language != null;

  Future<void> _save() async {
    final language = _language;
    if (!_canSave || language == null) return;

    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(deckRepositoryProvider)
          .create(name: _name.text, language: language, now: DateTime.now());
      if (!mounted) return;
      Navigator.of(context).maybePop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.deckSaveError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.createDeck),
        actions: [
          TextButton(
            key: _saveButton,
            onPressed: _canSave ? _save : null,
            child: Text(l10n.save),
          ),
        ],
      ),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            TextField(
              key: _nameField,
              controller: _name,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l10n.deckName),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<GlossLanguage>(
              isExpanded: true,
              key: _languageField,
              initialValue: _language,
              decoration: InputDecoration(labelText: l10n.glossLanguage),
              items: [
                for (final language in GlossLanguage.values)
                  DropdownMenuItem(
                    value: language,
                    child: Text(glossLanguageLabel(language, l10n)),
                  ),
              ],
              onChanged: (language) => setState(() => _language = language),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.deckLanguageLocked,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
