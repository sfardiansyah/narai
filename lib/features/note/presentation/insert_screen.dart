import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../deck/domain/deck.dart';
import '../../dictionary/domain/dictionary.dart';
import '../application/insert_entry.dart';
import 'providers.dart';

const _kanjiField = Key('entry.kanji');
const _readingField = Key('entry.reading');
const _glossField = Key('entry.gloss');
const _saveButton = Key('entry.save');

/// Looks words up in the bundled dictionary while the user types, then turns
/// the form into an Entry with its six (or two) Cards.
class InsertScreen extends ConsumerStatefulWidget {
  const InsertScreen({super.key, required this.deck});

  final Deck deck;

  @override
  ConsumerState<InsertScreen> createState() => _InsertScreenState();
}

class _InsertScreenState extends ConsumerState<InsertScreen> {
  final _kanji = TextEditingController();
  final _reading = TextEditingController();
  final _gloss = TextEditingController();
  Timer? _debounce;
  int _request = 0;
  List<DictionaryWord>? _matches;
  bool _failed = false;
  bool _notReady = false;
  bool _readingEdited = false;
  bool _saving = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _kanji.dispose();
    _reading.dispose();
    _gloss.dispose();
    super.dispose();
  }

  void _onKanjiChanged(String text) {
    _debounce?.cancel();
    final request = ++_request;
    final query = text.trim();
    setState(() {
      _readingEdited = false;
      if (query.isEmpty) {
        _matches = null;
        _failed = false;
        _notReady = false;
      }
      _reading.text = '';
      _gloss.text = '';
    });
    if (query.isEmpty) return;
    _debounce = Timer(
      const Duration(milliseconds: 250),
      () => _lookup(query, request),
    );
  }

  Future<void> _lookup(String query, int request) async {
    try {
      final matches = await ref.read(readingSourceProvider).search(query);
      if (!mounted || request != _request) return;
      final exact = matches.where((word) => word.headword == query).firstOrNull;
      final typedReading = matches
          .where((word) => word.reading == query)
          .firstOrNull;
      final word = exact ?? typedReading;
      setState(() {
        _matches = matches;
        _failed = false;
        _notReady = false;
        if (!_readingEdited) {
          _reading.text = word?.reading ?? '';
        }
      });
    } on DictionaryNotReady {
      if (!mounted || request != _request) return;
      setState(() {
        _matches = null;
        _failed = false;
        _notReady = true;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _matches = null;
        _failed = true;
        _notReady = false;
      });
    }
  }

  void _select(DictionaryWord word) {
    _debounce?.cancel();
    _request++;
    setState(() {
      _kanji.text = word.headword;
      _reading.text = word.reading;
      _readingEdited = false;
      _matches = null;
      _failed = false;
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final kanji = _kanji.text.trim();
    final gloss = _gloss.text.trim();
    if (_saving ||
        kanji.isEmpty ||
        _reading.text.trim().isEmpty ||
        gloss.isEmpty) {
      return;
    }

    setState(() => _saving = true);
    try {
      final result = await ref.read(insertEntryProvider)(
        deck: widget.deck,
        kanji: kanji,
        reading: _reading.text,
        gloss: gloss,
        now: DateTime.now(),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      switch (result) {
        case EntryInserted():
          Navigator.of(context).maybePop();
        case DuplicateEntry():
          _show(l10n.duplicateEntry);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _show(l10n.saveError);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canSave =
        !_saving &&
        _kanji.text.trim().isNotEmpty &&
        _reading.text.trim().isNotEmpty &&
        _gloss.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.addEntry),
        actions: [
          TextButton(
            key: _saveButton,
            onPressed: canSave ? _save : null,
            child: Text(l10n.save),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextField(
              key: _kanjiField,
              controller: _kanji,
              autofocus: true,
              onChanged: _onKanjiChanged,
              decoration: InputDecoration(
                labelText: l10n.japaneseSpelling,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: _readingField,
              controller: _reading,
              onChanged: (_) {
                _readingEdited = true;
                setState(() {});
              },
              decoration: InputDecoration(
                labelText: l10n.reading,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: _glossField,
              controller: _gloss,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: l10n.gloss,
                helperText: switch (widget.deck.language) {
                  GlossLanguage.id => l10n.languageIndonesian,
                  GlossLanguage.en => l10n.languageEnglish,
                },
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (_notReady)
              Text(l10n.dictionaryNotReady)
            else if (_failed)
              Text(
                l10n.lookupError,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              )
            else if (_matches case final matches? when matches.isEmpty)
              Text(l10n.dictionaryNoMatch)
            else if (_matches case final matches?)
              for (final word in matches)
                _Suggestion(word: word, onTap: () => _select(word)),
          ],
        ),
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({required this.word, required this.onTap});

  final DictionaryWord word;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final details = [
      if (word.headword != word.reading) word.reading,
      _partOfSpeech(word.partOfSpeech, l10n),
      if (word.jlptLevel case final level?) l10n.jlptLevel(level),
    ].join(' · ');

    return Card(
      child: ListTile(
        title: Text(word.headword),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(details),
            if (word.definition.isNotEmpty)
              Text(word.definition, style: theme.textTheme.bodySmall),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// Groups JMdict tags into the vocabulary categories a learner recognises.
String _partOfSpeech(List<String> tags, AppLocalizations l10n) {
  final labels = <String>{};
  for (final tag in tags) {
    if (tag == 'n' || tag.startsWith('n-') || tag == 'pn') {
      labels.add(l10n.posNoun);
    } else if (tag.startsWith('v') || tag.startsWith('aux-v')) {
      labels.add(l10n.posVerb);
    } else if (tag.startsWith('adj')) {
      labels.add(l10n.posAdjective);
    } else if (tag.startsWith('adv')) {
      labels.add(l10n.posAdverb);
    } else if (tag == 'exp') {
      labels.add(l10n.posExpression);
    } else if (tag == 'conj') {
      labels.add(l10n.posConjunction);
    } else if (tag == 'prt') {
      labels.add(l10n.posParticle);
    } else if (tag == 'ctr') {
      labels.add(l10n.posCounter);
    } else if (tag == 'pref') {
      labels.add(l10n.posPrefix);
    } else if (tag == 'suf') {
      labels.add(l10n.posSuffix);
    }
  }
  return labels.isEmpty ? l10n.posOther : labels.join(', ');
}
