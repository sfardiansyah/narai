import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/load_error.dart';
import '../../settings/domain/settings.dart';
import '../domain/build_session.dart';
import '../domain/grade.dart';
import '../domain/review.dart';
import '../domain/session.dart';
import 'providers.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.deckId});

  final int deckId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen>
    with WidgetsBindingObserver {
  final Stopwatch _responseTime = Stopwatch();
  ReviewSession? _session;
  AppSettings _settings = const AppSettings();
  Object? _error;
  bool _loading = true;
  bool _reporting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Settings are an enhancement: a preview or a test without a database
      // still reviews with the defaults.
      final settings = await _loadSettings();
      _settings = settings;
      final session = ReviewSession(
        deckId: widget.deckId,
        settings: settings,
        build: ref.read(buildSessionProvider),
        study: ref.read(studyRepositoryProvider),
        reviews: ref.read(reviewRepositoryProvider),
        submitAnswer: ref.read(submitAnswerProvider),
      );
      await session.start();
      if (!mounted) return;
      setState(() {
        _session = session;
        _loading = false;
      });
      _startTimerAfterFrame();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<AppSettings> _loadSettings() async {
    try {
      return await ref.read(settingsRepositoryProvider).load();
    } catch (_) {
      return const AppSettings();
    }
  }

  /// A reminder scheduled earlier no longer fits once Cards are answered.
  void _syncReminder() {
    final reminders = ref.read(reminderServiceProvider);
    if (reminders == null) return;
    unawaited(reminders.sync(_settings).catchError((_) {}));
  }

  void _startTimer() {
    if (_session?.phase == ReviewPhase.card && _session?.lastReview == null) {
      _responseTime
        ..reset()
        ..start();
    } else {
      _responseTime
        ..stop()
        ..reset();
    }
  }

  /// The timer starts once the options are laid out, not when data arrives.
  void _startTimerAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startTimer();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_session?.phase == ReviewPhase.card &&
            _session?.lastReview == null &&
            _session?.current != null) {
          _responseTime.start();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _responseTime.stop();
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _responseTime.stop();
    super.dispose();
  }

  Future<void> _select(SessionCard sessionCard, String option) async {
    final session = _session;
    if (session == null || session.lastReview != null) return;

    _responseTime.stop();

    try {
      await session.submit(option, _responseTime.elapsedMilliseconds);
      if (!mounted) return;
      setState(() {});
      ref.invalidate(reviewCountProvider);
      _syncReminder();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).loadError)),
      );
    }
  }

  Future<void> _next() async {
    final session = _session;
    if (session == null) return;
    await session.next();
    if (!mounted) return;
    setState(() {});
    _startTimerAfterFrame();
    ref.invalidate(reviewCountProvider);
  }

  Future<void> _nextRound() async {
    final session = _session;
    if (session == null) return;
    await session.startNextRound();
    if (!mounted) return;
    setState(() {});
    _startTimerAfterFrame();
  }

  Future<void> _finish() async {
    final session = _session;
    if (session == null) return;
    await session.finish();
    if (!mounted) return;
    setState(() {});
    ref.invalidate(reviewCountProvider);
    _syncReminder();
  }

  Future<void> _undo() async {
    final session = _session;
    if (session == null) return;
    await session.undo();
    if (!mounted) return;
    setState(() {});
    ref.invalidate(reviewCountProvider);
    _syncReminder();
    _startTimerAfterFrame();
  }

  Future<void> _report(SessionCard sessionCard, String option) async {
    final session = _session;
    if (session == null || _reporting) return;
    final fill = ref.read(fillDecoyPoolsProvider);
    if (fill == null) return;

    _reporting = true;
    try {
      final now = DateTime.now();
      await fill.reportBad(
        entry: sessionCard.entry,
        deckId: widget.deckId,
        answerFace: sessionCard.card.answerFace,
        item: option,
        now: now,
      );
      final upgrade = ref.read(upgradeDecoyPoolsProvider);
      if (upgrade != null) unawaited(upgrade.run(now));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).decoyReported)),
      );
      await session.reshow();
      if (!mounted) return;
      setState(() {});
      _startTimerAfterFrame();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).decoyReportError)),
      );
    } finally {
      _reporting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = _session;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.review)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _body(session),
        ),
      ),
    );
  }

  Widget _body(ReviewSession? session) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return LoadError(onRetry: _start);
    if (session == null) return LoadError(onRetry: _start);

    return switch (session.phase) {
      ReviewPhase.card when session.current != null => _CardView(
        sessionCard: session.current!,
        review: session.lastReview,
        submitting: false,
        onSelect: (option) => _select(session.current!, option),
        onReport: (option) => _report(session.current!, option),
        onNext: _next,
        onUndo: session.canUndo ? _undo : null,
      ),
      ReviewPhase.recap when session.recap != null => _RecapView(
        recap: session.recap!,
        totals: session.totals,
        onNextRound: _nextRound,
        onFinish: _finish,
      ),
      _ => _FinishedView(totals: session.totals),
    };
  }
}

class _CardView extends StatelessWidget {
  const _CardView({
    required this.sessionCard,
    required this.review,
    required this.submitting,
    required this.onSelect,
    required this.onReport,
    required this.onNext,
    required this.onUndo,
  });

  final SessionCard sessionCard;
  final Review? review;
  final bool submitting;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onReport;
  final VoidCallback onNext;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final answered = review != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Text(
          sessionCard.prompt,
          textAlign: TextAlign.center,
          style: theme.textTheme.displayLarge,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.answerPrompt,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const Spacer(),
        for (final option in sessionCard.options) ...[
          Row(
            children: [
              Expanded(
                child: _OptionButton(
                  label: option,
                  isAnswer: option == sessionCard.answer,
                  isChosen: option == review?.chosen,
                  answered: answered,
                  enabled: !answered && !submitting,
                  onPressed: () => onSelect(option),
                ),
              ),
              if (answered && option != sessionCard.answer)
                IconButton(
                  tooltip: l10n.reportDecoy,
                  icon: const Icon(Icons.flag_outlined),
                  onPressed: submitting ? null : () => onReport(option),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (answered) ...[
          const SizedBox(height: 4),
          Text(
            review!.correct ? l10n.correct : l10n.incorrect(sessionCard.answer),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: review!.correct
                  ? Colors.green.shade700
                  : theme.colorScheme.error,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (onUndo != null)
                Expanded(
                  child: OutlinedButton(
                    onPressed: onUndo,
                    child: Text(l10n.undo),
                  ),
                ),
              if (onUndo != null) const SizedBox(width: 12),
              Expanded(
                child: FilledButton(onPressed: onNext, child: Text(l10n.next)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _RecapView extends ConsumerWidget {
  const _RecapView({
    required this.recap,
    required this.totals,
    required this.onNextRound,
    required this.onFinish,
  });

  final RoundRecap recap;
  final SessionTotals totals;
  final VoidCallback onNextRound;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reviewCount = ref.watch(reviewCountProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.roundRecap(recap.roundNo),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(l10n.roundScore(recap.correct, recap.size)),
        Text(l10n.averageResponse(_seconds(recap.averageMs))),
        Text(l10n.remainingCards(recap.remaining)),
        const SizedBox(height: 16),
        Expanded(
          child: ListView(
            children: [
              for (final answer in recap.answers)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${answer.card.prompt} → ${answer.card.answer}'),
                  subtitle: Text(_gradeLabel(l10n, answer.review.grade)),
                ),
            ],
          ),
        ),
        if (recap.last) ...[
          const Divider(),
          Text(l10n.noCardsDue),
          const SizedBox(height: 8),
          reviewCount.when(
            loading: () => const SizedBox.shrink(),
            error: (error, stackTrace) => const SizedBox.shrink(),
            data: (count) => Text(l10n.reviewCount(count)),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.sessionScore(totals.correct, totals.answers),
            style: theme.textTheme.titleMedium,
          ),
          Text(l10n.averageResponse(_seconds(totals.averageMs))),
          const SizedBox(height: 12),
        ],
        if (!recap.last)
          FilledButton(onPressed: onNextRound, child: Text(l10n.nextRound)),
        if (!recap.last) const SizedBox(height: 8),
        OutlinedButton(onPressed: onFinish, child: Text(l10n.finishReview)),
      ],
    );
  }
}

class _FinishedView extends ConsumerWidget {
  const _FinishedView({required this.totals});

  final SessionTotals totals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reviewCount = ref.watch(reviewCountProvider);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.noCardsDue, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          reviewCount.when(
            loading: () => const SizedBox.shrink(),
            error: (error, stackTrace) => const SizedBox.shrink(),
            data: (count) => Text(l10n.reviewCount(count)),
          ),
          if (totals.answers > 0) ...[
            const SizedBox(height: 16),
            Text(
              l10n.sessionScore(totals.correct, totals.answers),
              style: theme.textTheme.titleMedium,
            ),
            Text(l10n.averageResponse(_seconds(totals.averageMs))),
          ],
        ],
      ),
    );
  }
}

String _seconds(int milliseconds) => (milliseconds / 1000).toStringAsFixed(1);

String _gradeLabel(AppLocalizations l10n, Grade grade) => switch (grade) {
  Grade.again => l10n.gradeAgain,
  Grade.hard => l10n.gradeHard,
  Grade.good => l10n.gradeGood,
  Grade.easy => l10n.gradeEasy,
};

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.isAnswer,
    required this.isChosen,
    required this.answered,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool isAnswer;
  final bool isChosen;
  final bool answered;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Color? background;
    if (answered) {
      if (isAnswer) background = Colors.green.shade600;
      if (isChosen && !isAnswer) background = theme.colorScheme.error;
    }

    return SizedBox(
      height: 56,
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          disabledBackgroundColor: background,
          textStyle: theme.textTheme.titleMedium,
        ),
        child: Text(label),
      ),
    );
  }
}
