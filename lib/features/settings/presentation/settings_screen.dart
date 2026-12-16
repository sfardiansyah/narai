import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../domain/settings.dart';
import 'providers.dart';

const _themeField = Key('settings.theme');
const _questionFontField = Key('settings.questionFont');
const _saveButton = Key('settings.save');

/// Global appearance settings: theme and question font.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  AppSettings? _settings;
  Future<void> _saving = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    AppSettings settings;
    try {
      settings = await ref.read(settingsRepositoryProvider).load();
    } catch (_) {
      settings = const AppSettings();
    }
    if (!mounted) return;
    setState(() => _settings = settings);
  }

  void _change(AppSettings settings) {
    setState(() => _settings = settings);
    _persist(settings);
  }

  Future<void> _persist(AppSettings settings) {
    _saving = _saving.then((_) async {
      try {
        await ref.read(settingsRepositoryProvider).save(settings);
        ref.invalidate(appSettingsProvider);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).settingsSaveError),
          ),
        );
      }
    });
    return _saving;
  }

  Future<void> _save() async {
    final settings = _settings;
    if (settings == null) return;
    await _persist(settings);
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = _settings;
    if (settings == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.settings)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings),
        actions: [
          TextButton(
            key: _saveButton,
            onPressed: _save,
            child: Text(l10n.save),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              l10n.appearance,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ThemeSetting>(
              key: _themeField,
              initialValue: settings.theme,
              decoration: InputDecoration(
                labelText: l10n.theme,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final theme in ThemeSetting.values)
                  DropdownMenuItem(
                    value: theme,
                    child: Text(_themeLabel(theme, l10n)),
                  ),
              ],
              onChanged: (theme) {
                if (theme != null) _change(_settings!.copyWith(theme: theme));
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<QuestionFont>(
              key: _questionFontField,
              initialValue: settings.questionFont,
              decoration: InputDecoration(
                labelText: l10n.questionFont,
                helperText: l10n.questionFontHelp,
                helperMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final font in QuestionFont.values)
                  DropdownMenuItem(
                    value: font,
                    child: Text(_fontLabel(font, l10n)),
                  ),
              ],
              onChanged: (font) {
                if (font != null) {
                  _change(_settings!.copyWith(questionFont: font));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _themeLabel(ThemeSetting theme, AppLocalizations l10n) =>
    switch (theme) {
      ThemeSetting.system => l10n.themeSystem,
      ThemeSetting.light => l10n.themeLight,
      ThemeSetting.dark => l10n.themeDark,
    };

String _fontLabel(QuestionFont font, AppLocalizations l10n) => switch (font) {
  QuestionFont.mincho => l10n.questionFontMincho,
  QuestionFont.gothic => l10n.questionFontGothic,
  QuestionFont.textbook => l10n.questionFontTextbook,
};
