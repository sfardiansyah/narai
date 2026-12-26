import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/fold_header.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/unsaved_changes_scope.dart';
import '../../deck/domain/deck.dart';
import '../../deck/presentation/labels.dart';
import '../../decoy/domain/decoy_pool.dart';
import '../../decoy/domain/decoy_validator.dart';
import '../application/edit_entry.dart';
import '../domain/card.dart' hide Card;
import '../domain/entry.dart';
import '../domain/face.dart';
import 'ai_suggestion.dart';
import 'labels.dart';
import 'providers.dart';

typedef EditEntryArguments = ({Deck deck, Entry entry});

const _kanjiField = Key('entry.kanji');
const _readingField = Key('entry.reading');
const _glossField = Key('entry.gloss');
const _writingTypeField = Key('entry.writingType');
const _kanjiEnabledField = Key('entry.kanjiEnabled');
const _partOfSpeechField = Key('entry.partOfSpeech');
const _exampleJaField = Key('entry.exampleJa');
const _exampleTrField = Key('entry.exampleTr');
const _saveButton = Key('entry.save');
const _decoysToggle = Key('entry.decoys');

Key poolDecoyField(Face face, int index) =>
    Key('pool.${face.name}.decoy${index + 1}');

Key poolRegenerateButton(Face face) => Key('pool.${face.name}.regenerate');

Key poolNote(Face face) => Key('pool.${face.name}.note');

/// Edits an Entry in place and lets the user edit or regenerate each of its
/// Decoy Pools without touching Review history.
class EditEntryScreen extends ConsumerStatefulWidget {
  const EditEntryScreen({super.key, required this.deck, required this.entry});

  final Deck deck;
  final Entry entry;

  @override
  ConsumerState<EditEntryScreen> createState() => _EditEntryScreenState();
}

class _EditEntryScreenState extends ConsumerState<EditEntryScreen>
    with AiSuggestion {
  final _kanji = TextEditingController();
  final _reading = TextEditingController();
  final _gloss = TextEditingController();
  final _pos = TextEditingController();
  final _exampleJa = TextEditingController();
  final _exampleTr = TextEditingController();
  final _poolControllers = {
    for (final face in Face.values)
      face: List.generate(3, (_) => TextEditingController()),
  };
  final _poolFocus = {
    for (final face in Face.values) face: List.generate(3, (_) => FocusNode()),
  };
  final _readingFocus = FocusNode();
  final _glossFocus = FocusNode();
  final _posFocus = FocusNode();
  final _exampleJaFocus = FocusNode();
  final _exampleTrFocus = FocusNode();
  final _originalPools = <Face, List<String>>{};

  /// Why a pool still has offline Decoys after the last LLM upgrade.
  final _problems = <Face, List<RejectedDecoy>?>{};
  final _upgrading = <Face>{};
  final _manualPools = <Face>{};

  /// Pools this form saved short of three Decoys. Kept while a rejected Decoy
  /// holds the form open, so the later save still warns about them.
  final _refilledPools = <Face>{};

  /// The Entry as last saved; a rejected Decoy keeps the editor open after it.
  late Entry _entry = widget.entry;
  late WritingType _writingType;
  late bool _kanjiEnabled;
  bool _loaded = false;

  /// Closed unless a pool needs attention.
  bool _decoysOpen = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final entry = _entry;
    _kanji.text = entry.kanji;
    _reading.text = entry.reading;
    _gloss.text = entry.gloss;
    _pos.text = entry.partOfSpeech.join(', ');
    _exampleJa.text = entry.exampleJa;
    _exampleTr.text = entry.exampleTr;
    _writingType = entry.writingType;
    _kanjiEnabled = entry.kanjiEnabled;
    _loadPools(Face.values);
  }

  @override
  void dispose() {
    _kanji.dispose();
    _reading.dispose();
    _gloss.dispose();
    _pos.dispose();
    _exampleJa.dispose();
    _exampleTr.dispose();
    for (final controllers in _poolControllers.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    for (final node in [
      _readingFocus,
      _glossFocus,
      _posFocus,
      _exampleJaFocus,
      _exampleTrFocus,
      ..._poolFocus.values.expand((nodes) => nodes),
    ]) {
      node.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPools(List<Face> faces) async {
    final decoys = ref.read(decoyRepositoryProvider);
    var needsAttention = false;
    for (final face in faces) {
      final pool = decoys == null
          ? null
          : await decoys.poolFor(_entry.id, face);
      if (!mounted) return;
      final items = pool?.decoys ?? const <String>[];
      _originalPools[face] = items;
      if (pool?.source == DecoySources.manual) {
        _manualPools.add(face);
      } else {
        _manualPools.remove(face);
      }
      _problems[face] = switch (pool?.source) {
        DecoySources.fallback || DecoySources.dictionary =>
          ref.read(upgradeDecoyPoolsProvider)?.problemFor(_entry.id, face),
        _ => null,
      };
      if (_answerFaces.contains(face) &&
          (items.length < 3 ||
              pool?.status == DecoyPoolStatus.failed ||
              _problems[face] != null)) {
        needsAttention = true;
      }
      final controllers = _poolControllers[face]!;
      for (var index = 0; index < controllers.length; index++) {
        controllers[index].text = index < items.length ? items[index] : '';
      }
    }
    if (!mounted) return;
    setState(() {
      _loaded = true;
      if (needsAttention) _decoysOpen = true;
    });
  }

  bool get _isDirty {
    if (!_loaded) return false;
    final entry = _entry;
    return _kanji.text != entry.kanji ||
        _reading.text != entry.reading ||
        _gloss.text != entry.gloss ||
        _pos.text != entry.partOfSpeech.join(', ') ||
        _exampleJa.text != entry.exampleJa ||
        _exampleTr.text != entry.exampleTr ||
        _writingType != entry.writingType ||
        _kanjiEnabled != entry.kanjiEnabled ||
        Face.values.any(_poolEdited);
  }

  bool _poolEdited(Face face) {
    final original = _originalPools[face] ?? const <String>[];
    final fields = _poolControllers[face]!;
    return [
      for (var index = 0; index < fields.length; index++)
        fields[index].text != (index < original.length ? original[index] : ''),
    ].contains(true);
  }

  /// The Decoy fields in screen order, so Next skips the regenerate buttons.
  List<FocusNode> get _decoyOrder => [
    for (final face in _answerFaces) ..._poolFocus[face]!,
  ];

  List<String> _partOfSpeech() => [
    for (final tag in _pos.text.split(','))
      if (tag.trim().isNotEmpty) tag.trim(),
  ];

  List<Face> get _answerFaces {
    final faces = {for (final d in materialiseCards(_entry)) d.answer};
    return [
      for (final face in Face.values)
        if (faces.contains(face)) face,
    ];
  }

  Future<void> _suggest() => requestSuggestion(
    () => ref
        .read(enrichEntryProvider)
        .call(
          word: _kanji.text.trim(),
          reading: _reading.text.trim(),
          language: widget.deck.language,
          partOfSpeech: _partOfSpeech(),
          currentGloss: _gloss.text,
        ),
  );

  /// Replaces the meaning and what was written for it. Too few Decoys leave
  /// the pool untouched, so saving a new Gloss refills it.
  void _acceptSuggestion() {
    final suggestion = this.suggestion;
    if (suggestion == null) return;
    setState(() {
      _gloss.text = suggestion.gloss;
      _exampleJa.text = suggestion.example
          .map((segment) => segment.text)
          .join();
      _exampleTr.text = suggestion.translation;
      final fields = _poolControllers[Face.gloss]!;
      if (suggestion.decoys.length >= fields.length) {
        for (var index = 0; index < fields.length; index++) {
          fields[index].text = suggestion.decoys[index];
        }
        _decoysOpen = true;
      }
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
    final now = DateTime.now();
    final original = _entry;
    try {
      final result = await ref.read(editEntryProvider)(
        deck: widget.deck,
        original: _entry,
        kanji: kanji,
        reading: _reading.text,
        gloss: gloss,
        now: now,
        writingType: _writingType,
        kanjiEnabled: _kanjiEnabled,
        partOfSpeech: _partOfSpeech(),
        exampleJa: _exampleJa.text,
        exampleTr: _exampleTr.text,
      );
      switch (result) {
        case DuplicateEditedEntry():
          if (!mounted) return;
          setState(() => _saving = false);
          _show(l10n.duplicateEntry);
          return;
        case EntryEdited(:final entry):
          _entry = entry;
          final rejected = <String>[];
          final editPool = ref.read(editDecoyPoolProvider);
          final fill = ref.read(fillDecoyPoolsProvider);
          // The edit may have rewritten pools. Show the new Decoys in case the
          // form stays open, or a later save could write the old ones back.
          await _loadPools([
            for (final face in Face.values)
              if (!_poolEdited(face)) face,
          ]);
          if (editPool != null) {
            for (final face in Face.values) {
              final items = [
                for (final controller in _poolControllers[face]!)
                  if (controller.text.trim().isNotEmpty) controller.text.trim(),
              ];
              final previous = _originalPools[face] ?? const <String>[];
              if (!listEquals(items, previous)) {
                final refused = await editPool(
                  entry: entry,
                  answerFace: face,
                  decoys: items,
                  now: now,
                );
                // A field this edit just hid cannot be corrected here.
                if (_answerFaces.contains(face)) rejected.addAll(refused);
                if (refused.isNotEmpty) continue;
                _originalPools[face] = items;
                if (items.length == 3) continue;
                await fill?.forEntry(
                  entry,
                  deckId: widget.deck.id,
                  answerFaces: {face},
                  now: now,
                  entryChanged: entry.valueFor(face) != original.valueFor(face),
                  avoid: [
                    for (final item in previous)
                      if (!items.contains(item)) item,
                  ],
                );
                // A pool with no typed Decoy left may be upgraded by the LLM.
                final upgrade = ref.read(upgradeDecoyPoolsProvider);
                if (upgrade != null) unawaited(upgrade.run(now));
                await _loadPools([face]);
                _refilledPools.add(face);
              }
            }
          }
          if (!mounted) return;
          if (rejected.isNotEmpty) {
            setState(() {
              _saving = false;
              _decoysOpen = true;
            });
            _show(l10n.decoysRejected(rejected.join(', ')));
            return;
          }
          if (_refilledPools.any(
            (face) =>
                _answerFaces.contains(face) && _originalPools[face]!.length < 3,
          )) {
            _show(l10n.decoysIncomplete);
          }
          // The form is saved, so leave without the unsaved-changes check.
          final navigator = Navigator.of(context);
          if (navigator.canPop()) navigator.pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _show(l10n.saveError);
    }
  }

  Future<void> _regeneratePool(Face face) async {
    final fill = ref.read(fillDecoyPoolsProvider);
    if (fill == null) return;
    final l10n = AppLocalizations.of(context);
    if (_manualPools.contains(face) && !await _confirmReplace(l10n)) return;
    if (!mounted) return;
    final now = DateTime.now();
    try {
      await fill.forEntry(
        _entry,
        deckId: widget.deck.id,
        answerFaces: {face},
        now: now,
        regenerate: true,
        replaceManual: true,
      );
      if (!mounted) return;
      if (face != Face.reading) unawaited(_awaitUpgrade(face, now));
      await _loadPools([face]);
      if (!mounted) return;
      _show(l10n.decoysRegenerated);
    } catch (_) {
      if (!mounted) return;
      _show(l10n.regenerateError);
    }
  }

  Future<bool> _confirmReplace(AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.replaceManualTitle),
        content: Text(l10n.replaceManualBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('pool.replaceManual'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.replaceManual),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  /// Shows the LLM's Decoys, or why there are none, once the upgrade ends.
  Future<void> _awaitUpgrade(Face face, DateTime now) async {
    final upgrade = ref.read(upgradeDecoyPoolsProvider);
    if (upgrade == null) return;
    setState(() => _upgrading.add(face));
    try {
      await upgrade.run(now);
    } catch (_) {
      // The pool keeps its offline Decoys and is retried later.
    }
    if (!mounted) return;
    setState(() => _upgrading.remove(face));
    // Text typed while waiting must not be replaced.
    if (!_saving && !_poolEdited(face)) await _loadPools([face]);
  }

  String? _poolNote(Face face, AppLocalizations l10n) {
    if (_upgrading.contains(face)) return l10n.aiDecoysWorking;
    final rejected = _problems[face];
    if (rejected == null) return null;
    if (rejected.isEmpty) return l10n.aiDecoysNoReply;
    return l10n.aiDecoysRejected(
      [
        for (final (:item, :reason) in rejected)
          '$item (${_rejectionLabel(reason, l10n)})',
      ].join(', '),
    );
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.editEntry)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final canSave =
        !_saving &&
        _kanji.text.trim().isNotEmpty &&
        _reading.text.trim().isNotEmpty &&
        _gloss.text.trim().isNotEmpty;

    final decoyOrder = _decoyOrder;
    return UnsavedChangesScope(
      listenable: Listenable.merge([
        _kanji,
        _reading,
        _gloss,
        _pos,
        _exampleJa,
        _exampleTr,
        ..._poolControllers.values.expand((fields) => fields),
      ]),
      isDirty: () => _isDirty,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.editEntry),
          actions: [
            TextButton(
              key: _saveButton,
              onPressed: canSave ? _save : null,
              child: Text(l10n.save),
            ),
          ],
        ),
        body: PageBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              SectionHeader(l10n.entryWord),
              TextField(
                key: _kanjiField,
                controller: _kanji,
                textInputAction: TextInputAction.next,
                onEditingComplete: _readingFocus.requestFocus,
                style: const TextStyle(locale: Locale('ja')),
                onChanged: (_) => setState(clearSuggestion),
                decoration: InputDecoration(labelText: l10n.japaneseSpelling),
              ),
              const SizedBox(height: 16),
              TextField(
                key: _readingField,
                controller: _reading,
                focusNode: _readingFocus,
                textInputAction: TextInputAction.next,
                onEditingComplete: _glossFocus.requestFocus,
                style: const TextStyle(locale: Locale('ja')),
                onChanged: (_) => setState(clearSuggestion),
                decoration: InputDecoration(labelText: l10n.reading),
              ),
              const SizedBox(height: 16),
              TextField(
                key: _glossField,
                controller: _gloss,
                focusNode: _glossFocus,
                textInputAction: TextInputAction.next,
                onEditingComplete: _posFocus.requestFocus,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: l10n.gloss),
              ),
              const SizedBox(height: 12),
              suggestionControls(
                onSuggest:
                    _saving ||
                        _kanji.text.trim().isEmpty ||
                        _reading.text.trim().isEmpty
                    ? null
                    : _suggest,
                onAccept: _acceptSuggestion,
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
                          child: Text(writingTypeLabel(type, l10n)),
                        ),
                    ],
                    onChanged: (type) {
                      if (type != null) setState(() => _writingType = type);
                    },
                  ),
                ),
              ),
              if (_writingType != WritingType.kanji &&
                  containsKanji(_kanji.text.trim()))
                SwitchListTile.adaptive(
                  key: _kanjiEnabledField,
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.kanjiDirections),
                  value: _kanjiEnabled,
                  onChanged: (enabled) =>
                      setState(() => _kanjiEnabled = enabled),
                ),
              const SizedBox(height: 16),
              SectionHeader(l10n.entryDetails),
              TextField(
                key: _partOfSpeechField,
                controller: _pos,
                focusNode: _posFocus,
                textInputAction: TextInputAction.next,
                onEditingComplete: _exampleJaFocus.requestFocus,
                decoration: InputDecoration(
                  labelText: l10n.partOfSpeech,
                  helperText: l10n.partOfSpeechHelp,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                key: _exampleJaField,
                controller: _exampleJa,
                focusNode: _exampleJaFocus,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                onEditingComplete: _exampleTrFocus.requestFocus,
                style: const TextStyle(locale: Locale('ja')),
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.exampleSentence),
              ),
              const SizedBox(height: 16),
              TextField(
                key: _exampleTrField,
                controller: _exampleTr,
                focusNode: _exampleTrFocus,
                keyboardType: TextInputType.text,
                textInputAction: _decoysOpen
                    ? TextInputAction.next
                    : TextInputAction.done,
                onEditingComplete: _decoysOpen
                    ? decoyOrder.first.requestFocus
                    : _exampleTrFocus.unfocus,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.exampleTranslation),
              ),
              const SizedBox(height: 16),
              FoldHeader(
                l10n.decoyPools,
                key: _decoysToggle,
                open: _decoysOpen,
                onTap: () => setState(() => _decoysOpen = !_decoysOpen),
              ),
              if (_decoysOpen)
                for (final face in _answerFaces)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${faceLabel(face, l10n)} · ${l10n.decoyPool}',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                ),
                                IconButton(
                                  key: poolRegenerateButton(face),
                                  tooltip: l10n.regeneratePool,
                                  icon: const Icon(Icons.refresh, size: 20),
                                  onPressed: () => _regeneratePool(face),
                                ),
                              ],
                            ),
                            if (_poolNote(face, l10n) case final note?)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    note,
                                    key: poolNote(face),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                              ),
                            for (var index = 0; index < 3; index++)
                              Padding(
                                padding: EdgeInsets.only(
                                  bottom: index < 2 ? 12 : 0,
                                ),
                                child: TextField(
                                  key: poolDecoyField(face, index),
                                  controller: _poolControllers[face]![index],
                                  focusNode: _poolFocus[face]![index],
                                  textInputAction:
                                      _poolFocus[face]![index] ==
                                          decoyOrder.last
                                      ? TextInputAction.done
                                      : TextInputAction.next,
                                  onEditingComplete: () {
                                    final node = _poolFocus[face]![index];
                                    final next = decoyOrder.indexOf(node) + 1;
                                    if (next < decoyOrder.length) {
                                      decoyOrder[next].requestFocus();
                                    } else {
                                      node.unfocus();
                                    }
                                  },
                                  style: const TextStyle(locale: Locale('ja')),
                                  decoration: InputDecoration(
                                    labelText: l10n.meaningDecoy(index + 1),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

String _rejectionLabel(DecoyRejection reason, AppLocalizations l10n) =>
    switch (reason) {
      DecoyRejection.duplicate => l10n.rejectedDuplicate,
      DecoyRejection.script => l10n.rejectedScript,
      DecoyRejection.length => l10n.rejectedLength,
      DecoyRejection.tooManyMeanings => l10n.rejectedMeanings,
      DecoyRejection.overlap => l10n.rejectedOverlap,
      DecoyRejection.alsoCorrect => l10n.rejectedAlsoCorrect,
    };
