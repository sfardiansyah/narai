import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/dictionary_banner.dart';
import '../../../core/widgets/page_body.dart';
import '../domain/dictionary_release.dart';
import '../domain/dictionary_status.dart';

/// Chooses the Dictionary Pack: the first screen of a new install, and later
/// opened from Settings to switch.
class DictionaryPackScreen extends ConsumerStatefulWidget {
  const DictionaryPackScreen({super.key});

  @override
  ConsumerState<DictionaryPackScreen> createState() =>
      _DictionaryPackScreenState();
}

class _DictionaryPackScreenState extends ConsumerState<DictionaryPackScreen> {
  DictionaryPack? _selected;

  void _choose(DictionaryDownloads dictionary, DictionaryPack pack) {
    try {
      dictionary.choose(pack);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).settingsSaveError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dictionary = ref.watch(dictionaryServiceProvider);
    if (dictionary == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dictionaryPackTitle)),
      body: PageBody(
        child: StreamBuilder<DictionaryStatus>(
          stream: dictionary.changes,
          builder: (context, _) {
            final chosen = dictionary.pack;
            final selected = _selected ?? chosen ?? DictionaryPack.n5n1;
            return Column(
              children: [
                if (chosen != null) const DictionaryBanner(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      Text(
                        chosen == null
                            ? l10n.dictionaryPackIntro
                            : l10n.dictionaryPackSwitchHelp,
                      ),
                      const SizedBox(height: 16),
                      RadioGroup<DictionaryPack>(
                        groupValue: selected,
                        onChanged: (pack) => setState(() => _selected = pack),
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (final pack in DictionaryPack.values)
                                RadioListTile<DictionaryPack>(
                                  key: Key('dictionaryPack.${pack.name}'),
                                  value: pack,
                                  title: Text(
                                    l10n.dictionaryPackName(pack.name),
                                  ),
                                  subtitle: Text(
                                    l10n.dictionaryPackDetails(pack.name),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const Key('dictionaryPack.confirm'),
                        onPressed: selected == chosen
                            ? null
                            : () => _choose(dictionary, selected),
                        child: Text(
                          selected == dictionary.installedPack
                              ? l10n.dictionaryPackKeep
                              : l10n.dictionaryDownload,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
