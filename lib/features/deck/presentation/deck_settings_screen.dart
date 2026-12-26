import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/section_header.dart';
import '../../note/domain/card.dart';
import '../../settings/domain/settings.dart';
import '../../settings/presentation/providers.dart';
import '../domain/deck.dart';
import 'labels.dart';

const _saveButton = Key('settings.save');
const _roundSize = Key('settings.roundSize');
const _dailyNewEntries = Key('settings.newEntries');
const _dailyReviews = Key('settings.reviews');
const _leechThreshold = Key('settings.leechThreshold');
const _unlockStability = Key('settings.unlockStability');
const _dayBoundary = Key('settings.dayBoundary');
const _reminder = Key('settings.reminder');
const _reminderTime = Key('settings.reminderTime');
const _fieldBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(12)),
);

class DeckSettingsScreen extends ConsumerStatefulWidget {
  const DeckSettingsScreen({super.key, required this.deck});

  final Deck deck;

  @override
  ConsumerState<DeckSettingsScreen> createState() => _DeckSettingsScreenState();
}

class _DeckSettingsScreenState extends ConsumerState<DeckSettingsScreen> {
  final _round = TextEditingController();
  final _newNotes = TextEditingController();
  final _reviews = TextEditingController();
  final _leech = TextEditingController();
  final _unlock = TextEditingController();
  late Set<CardDirection> _directions;
  int _boundaryHour = 4;
  bool _reminderEnabled = false;
  TimeOfDay _reminderTimeOfDay = const TimeOfDay(hour: 8, minute: 0);
  ThemeSetting _theme = ThemeSetting.system;
  QuestionFont _questionFont = QuestionFont.mincho;
  bool _autoAdvance = false;
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _directions = widget.deck.enabledDirections.toSet();
    _load();
  }

  Future<void> _load() async {
    final settings = await ref.read(settingsRepositoryProvider).load();
    if (!mounted) return;
    setState(() {
      _round.text = '${settings.roundSize}';
      _newNotes.text = '${settings.dailyNewEntries}';
      _reviews.text = '${settings.dailyReviews}';
      _leech.text = '${settings.leechThreshold}';
      _unlock.text = '${settings.unlockStability}';
      _boundaryHour = settings.dayBoundaryHour;
      _reminderEnabled = settings.reminderEnabled;
      _reminderTimeOfDay = _parseTime(settings.reminderTime);
      _theme = settings.theme;
      _questionFont = settings.questionFont;
      _autoAdvance = settings.autoAdvance;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _round.dispose();
    _newNotes.dispose();
    _reviews.dispose();
    _leech.dispose();
    _unlock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final round = int.tryParse(_round.text);
    final newNotes = int.tryParse(_newNotes.text);
    final reviews = int.tryParse(_reviews.text);
    final leech = int.tryParse(_leech.text);
    final unlock = double.tryParse(_unlock.text);
    if (round == null ||
        newNotes == null ||
        reviews == null ||
        leech == null ||
        unlock == null ||
        round <= 0 ||
        newNotes <= 0 ||
        reviews <= 0 ||
        leech <= 0 ||
        unlock <= 0) {
      _show(l10n.invalidSettings);
      return;
    }
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final addedCards = await ref
          .read(deckRepositoryProvider)
          .saveEnabledDirections(widget.deck.id, _directions, now);
      final settings = AppSettings(
        roundSize: round,
        dayBoundaryHour: _boundaryHour,
        dailyNewEntries: newNotes,
        dailyReviews: reviews,
        leechThreshold: leech,
        unlockStability: unlock,
        reminderEnabled: _reminderEnabled,
        reminderTime: _formatTime(_reminderTimeOfDay),
        theme: _theme,
        questionFont: _questionFont,
        autoAdvance: _autoAdvance,
      );
      await ref.read(settingsRepositoryProvider).save(settings);
      ref.invalidate(appSettingsProvider);
      if (addedCards > 0) {
        // The new Cards stay out of review until their Decoys are ready. Their
        // jobs are saved, so a failure here is retried on the next launch.
        final upgrade = ref.read(upgradeDecoyPoolsProvider);
        await ref
            .read(fillDecoyPoolsProvider)
            ?.retryDue(now)
            .catchError((_) {});
        if (upgrade != null) unawaited(upgrade.run(now));
      }
      final reminders = ref.read(reminderServiceProvider);
      if (reminders != null) {
        unawaited(
          reminders
              .sync(settings, requestPermission: settings.reminderEnabled)
              .catchError((_) {}),
        );
      }
      if (!mounted) return;
      Navigator.of(context).maybePop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _show(l10n.settingsSaveError);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggleDirection(CardDirection direction, bool enabled) {
    setState(() {
      if (enabled) {
        _directions.add(direction);
      } else if (_directions.length > 1) {
        _directions.remove(direction);
      } else {
        _show(AppLocalizations.of(context).selectDirection);
      }
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTimeOfDay,
    );
    if (picked != null) setState(() => _reminderTimeOfDay = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.deckSettings)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.deckSettings),
        actions: [
          TextButton(
            key: _saveButton,
            onPressed: _saving ? null : _save,
            child: Text(l10n.save),
          ),
        ],
      ),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.glossLanguage),
              subtitle: Text(
                '${glossLanguageLabel(widget.deck.language, l10n)}\n'
                '${l10n.deckLanguageLocked}',
              ),
            ),
            const Divider(),
            SectionHeader(l10n.enabledDirections),
            for (final direction in allCardDirections)
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${faceLabel(direction.prompt, l10n)} → '
                  '${faceLabel(direction.answer, l10n)}',
                ),
                value: _directions.contains(direction),
                onChanged: (enabled) => _toggleDirection(direction, enabled),
              ),
            const Divider(),
            SectionHeader(l10n.dailyLimits),
            _NumberField(
              fieldKey: _dailyNewEntries,
              controller: _newNotes,
              label: l10n.newEntriesPerDay,
            ),
            _NumberField(
              fieldKey: _dailyReviews,
              controller: _reviews,
              label: l10n.reviewsPerDay,
            ),
            _NumberField(
              fieldKey: _roundSize,
              controller: _round,
              label: l10n.roundSize,
            ),
            _NumberField(
              fieldKey: _leechThreshold,
              controller: _leech,
              label: l10n.leechThreshold,
            ),
            TextField(
              key: _unlockStability,
              controller: _unlock,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.unlockStability,
                helperText: l10n.unlockStabilityHelp,
                border: _fieldBorder,
              ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            DropdownButtonFormField<int>(
              isExpanded: true,
              key: _dayBoundary,
              initialValue: _boundaryHour,
              decoration: InputDecoration(
                labelText: l10n.dayBoundary,
                border: _fieldBorder,
              ),
              items: [
                for (var hour = 0; hour < 24; hour++)
                  DropdownMenuItem(value: hour, child: Text(_hour(hour))),
              ],
              onChanged: (hour) {
                if (hour != null) setState(() => _boundaryHour = hour);
              },
            ),
            const SizedBox(height: 16),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              key: _reminder,
              title: Text(l10n.reminders),
              value: _reminderEnabled,
              onChanged: (enabled) =>
                  setState(() => _reminderEnabled = enabled),
            ),
            if (_reminderEnabled)
              ListTile(
                contentPadding: EdgeInsets.zero,
                key: _reminderTime,
                title: Text(l10n.reminderTime),
                trailing: Text(_formatTime(_reminderTimeOfDay)),
                onTap: _pickTime,
              ),
          ],
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.fieldKey,
    required this.controller,
    required this.label,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextField(
      key: fieldKey,
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, border: _fieldBorder),
    ),
  );
}

String _formatTime(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

TimeOfDay _parseTime(String value) {
  final parts = value.split(':');
  final hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
  final minute = parts.length == 2 ? int.tryParse(parts[1]) : null;
  if (hour == null || minute == null || hour > 23 || minute > 59) {
    return const TimeOfDay(hour: 8, minute: 0);
  }
  return TimeOfDay(hour: hour, minute: minute);
}

String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';
