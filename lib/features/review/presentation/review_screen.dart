import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/providers.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/paper_stack.dart';
import '../../note/domain/face.dart';
import '../../settings/domain/settings.dart';
import '../domain/build_session.dart';
import '../domain/grade.dart';
import '../domain/review.dart';
import '../domain/session.dart';
import 'hanko_stamp.dart';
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

  /// Leaves a correct answer by itself when the setting is on.
  Timer? _autoNext;

  /// Runs just after an automatic move, when a stray second tap would land on
  /// the new Card's options.
  Timer? _tapGuard;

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
        // Nothing moves on unseen; the user returns to the answer and Next.
        _autoNext?.cancel();
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoNext?.cancel();
    _tapGuard?.cancel();
    _responseTime.stop();
    super.dispose();
  }

  Future<void> _select(SessionCard sessionCard, String option) async {
    final session = _session;
    if (session == null || session.lastReview != null || session.busy) return;
    if (_tapGuard?.isActive ?? false) return;

    _responseTime.stop();
    unawaited(HapticFeedback.lightImpact());

    try {
      await session.submit(option, _responseTime.elapsedMilliseconds);
      if (!mounted) return;
      setState(() {});
      // Screen reader users keep Next, so nothing moves while it is read out.
      if (_settings.autoAdvance &&
          (session.lastReview?.correct ?? false) &&
          !MediaQuery.accessibleNavigationOf(context)) {
        _autoNext = Timer(_autoNextDelay, () async {
          await _next();
          if (mounted) _tapGuard = Timer(_tapGuardTime, () {});
        });
      }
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
    _autoNext?.cancel();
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

  Future<bool> _endSession() async {
    final session = _session;
    if (session != null) await session.finish();
    if (!mounted) return false;
    ref.invalidate(reviewCountProvider);
    _syncReminder();
    return true;
  }

  Future<void> _finish() async {
    if (!await _endSession()) return;
    setState(() {});
  }

  Future<void> _done() async {
    if (!await _endSession() || !mounted) return;
    Navigator.of(context).maybePop();
  }

  Future<void> _report(SessionCard sessionCard, String option) async {
    final session = _session;
    if (session == null || _reporting) return;
    final fill = ref.read(fillDecoyPoolsProvider);
    if (fill == null) return;

    _autoNext?.cancel();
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
    final fontController = ref.watch(questionFontControllerProvider);

    return ListenableBuilder(
      listenable: fontController,
      builder: (context, _) {
        final questionFamily = fontController.familyFor(_settings.questionFont);
        return Scaffold(
          appBar: AppBar(title: Text(l10n.review)),
          body: PageBody(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: _body(session, questionFamily),
            ),
          ),
        );
      },
    );
  }

  Widget _body(ReviewSession? session, String? questionFamily) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return LoadError(onRetry: _start);
    if (session == null) return LoadError(onRetry: _start);

    return switch (session.phase) {
      ReviewPhase.card when session.current != null => _CardView(
        sessionCard: session.current!,
        review: session.lastReview,
        questionFamily: questionFamily,
        roundNo: session.roundNo,
        correctCards: session.correctCards,
        dueTotal: session.dueTotal,
        onSelect: (option) => _select(session.current!, option),
        onReport: (option) => _report(session.current!, option),
        onNext: _next,
      ),
      ReviewPhase.recap when session.recap != null => _RecapView(
        recap: session.recap!,
        totals: session.totals,
        questionFamily: questionFamily,
        onNextRound: _nextRound,
        onFinish: _finish,
        onDone: _done,
      ),
      _ => _FinishedView(
        reason: session.endReason,
        totals: session.totals,
        questionFamily: questionFamily,
        onDone: () => Navigator.of(context).maybePop(),
      ),
    };
  }
}

/// Long enough to see the answer turn green beside its prompt.
const _autoNextDelay = Duration(milliseconds: 800);

/// Shorter than anyone needs to read a new Card.
const _tapGuardTime = Duration(milliseconds: 300);

class _CardView extends StatelessWidget {
  const _CardView({
    required this.sessionCard,
    required this.review,
    required this.questionFamily,
    required this.roundNo,
    required this.correctCards,
    required this.dueTotal,
    required this.onSelect,
    required this.onReport,
    required this.onNext,
  });

  final SessionCard sessionCard;
  final Review? review;
  final String? questionFamily;
  final int roundNo;
  final int correctCards;
  final int dueTotal;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onReport;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final answered = review != null;
    final progress = dueTotal == 0 ? 0.0 : correctCards / dueTotal;
    final positionStyle = theme.textTheme.labelLarge?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final promptIsJapanese = sessionCard.card.promptFace != Face.gloss;
    final answerIsJapanese = sessionCard.card.answerFace != Face.gloss;
    final promptStyle = theme.textTheme.displayLarge;
    final answerStyle = _faceStyle(sessionCard.card.answerFace, questionFamily);
    Widget prompt(
      BoxConstraints constraints,
      double footerHeight,
      _QuestionSpacing spacing,
    ) => Text(
      sessionCard.prompt,
      textAlign: TextAlign.center,
      maxLines: promptIsJapanese ? 1 : null,
      softWrap: !promptIsJapanese,
      locale: promptIsJapanese ? const Locale('ja') : null,
      style: promptStyle?.copyWith(
        fontSize: promptIsJapanese
            ? _japaneseFontSize(sessionCard.prompt, promptStyle.fontSize ?? 58)
            : _glossFontSize(
                context,
                sessionCard.prompt,
                promptStyle,
                constraints,
                footerHeight,
                spacing,
              ),
        fontFamily: promptIsJapanese ? questionFamily : null,
        locale: promptIsJapanese ? const Locale('ja') : null,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final footerHeight = _footerHeight(context, constraints);
        final spacing = _questionSpacing(context, constraints, footerHeight);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              key: const Key('review.position'),
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              children: [
                Text(l10n.roundRecap(roundNo), style: positionStyle),
                Text(
                  l10n.sessionProgress(correctCards, dueTotal),
                  style: positionStyle,
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress),
                duration: _motion(context),
                builder: (context, value, _) => LinearProgressIndicator(
                  key: const Key('review.progress'),
                  value: value,
                  minHeight: 6,
                ),
              ),
            ),
            Expanded(
              // Each presentation gets fresh options and scroll position; reused
              // buttons would animate from the previous Card's font and colours.
              key: ObjectKey(sessionCard),
              child: LayoutBuilder(
                builder: (context, contentConstraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      // Leaves the footer's space empty until it appears, so
                      // answering moves nothing. Options that need the space
                      // still use it rather than scroll.
                      minHeight: max(
                        0,
                        contentConstraints.maxHeight -
                            (answered ? 0 : footerHeight),
                      ),
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: spacing.above),
                          Expanded(
                            child: PaperStack(
                              stacked: spacing.stacked,
                              child: Padding(
                                padding: spacing.padding,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (promptIsJapanese)
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: prompt(
                                          constraints,
                                          footerHeight,
                                          spacing,
                                        ),
                                      )
                                    else
                                      prompt(
                                        constraints,
                                        footerHeight,
                                        spacing,
                                      ),
                                    SizedBox(height: spacing.gap),
                                    Text(
                                      switch (sessionCard.card.answerFace) {
                                        Face.gloss => l10n.answerPrompt,
                                        Face.reading =>
                                          l10n.answerPromptReading,
                                        Face.kanji => l10n.answerPromptKanji,
                                      },
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodyLarge
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          for (final option in sessionCard.options) ...[
                            SizedBox(height: spacing.optionGap),
                            _OptionButton(
                              label: option,
                              questionFamily: answerIsJapanese
                                  ? questionFamily
                                  : null,
                              japanese: answerIsJapanese,
                              isAnswer: option == sessionCard.answer,
                              isChosen: option == review?.chosen,
                              answered: answered,
                              enabled: !answered,
                              onPressed: () => onSelect(option),
                              onReport: () => onReport(option),
                            ),
                          ],
                          SizedBox(height: spacing.below),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (answered)
              SizedBox(
                height: footerHeight,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: _motion(context),
                  builder: (context, opacity, child) =>
                      Opacity(opacity: opacity, child: child),
                  child: _AnsweredFooter(
                    review: review!,
                    answer: sessionCard.answer,
                    answerStyle: answerStyle,
                    onNext: onNext,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AnsweredFooter extends StatelessWidget {
  const _AnsweredFooter({
    required this.review,
    required this.answer,
    required this.answerStyle,
    required this.onNext,
  });

  final Review review;
  final String answer;
  final TextStyle? answerStyle;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final feedbackColor = review.correct
        ? context.semanticColors.correct
        : context.semanticColors.incorrect;
    final message = review.correct
        ? TextSpan(text: l10n.correct)
        : _incorrectSpan(l10n, answer, answerStyle);
    final messageStyle = theme.textTheme.titleMedium!.copyWith(
      color: feedbackColor,
    );
    final feedbackSurface = Color.alphaBlend(
      feedbackColor.withValues(alpha: 0.12),
      theme.colorScheme.surface,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Expanded(
            child: Container(
              key: const Key('review.feedback'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: feedbackSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: feedbackColor.withValues(alpha: 0.35),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, box) => Center(
                  child: SingleChildScrollView(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          review.correct ? Icons.check_circle : Icons.cancel,
                          color: feedbackColor,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text.rich(
                            message,
                            textAlign: TextAlign.center,
                            style: messageStyle.copyWith(
                              fontSize: _feedbackFontSize(
                                context,
                                message,
                                messageStyle,
                                // The icon and its gap.
                                Size(max(0, box.maxWidth - 32), box.maxHeight),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: onNext, child: Text(l10n.next)),
          ),
        ],
      ),
    );
  }
}

class _RecapView extends ConsumerWidget {
  const _RecapView({
    required this.recap,
    required this.totals,
    required this.questionFamily,
    required this.onNextRound,
    required this.onFinish,
    required this.onDone,
  });

  final RoundRecap recap;
  final SessionTotals totals;
  final String? questionFamily;
  final VoidCallback onNextRound;
  final VoidCallback onFinish;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.roundRecap(recap.roundNo),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.roundScore(recap.correct, recap.size),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: 32,
                    ),
                  ),
                ],
              ),
            ),
            // The last recap ends the session, so it carries the seal.
            if (recap.last) ...[
              const SizedBox(width: 12),
              HankoStamp(size: 64, questionFamily: questionFamily),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n.averageResponse(_seconds(recap.averageMs)),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (!recap.last) ...[
          const SizedBox(height: 2),
          Text(
            l10n.remainingCards(recap.remaining),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            children: [
              // Wrong answers first: they are what is worth rereading.
              for (final answer in [
                ...recap.answers.where((answer) => !answer.review.correct),
                ...recap.answers.where((answer) => answer.review.correct),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: answer.review.correct
                      ? Icon(
                          Icons.check_circle,
                          color: context.semanticColors.correct,
                          semanticLabel: l10n.correct,
                        )
                      : Icon(
                          Icons.cancel,
                          color: context.semanticColors.incorrect,
                          semanticLabel: l10n.wrongAnswer,
                        ),
                  title: Text(
                    answer.card.prompt,
                    style: _faceStyle(
                      answer.card.card.promptFace,
                      questionFamily,
                    ),
                  ),
                  subtitle: Text(
                    answer.card.answer,
                    style: _faceStyle(
                      answer.card.card.answerFace,
                      questionFamily,
                    ),
                  ),
                  trailing: Text(
                    _gradeLabel(l10n, answer.review.grade),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: _gradeColor(
                        context.semanticColors,
                        answer.review.grade,
                      ),
                    ),
                  ),
                ),
              if (recap.last) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _SessionSummary(totals: totals),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (recap.last)
          FilledButton(
            key: const Key('review.done'),
            onPressed: onDone,
            child: Text(l10n.doneReview),
          )
        else ...[
          FilledButton(onPressed: onNextRound, child: Text(l10n.nextRound)),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: onFinish, child: Text(l10n.finishReview)),
        ],
      ],
    );
  }
}

class _FinishedView extends ConsumerWidget {
  const _FinishedView({
    required this.reason,
    required this.totals,
    required this.questionFamily,
    required this.onDone,
  });

  final ReviewEndReason reason;
  final SessionTotals totals;
  final String? questionFamily;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final heading = switch (reason) {
      ReviewEndReason.noCards => l10n.noCardsDue,
      ReviewEndReason.dailyLimit => l10n.reviewDailyLimit,
      ReviewEndReason.ended => l10n.sessionFinished,
    };

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            switch (reason) {
              ReviewEndReason.noCards => const PaperIcon(
                Icons.event_available_outlined,
              ),
              ReviewEndReason.dailyLimit => const PaperIcon(
                Icons.hourglass_bottom_rounded,
              ),
              ReviewEndReason.ended => HankoStamp(
                size: 80,
                questionFamily: questionFamily,
              ),
            },
            const SizedBox(height: 16),
            Text(
              heading,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            _SessionSummary(totals: totals, centered: true),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('review.done'),
              onPressed: onDone,
              child: Text(l10n.doneReview),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionSummary extends ConsumerWidget {
  const _SessionSummary({required this.totals, this.centered = false});

  final SessionTotals totals;
  final bool centered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reviewCount = ref.watch(reviewCountProvider);
    final alignment = centered
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final textAlign = centered ? TextAlign.center : null;

    return Column(
      crossAxisAlignment: alignment,
      children: [
        if (totals.answers > 0) ...[
          Text(
            l10n.sessionScore(totals.correct, totals.answers),
            textAlign: textAlign,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.averageResponse(_seconds(totals.averageMs)),
            textAlign: textAlign,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        reviewCount.when(
          loading: () => const SizedBox.shrink(),
          error: (error, stackTrace) => const SizedBox.shrink(),
          data: (count) => Padding(
            padding: EdgeInsets.only(top: totals.answers > 0 ? 4 : 0),
            child: Text(
              l10n.reviewCount(count),
              textAlign: textAlign,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The localized sentence with only the answer in the question font.
TextSpan _incorrectSpan(
  AppLocalizations l10n,
  String answer,
  TextStyle? answerStyle,
) {
  const slot = '\u{FFFC}';
  final parts = l10n.incorrect(slot).split(slot);
  return TextSpan(
    children: [
      TextSpan(text: parts.first),
      TextSpan(text: answer, style: answerStyle),
      TextSpan(text: parts.last),
    ],
  );
}

/// The answer footer's height. It depends only on the screen and text size, so
/// it is known before the answer and is the same for every Card.
double _footerHeight(BuildContext context, BoxConstraints constraints) {
  final style = Theme.of(context).textTheme.titleMedium!;
  final scaler = MediaQuery.textScalerOf(context);
  // Large text wraps sooner, so it gets one more line.
  final lines = scaler.scale(10) > 13 ? 3 : 2;
  // Box padding and border around the message.
  final box = lines * scaler.scale(style.fontSize!) * style.height! + 26;
  final buttons = max(48, scaler.scale(20) + 24);
  return min(
    8 + box + 12 + buttons,
    constraints.maxHeight * 0.6,
  ).ceilToDouble();
}

/// The largest size, down to 13, at which [message] fits the feedback box. The
/// box scrolls if even that is too tall.
double _feedbackFontSize(
  BuildContext context,
  TextSpan message,
  TextStyle style,
  Size box,
) {
  final painter = TextPainter(
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  );
  try {
    for (var size = style.fontSize!; size > 13; size--) {
      painter
        ..text = TextSpan(
          style: style.copyWith(fontSize: size),
          children: [message],
        )
        ..layout(maxWidth: box.width);
      // The height is rounded up when laid out, hence the pixel of slack.
      if (painter.height <= box.height + 1) return size;
    }
    return 13;
  } finally {
    painter.dispose();
  }
}

/// Japanese Faces use the question font and Japanese glyph shapes wherever they
/// appear inside other text; a Gloss keeps the surrounding style.
TextStyle? _faceStyle(Face face, String? questionFamily) => face == Face.gloss
    ? null
    : TextStyle(fontFamily: questionFamily, locale: const Locale('ja'));

/// Entrance and progress motion, skipped when the device reduces motion.
Duration _motion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 150);

String _seconds(int milliseconds) => (milliseconds / 1000).toStringAsFixed(1);

/// Longer Japanese prompts shrink so a Reading fits on one line.
double _japaneseFontSize(String text, double baseSize) {
  const comfortableChars = 5;
  final length = text.runes.length;
  if (length <= comfortableChars) return baseSize;
  return baseSize * comfortableChars / length;
}

const _maxGlossFontSize = 36.0;
const _minGlossFontSize = 24.0;

/// The question card's spacing, fixed by the screen and text size so it is the
/// same before and after the answer.
typedef _QuestionSpacing = ({
  bool stacked,
  double above,
  EdgeInsets padding,
  double gap,
  double optionGap,
  double below,
});

/// The tight spacing takes no more height than a question without a card, so
/// short screens and large text do not scroll more because of it.
_QuestionSpacing _questionSpacing(
  BuildContext context,
  BoxConstraints constraints,
  double footerHeight,
) {
  final scaler = MediaQuery.textScalerOf(context);
  final option = max(56, scaler.scale(22) + 24);
  final used =
      14 + // progress bar and its gap
      scaler.scale(20) +
      scaler.scale(67) + // the largest prompt line
      scaler.scale(24) +
      4 * (option + 12) +
      footerHeight;
  // The roomy spacing itself, plus one option that wraps.
  final stacked =
      constraints.maxHeight - used >=
      8 + 2 * (PaperStack.inset + 16) + 12 + 8 + 24;
  return stacked
      ? (
          stacked: true,
          above: 8,
          padding: const EdgeInsets.all(16),
          gap: 12,
          optionGap: 12,
          below: 8,
        )
      : (
          stacked: false,
          above: 4,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          gap: 4,
          optionGap: 8,
          below: 0,
        );
}

/// The largest size, up to [_maxGlossFontSize], at which a Gloss prompt fits
/// above the options without splitting a word. [constraints] is the whole Card
/// area, so the size is the same before and after the answer footer appears.
double _glossFontSize(
  BuildContext context,
  String text,
  TextStyle style,
  BoxConstraints constraints,
  double footerHeight,
  _QuestionSpacing spacing,
) {
  final scaler = MediaQuery.textScalerOf(context);
  final card =
      spacing.padding + EdgeInsets.all(spacing.stacked ? PaperStack.inset : 0);
  final maxWidth = constraints.maxWidth - card.horizontal;
  // Position label, progress bar, card, instruction and four one-line options, split
  // into fixed spacing and text that scales. This is an estimate; the scroll
  // view catches whatever it misses.
  final fixedHeight =
      14 +
      spacing.above +
      card.vertical +
      spacing.gap +
      4 * (56 + spacing.optionGap) +
      spacing.below;
  final textHeight = scaler.scale(20) + scaler.scale(24);
  final maxHeight =
      constraints.maxHeight - fixedHeight - textHeight - footerHeight;

  final painter = TextPainter(
    textAlign: TextAlign.center,
    textDirection: Directionality.of(context),
    textScaler: scaler,
  );
  try {
    for (var size = _maxGlossFontSize; size > _minGlossFontSize; size -= 2) {
      painter
        ..text = TextSpan(
          text: text,
          style: style.copyWith(fontSize: size),
        )
        ..layout(maxWidth: maxWidth);
      // The minimum intrinsic width is the widest unbreakable word.
      if (painter.height <= maxHeight &&
          painter.minIntrinsicWidth <= maxWidth) {
        return size;
      }
    }
    return _minGlossFontSize;
  } finally {
    painter.dispose();
  }
}

String _gradeLabel(AppLocalizations l10n, Grade grade) => switch (grade) {
  Grade.again => l10n.gradeAgain,
  Grade.hard => l10n.gradeHard,
  Grade.good => l10n.gradeGood,
  Grade.easy => l10n.gradeEasy,
};

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.questionFamily,
    required this.japanese,
    required this.isAnswer,
    required this.isChosen,
    required this.answered,
    required this.enabled,
    required this.onPressed,
    required this.onReport,
  });

  final String label;
  final String? questionFamily;
  final bool japanese;
  final bool isAnswer;
  final bool isChosen;
  final bool answered;
  final bool enabled;
  final VoidCallback onPressed;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    Color? background;
    Color? foreground;
    if (answered) {
      if (isAnswer) {
        background = semantic.correct;
        foreground = semantic.onCorrect;
      } else if (isChosen) {
        background = semantic.incorrect;
        foreground = semantic.onIncorrect;
      }
    }
    final neutralBackground = scheme.surfaceContainerLowest;
    final mutedNeutral = scheme.onSurface.withValues(alpha: 0.6);
    final showCheck = answered && isAnswer;
    final showCross = answered && isChosen && !isAnswer;
    final labelText = Text(
      label,
      textAlign: TextAlign.center,
      maxLines: japanese ? 1 : null,
      softWrap: !japanese,
      locale: japanese ? const Locale('ja') : null,
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: background ?? neutralBackground,
          disabledBackgroundColor: background ?? neutralBackground,
          foregroundColor: foreground ?? scheme.onSurface,
          disabledForegroundColor:
              foreground ?? (answered ? mutedNeutral : scheme.onSurface),
          side: BorderSide(
            color: background == null
                ? scheme.outlineVariant
                : Colors.transparent,
          ),
          padding: EdgeInsets.zero,
          textStyle: theme.textTheme.titleMedium?.copyWith(
            fontFamily: questionFamily,
            locale: japanese ? const Locale('ja') : null,
          ),
        ),
        // Both side slots are always reserved, so the label never moves or
        // rewraps when the result icon and report flag appear.
        child: Row(
          children: [
            SizedBox(
              width: _optionSlot,
              child: showCheck
                  ? Icon(Icons.check_circle, color: foreground, size: 20)
                  : showCross
                  ? Icon(Icons.cancel, color: foreground, size: 20)
                  : null,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: japanese
                    ? FittedBox(fit: BoxFit.scaleDown, child: labelText)
                    : labelText,
              ),
            ),
            SizedBox(
              width: _optionSlot,
              child: answered && !isAnswer
                  ? IconButton(
                      tooltip: AppLocalizations.of(context).reportDecoy,
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.flag_outlined,
                        size: 20,
                        color: foreground ?? scheme.onSurfaceVariant,
                      ),
                      onPressed: onReport,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

const _optionSlot = 48.0;

Color _gradeColor(NaraiColors colors, Grade grade) => switch (grade) {
  Grade.again => colors.gradeAgain,
  Grade.hard => colors.gradeHard,
  Grade.good => colors.gradeGood,
  Grade.easy => colors.gradeEasy,
};
