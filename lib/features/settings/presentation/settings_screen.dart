import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/section_header.dart';
import '../../deck/presentation/providers.dart';
import '../../dictionary/domain/dictionary_status.dart';
import '../../llm/presentation/providers.dart';
import '../../review/presentation/providers.dart';
import '../domain/backup.dart';
import '../domain/settings.dart';
import 'providers.dart';

const _themeField = Key('settings.theme');
const _questionFontField = Key('settings.questionFont');
const _autoAdvanceField = Key('settings.autoAdvance');
const _saveButton = Key('settings.save');
const _exportButton = Key('settings.export');
const _importButton = Key('settings.import');
const _importConfirm = Key('settings.importConfirm');
const _backupProgress = Key('settings.backupProgress');

/// Global settings: appearance, review behaviour and backup.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  AppSettings? _settings;
  Future<void> _saving = Future<void>.value();
  bool _backupBusy = false;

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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportBackup() async {
    setState(() => _backupBusy = true);
    try {
      final contents = await ref.read(backupRepositoryProvider).export();
      final saved = await ref
          .read(backupFileStoreProvider)
          .save('narai-backup.json', contents);
      if (!mounted) return;
      if (saved) _showMessage(AppLocalizations.of(context).backupExported);
    } catch (_) {
      if (!mounted) return;
      _showMessage(AppLocalizations.of(context).backupExportError);
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _importBackup() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.backupImportConfirmTitle),
        content: Text(l10n.backupImportConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: _importConfirm,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.importBackup),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _backupBusy = true);
    try {
      final contents = await ref.read(backupFileStoreProvider).read();
      if (contents == null) return;
      final oldProviderIds = await _providerIds();
      await ref.read(backupRepositoryProvider).import(contents);
      await _clearKeys({...oldProviderIds, ...await _providerIds()});
      if (!mounted) return;
      ref.invalidate(appSettingsProvider);
      ref.invalidate(decksProvider);
      ref.invalidate(deckProvider);
      ref.invalidate(entriesProvider);
      ref.invalidate(reviewCountProvider);
      ref.invalidate(llmProvidersProvider);
      ref.invalidate(llmRoutesProvider);
      ref.invalidate(providerUsageProvider);
      await _load();
      if (!mounted) return;
      final reminders = ref.read(reminderServiceProvider);
      if (reminders != null && _settings != null) {
        unawaited(
          reminders
              .sync(_settings!, requestPermission: _settings!.reminderEnabled)
              .catchError((_) {}),
        );
      }
      _showMessage(AppLocalizations.of(context).backupImported);
    } on BackupException catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      _showMessage(switch (error.error) {
        BackupError.invalidFile => l10n.backupInvalidFile,
        BackupError.unsupportedSchemaVersion => l10n.backupVersionMismatch(
          error.foundVersion ?? 0,
          error.supportedVersion ?? 0,
        ),
      });
    } catch (_) {
      if (!mounted) return;
      _showMessage(AppLocalizations.of(context).backupImportError);
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<Set<int>> _providerIds() async {
    try {
      final providers = await ref.read(llmRepositoryProvider).providers();
      return providers.map((provider) => provider.id).whereType<int>().toSet();
    } catch (_) {
      return const {};
    }
  }

  /// Provider ids are restored from the backup, so old device keys must not
  /// stay attached to rows that may now describe another provider.
  Future<void> _clearKeys(Set<int> providerIds) async {
    if (providerIds.isEmpty) return;
    try {
      final keys = ref.read(llmKeyStoreProvider);
      for (final id in providerIds) {
        await keys.delete(id);
      }
    } catch (_) {
      // Best effort: a test or preview may not wire secure storage.
    }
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

    // Leaving mid-import would skip the refresh and leave old data on screen.
    return PopScope(
      canPop: !_backupBusy,
      child: Scaffold(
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
        body: PageBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              SectionHeader(l10n.appearance),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<ThemeSetting>(
                        isExpanded: true,
                        key: _themeField,
                        initialValue: settings.theme,
                        decoration: InputDecoration(labelText: l10n.theme),
                        items: [
                          for (final theme in ThemeSetting.values)
                            DropdownMenuItem(
                              value: theme,
                              child: Text(_themeLabel(theme, l10n)),
                            ),
                        ],
                        onChanged: (theme) {
                          if (theme != null) {
                            _change(_settings!.copyWith(theme: theme));
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<QuestionFont>(
                        isExpanded: true,
                        key: _questionFontField,
                        initialValue: settings.questionFont,
                        decoration: InputDecoration(
                          labelText: l10n.questionFont,
                          helperText: l10n.questionFontHelp,
                          helperMaxLines: 3,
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
              ),
              const SizedBox(height: 8),
              SectionHeader(l10n.review),
              Card(
                child: SwitchListTile.adaptive(
                  key: _autoAdvanceField,
                  title: Text(l10n.autoAdvance),
                  subtitle: Text(l10n.autoAdvanceHelp),
                  value: settings.autoAdvance,
                  onChanged: (enabled) =>
                      _change(_settings!.copyWith(autoAdvance: enabled)),
                ),
              ),
              const SizedBox(height: 8),
              SectionHeader(l10n.backup),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton.icon(
                        key: _exportButton,
                        onPressed: _backupBusy ? null : _exportBackup,
                        icon: const Icon(Icons.upload_file),
                        label: Text(l10n.exportBackup),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: _importButton,
                        onPressed: _backupBusy ? null : _importBackup,
                        icon: const Icon(Icons.download),
                        label: Text(l10n.importBackup),
                      ),
                      if (_backupBusy) ...[
                        const SizedBox(height: 16),
                        const LinearProgressIndicator(key: _backupProgress),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SectionHeader(l10n.more),
              Card(
                child: Column(
                  children: [
                    if (ref.watch(dictionaryServiceProvider)
                        case final dictionary?) ...[
                      _DictionaryTile(dictionary),
                      const Divider(height: 1),
                    ],
                    ListTile(
                      key: const Key('settings.llmProviders'),
                      leading: const Icon(Icons.vpn_key_outlined),
                      title: Text(l10n.llmProviders),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          Navigator.of(context).pushNamed(Routes.llmProviders),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      key: const Key('settings.about'),
                      leading: const Icon(Icons.info_outline),
                      title: Text(l10n.attributionTitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          Navigator.of(context).pushNamed(Routes.attribution),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Names the installed Dictionary Pack, and the one replacing it if a switch
/// is under way.
class _DictionaryTile extends StatelessWidget {
  const _DictionaryTile(this.dictionary);

  final DictionaryDownloads dictionary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<DictionaryStatus>(
      stream: dictionary.changes,
      builder: (context, _) {
        final packs = {?dictionary.installedPack, ?dictionary.pack};
        return ListTile(
          key: const Key('settings.dictionaryPack'),
          leading: const Icon(Icons.menu_book_outlined),
          title: Text(l10n.dictionaryPackTitle),
          subtitle: Text(
            packs.map((pack) => l10n.dictionaryPackName(pack.name)).join(' → '),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).pushNamed(Routes.dictionaryPack),
        );
      },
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
