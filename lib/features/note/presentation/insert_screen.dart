import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/unsaved_changes_scope.dart';
import '../../deck/domain/deck.dart';
import '../../dictionary/domain/dictionary.dart';
import '../application/insert_entry.dart';
import '../domain/entry.dart';
import 'ai_suggestion.dart';
import 'providers.dart';

const _kanjiField = Key('entry.kanji');
const _readingField = Key('entry.reading');
const _glossField = Key('entry.gloss');
const _writingTypeField = Key('entry.writingType');
const _kanjiEnabledField = Key('entry.kanjiEnabled');
const _saveButton = Key('entry.save');
const _saveAndAddButton = Key('entry.saveAndAdd');
const _decoysToggle = Key('entry.decoys');

Key decoyField(int index) => Key('entry.decoy${index + 1}');

/// Looks words up in the downloaded Dictionary Pack while the user types, then
/// turns the form into an Entry with its Cards.
class InsertScreen extends ConsumerStatefulWidget {
  const InsertScreen({super.key, required this.deck});

  final Deck deck;

  @override
  ConsumerState<InsertScreen> createState() => _InsertScreenState();
}

class _InsertScreenState extends ConsumerState<InsertScreen> with AiSuggestion {
  final _kanji = TextEditingController();
  final _reading = TextEditingController();
  final _gloss = TextEditingController();
  final _decoys = List.generate(3, (_) => TextEditingController());
  final _kanjiFocus = FocusNode();
  final _readingFocus = FocusNode();
  final _glossFocus = FocusNode();
  final _scroll = ScrollController();

  /// What an accepted suggestion wrote into each field. A field still holding
  /// that text belongs to the old word and is cleared with it.
  final _autoFilled = <TextEditingController, String>{};
  Timer? _debounce;
  int _request = 0;
  List<DictionaryWord>? _matches;
  bool _failed = false;
  bool _notReady = false;
  bool _composing = false;
  bool _readingEdited = false;
  bool _saving = false;
  WritingType _writingType = WritingType.kana;
  bool _kanjiEnabled = false;
  bool _decoysOpen = false;
  List<String> _partOfSpeech = const [];
  String? _hint;
  String _exampleJa = '';
  String _exampleTr = '';

  @override
  void initState() {
    super.initState();
    _kanji.addListener(_onKanjiCommitted);
  }

  /// Confirming IME text unchanged, as with plain kana, alters only the
  /// composing range, which `TextField.onChanged` does not report.
  void _onKanjiCommitted() {
    if (_composing && !_kanji.value.composing.isValid) {
      _onKanjiChanged(_kanji.text);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _kanji.dispose();
    _reading.dispose();
    _gloss.dispose();
    for (final decoy in _decoys) {
      decoy.dispose();
    }
    _kanjiFocus.dispose();
    _readingFocus.dispose();
    _glossFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _hasKanji => containsKanji(_kanji.text);

  void _onKanjiChanged(String text) {
    _debounce?.cancel();
    _composing = _kanji.value.composing.isValid;
    if (_composing) {
      _request++;
      return;
    }
    final request = ++_request;
    final query = text.trim();
    setState(() {
      clearSuggestion();
      _readingEdited = false;
      _partOfSpeech = const [];
      _writingType = writingTypeFor(query);
      _kanjiEnabled = false;
      _hint = null;
      _exampleJa = '';
      _exampleTr = '';
      if (query.isEmpty) {
        _matches = null;
        _failed = false;
        _notReady = false;
      }
      _reading.text = '';
      _clearAutoFilled();
    });
    if (query.isEmpty) return;
    _debounce = Timer(
      const Duration(milliseconds: 200),
      () => _lookup(query, request),
    );
  }

  void _clearAutoFilled() {
    _autoFilled.forEach((field, text) {
      if (field.text == text) field.clear();
    });
    _autoFilled.clear();
  }

  void _autoFill(TextEditingController field, String text) {
    field.text = text;
    _autoFilled[field] = text;
  }

  bool get _isDirty => [
    _kanji,
    _reading,
    _gloss,
    ..._decoys,
  ].any((field) => field.text.trim().isNotEmpty);

  /// Empties the form for the next word after a save.
  void _reset() {
    _composing = false;
    _debounce?.cancel();
    _request++;
    setState(() {
      clearSuggestion();
      for (final field in [_kanji, _reading, _gloss, ..._decoys]) {
        field.clear();
      }
      _autoFilled.clear();
      _matches = null;
      _failed = false;
      _notReady = false;
      _readingEdited = false;
      _decoysOpen = false;
      _writingType = WritingType.kana;
      _kanjiEnabled = false;
      _partOfSpeech = const [];
      _hint = null;
      _exampleJa = '';
      _exampleTr = '';
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _kanjiFocus.requestFocus();
  }

  Future<void> _lookup(String query, int request) async {
    try {
      final found = await ref.read(readingSourceProvider).search(query);
      if (!mounted || request != _request) return;
      final matches =
          ([...found]..sort((a, b) {
                int rank(DictionaryWord word) => word.headword == query
                    ? 0
                    : word.reading == query
                    ? 1
                    : 2;
                final byRank = rank(a).compareTo(rank(b));
                if (byRank != 0) return byRank;
                if (a.common != b.common) return a.common ? -1 : 1;
                final byLevel = (b.jlptLevel ?? 0).compareTo(a.jlptLevel ?? 0);
                if (byLevel != 0) return byLevel;
                return a.headword.compareTo(b.headword);
              }))
              .take(10)
              .toList(growable: false);
      final exact = matches.where((word) => word.headword == query).firstOrNull;
      final typedReading = matches
          .where((word) => word.reading == query)
          .firstOrNull;
      final word = exact ?? typedReading;
      setState(() {
        _matches = matches;
        _failed = false;
        _notReady = false;
        if (!_readingEdited && word != null) {
          _reading.text = word.reading;
          _partOfSpeech = word.partOfSpeech;
          _writingType = _typeFor(word);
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

  /// The dictionary's `uk` tag wins over the spelling's script.
  WritingType _typeFor(DictionaryWord word) =>
      word.uk ? WritingType.kana : writingTypeFor(word.headword);

  void _select(DictionaryWord word) {
    _composing = false;
    _debounce?.cancel();
    _request++;
    setState(() {
      clearSuggestion();
      _kanji.text = word.headword;
      _reading.text = word.reading;
      _readingEdited = false;
      _partOfSpeech = word.partOfSpeech;
      _writingType = _typeFor(word);
      _kanjiEnabled = false;
      _hint = word.definition.isEmpty ? null : word.definition;
      _exampleJa = '';
      _exampleTr = '';
      _matches = null;
      _failed = false;
    });
  }

  Future<void> _suggest() async {
    if (_kanji.text.trim().isEmpty || _reading.text.trim().isEmpty) return;
    await requestSuggestion(
      () => ref
          .read(enrichEntryProvider)
          .call(
            word: _kanji.text.trim(),
            reading: _reading.text.trim(),
            language: widget.deck.language,
            partOfSpeech: _partOfSpeech,
            senseHint: _hint,
          ),
    );
  }

  /// Keeps typed input; the suggestion only fills empty fields. Its remaining
  /// Decoy candidates stay in the cached payload for the pool pipeline.
  void _acceptSuggestion() {
    final suggestion = this.suggestion;
    if (suggestion == null) return;
    setState(() {
      if (_gloss.text.trim().isEmpty) _autoFill(_gloss, suggestion.gloss);
      var next = 0;
      for (final field in _decoys) {
        if (field.text.trim().isNotEmpty) continue;
        if (next >= suggestion.decoys.length) break;
        _autoFill(field, suggestion.decoys[next++]);
        _decoysOpen = true;
      }
      _exampleJa = suggestion.example.map((segment) => segment.text).join();
      _exampleTr = suggestion.translation;
    });
  }

  Future<void> _save({bool addAnother = false}) async {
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
        writingType: _writingType,
        kanjiEnabled: _kanjiEnabled,
        partOfSpeech: _partOfSpeech,
        exampleJa: _exampleJa,
        exampleTr: _exampleTr,
        manualDecoys: [
          for (final decoy in _decoys)
            if (decoy.text.trim().isNotEmpty) decoy.text.trim(),
        ],
      );
      if (!mounted) return;
      setState(() => _saving = false);
      switch (result) {
        case EntryInserted():
          if (addAnother) {
            _reset();
            _show(l10n.entrySaved(kanji));
            return;
          }
          // The form is saved, so leave without the unsaved-changes check.
          final navigator = Navigator.of(context);
          if (navigator.canPop()) navigator.pop();
        case DuplicateEntry():
          _show(l10n.duplicateEntry);
        case RejectedDecoys(:final decoys):
          setState(() => _decoysOpen = true);
          _show(l10n.decoysRejected(decoys.join(', ')));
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

    return UnsavedChangesScope(
      listenable: Listenable.merge([_kanji, _reading, _gloss, ..._decoys]),
      isDirty: () => _isDirty,
      child: Scaffold(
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
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              TextField(
                key: _kanjiField,
                controller: _kanji,
                focusNode: _kanjiFocus,
                autofocus: true,
                textInputAction: TextInputAction.next,
                onEditingComplete: _readingFocus.requestFocus,
                style: const TextStyle(locale: Locale('ja')),
                onChanged: _onKanjiChanged,
                decoration: InputDecoration(labelText: l10n.japaneseSpelling),
              ),
              if (_notReady)
                _LookupMessage(l10n.dictionaryNotReady)
              else if (_failed)
                _LookupMessage(l10n.lookupError, isError: true)
              else if (_matches case final matches? when matches.isEmpty)
                _LookupMessage(l10n.dictionaryNoMatch)
              else if (_matches case final matches?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    children: [
                      for (final word in matches)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _Suggestion(
                            word: word,
                            onTap: () => _select(word),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              TextField(
                key: _readingField,
                controller: _reading,
                focusNode: _readingFocus,
                textInputAction: TextInputAction.next,
                onEditingComplete: _glossFocus.requestFocus,
                style: const TextStyle(locale: Locale('ja')),
                onChanged: (_) {
                  _readingEdited = true;
                  setState(() {
                    clearSuggestion();
                    _exampleJa = '';
                    _exampleTr = '';
                  });
                },
                decoration: InputDecoration(labelText: l10n.reading),
              ),
              const SizedBox(height: 16),
              InputDecorator(
                decoration: InputDecoration(labelText: l10n.writingType),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<WritingType>(
                    key: _writingTypeField,
                    value: _writingType,
                    isExpanded: true,
                    items: [
                      for (final type in WritingType.values)
                        DropdownMenuItem(
                          value: type,
                          child: Text(_writingTypeLabel(type, l10n)),
                        ),
                    ],
                    onChanged: (type) {
                      if (type != null) setState(() => _writingType = type);
                    },
                  ),
                ),
              ),
              if (_writingType != WritingType.kanji && _hasKanji)
                SwitchListTile.adaptive(
                  key: _kanjiEnabledField,
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.kanjiDirections),
                  value: _kanjiEnabled,
                  onChanged: (enabled) =>
                      setState(() => _kanjiEnabled = enabled),
                ),
              if (_partOfSpeech.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    '${l10n.partOfSpeech}: '
                    '${_partOfSpeechLabel(_partOfSpeech, l10n)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              TextField(
                key: _glossField,
                controller: _gloss,
                focusNode: _glossFocus,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.gloss,
                  helperText:
                      _hint ??
                      switch (widget.deck.language) {
                        GlossLanguage.id => l10n.languageIndonesian,
                        GlossLanguage.en => l10n.languageEnglish,
                      },
                  helperMaxLines: 3,
                ),
              ),
              const SizedBox(height: 12),
              suggestionControls(
                onSuggest:
                    _kanji.text.trim().isEmpty || _reading.text.trim().isEmpty
                    ? null
                    : _suggest,
                onAccept: _acceptSuggestion,
              ),
              const SizedBox(height: 16),
              _DecoysHeader(
                open: _decoysOpen,
                onTap: () => setState(() => _decoysOpen = !_decoysOpen),
              ),
              const SizedBox(height: 12),
              if (_decoysOpen)
                for (var index = 0; index < _decoys.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: TextField(
                      key: decoyField(index),
                      controller: _decoys[index],
                      textInputAction: index < _decoys.length - 1
                          ? TextInputAction.next
                          : TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: l10n.meaningDecoy(index + 1),
                      ),
                    ),
                  ),
              OutlinedButton.icon(
                key: _saveAndAddButton,
                onPressed: canSave ? () => _save(addAnother: true) : null,
                icon: const Icon(Icons.playlist_add),
                label: Text(l10n.saveAndAddAnother),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Folds the optional Decoy fields away; most words never need them.
class _DecoysHeader extends StatelessWidget {
  const _DecoysHeader({required this.open, required this.onTap});

  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        key: _decoysToggle,
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context).meaningDecoys,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              Icon(
                open ? Icons.expand_less : Icons.expand_more,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LookupMessage extends StatelessWidget {
  const _LookupMessage(this.message, {this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        message,
        style: theme.textTheme.bodySmall?.copyWith(
          color: isError
              ? theme.colorScheme.error
              : theme.colorScheme.onSurfaceVariant,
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
      _partOfSpeechLabel(word.partOfSpeech, l10n),
      if (word.jlptLevel case final level?) l10n.jlptLevel(level),
    ].join(' · ');

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Text(
          word.headword,
          locale: const Locale('ja'),
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(details, locale: const Locale('ja')),
            if (word.definition.isNotEmpty)
              Text(
                word.definition,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// Groups JMdict tags into the vocabulary categories a learner recognises.
String _partOfSpeechLabel(List<String> tags, AppLocalizations l10n) {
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

String _writingTypeLabel(WritingType type, AppLocalizations l10n) =>
    switch (type) {
      WritingType.kanji => l10n.writingTypeKanji,
      WritingType.kana => l10n.writingTypeKana,
      WritingType.katakana => l10n.writingTypeKatakana,
    };
