import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../vocabulary/domain/word.dart';
import '../../vocabulary/presentation/vocabulary_controller.dart';
import '../../practice_canvas/presentation/canvas_view.dart';
import '../../practice_cloze/presentation/cloze_view.dart';
import '../../practice_matching/presentation/matching_view.dart';
import '../../settings/application/voice_settings_controller.dart';
import '../../settings/presentation/cefr_l10n.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../domain/adaptive_mode_policy.dart';
import '../domain/srs_calculator.dart';
import 'session_controller.dart';

class SessionScreen extends ConsumerWidget {
  const SessionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sessionControllerProvider);
    final notifier = ref.read(sessionControllerProvider.notifier);
    final allWordsAsync = ref.watch(allWordsProvider);
    final voice = ref.watch(voiceSettingsProvider);
    final voiceNotifier = ref.read(voiceSettingsProvider.notifier);
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    if (state.isLoading) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: AdaptivePageContainer(
              maxWidth: 480.0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: b.slate,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AdaptiveText.body(
                    l10n.sessionPreparing,
                    textAlign: TextAlign.center,
                    style: t.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: b.slate,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final session = state.studySession;

    if (session == null || state.isFinished || session.isCompleted) {
      final isCompactHeight = layout.isCompactHeight;
      final badgeSize = isCompactHeight ? 52.0 : 72.0;
      final iconSize = isCompactHeight ? 26.0 : 36.0;
      final sectionGap = isCompactHeight ? 12.0 : 20.0;
      final buttonGap = isCompactHeight ? 16.0 : 28.0;
      final consolidateCount = session == null
          ? 0
          : session.completedCards
              .where((c) => c.progress.isRelearning)
              .map((c) => c.word.id)
              .toSet()
              .length;

      return Scaffold(
        appBar: AppBar(
          toolbarHeight: isCompactHeight ? 48.0 : null,
          title: AdaptiveText.title(
            l10n.sessionFinishedTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: b.slate,
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                vertical: isCompactHeight ? layout.gutter : layout.pageMargin,
              ),
              child: AdaptivePageContainer(
                maxWidth: layout.isExpandedOrLarger ? 560.0 : 480.0,
                child: Column(
                  key: const ValueKey('session-summary-column'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: badgeSize,
                        height: badgeSize,
                        decoration: BoxDecoration(
                          color: b.pastelYellow,
                          shape: BoxShape.circle,
                          border: Border.all(color: b.slate, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: b.slate,
                              offset: const Offset(3, 3),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Icon(Icons.star, color: b.slate, size: iconSize),
                      ),
                    ),
                    SizedBox(height: sectionGap),
                    AdaptiveText.headline(
                      l10n.sessionCongratulations,
                      textAlign: TextAlign.center,
                      minFontSize: 18.0,
                      maxFontSize: 28.0,
                      style: t.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: b.slate,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ReadableMeasureBox(
                      child: AdaptiveText.body(
                        l10n.sessionCompletedAllWords,
                        textAlign: TextAlign.center,
                        style: t.bodyMedium?.copyWith(
                          color: b.slate.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                    if (consolidateCount > 0) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: b.pastelYellow.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: b.slate, width: 1.2),
                        ),
                        child: AdaptiveText.body(
                          l10n.sessionToConsolidateNext(consolidateCount),
                          textAlign: TextAlign.center,
                          minFontSize: 11.5,
                          maxFontSize: 14.0,
                          style: t.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: b.slate,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: sectionGap),
                    Container(
                      key: const ValueKey('session-summary-stats-card'),
                      decoration: BoxDecoration(
                        color: b.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: b.slate, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: b.slate,
                            offset: const Offset(3, 3),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: isCompactHeight ? 14 : 20,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: b.pastelMint,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: b.slate,
                                      width: 1,
                                    ),
                                  ),
                                  child: AdaptiveText.metric(
                                    '${state.correctAnswers}',
                                    minFontSize: 18.0,
                                    maxFontSize: 30.0,
                                    textAlign: TextAlign.center,
                                    style: t.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: b.slate,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                AdaptiveText.label(
                                  l10n.sessionValidated,
                                  maxLines: 2,
                                  softWrap: true,
                                  textAlign: TextAlign.center,
                                  minFontSize: 10.0,
                                  maxFontSize: 13.0,
                                  style: t.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                    color: b.slate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 1.5,
                            height: isCompactHeight ? 42.0 : 50.0,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            color: b.lineGrey,
                          ),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: b.pastelRed,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: b.slate,
                                      width: 1,
                                    ),
                                  ),
                                  child: AdaptiveText.metric(
                                    '${state.failedAnswers}',
                                    minFontSize: 18.0,
                                    maxFontSize: 30.0,
                                    textAlign: TextAlign.center,
                                    style: t.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: b.slate,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                AdaptiveText.label(
                                  l10n.sessionToReview,
                                  maxLines: 2,
                                  softWrap: true,
                                  textAlign: TextAlign.center,
                                  minFontSize: 10.0,
                                  maxFontSize: 13.0,
                                  style: t.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                    color: b.slate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: buttonGap),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: isCompactHeight ? 13 : 16,
                        ),
                        backgroundColor: b.slate,
                        foregroundColor: b.cardSurface,
                        shape: bauhausBorder(radius: 10, color: b.slate),
                      ),
                      onPressed: () => context.go('/'),
                      icon: const Icon(Icons.home, size: 20),
                      label: AdaptiveText.label(
                        l10n.sessionBackHome,
                        maxLines: 2,
                        softWrap: true,
                        textAlign: TextAlign.center,
                        minFontSize: 11.5,
                        maxFontSize: 15.0,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: b.cardSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final currentCard = session.currentCard!;
    final totalCards = session.initialCardCount;
    final completedCards = session.completedCount;
    final loadedWords = allWordsAsync.valueOrNull;
    final hasEnoughForMatching =
        loadedWords == null ||
        loadedWords.where((w) => w.id != currentCard.word.id).isNotEmpty;
    final resolved = AdaptiveModePolicy.resolveForCard(
      sessionMode: state.currentMode,
      card: currentCard,
      hasEnoughWordsForMatching: hasEnoughForMatching,
    );
    final concreteMode = resolved.mode;
    final cardInstanceKey =
        '${currentCard.word.id}_${currentCard.failureCountInSession}_${concreteMode.name}_${resolved.clozeInputMode.name}';

    // Lecture de la phrase uniquement une fois le mot validé (réussi ou échoué),
    // avant de passer à la carte suivante.
    Future<void> validate(
      bool isSuccess, {
      bool usedHint = false,
      RecallEffort effort = RecallEffort.active,
      ConcretePracticeMode? concrete,
    }) async {
      if (voice.autoPlay) {
        await voiceNotifier.speak(currentCard.word.contextSentence);
      }
      await notifier.submitAnswer(
        isSuccess,
        usedHint: usedHint,
        effort: effort,
        concreteMode: concrete ?? concreteMode,
      );
    }

    final isRelearningBadge =
        currentCard.hasFailedOnce || currentCard.progress.isRelearning;
    final isNewBadge = !isRelearningBadge && currentCard.progress.isNew;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: layout.isCompactHeight ? 48.0 : null,
        title: AdaptiveText.title(
          l10n.sessionCardCounter(completedCards + 1, totalCards),
          maxLines: 1,
          minFontSize: 13.0,
          maxFontSize: 17.0,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: b.slate,
          ),
        ),
        actions: [
          IconButton(
            tooltip: voice.autoPlay
                ? l10n.sessionDisableTts
                : l10n.sessionEnableTts,
            icon: Icon(voice.autoPlay ? Icons.volume_up : Icons.volume_off),
            onPressed: () => voiceNotifier.setAutoPlay(!voice.autoPlay),
          ),
          Padding(
            padding: EdgeInsets.only(right: layout.pageMargin * 0.75),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: layout.isCompactWidth ? 132.0 : 220.0,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: b.pastelYellow,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: b.slate, width: 1.2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      switch (concreteMode) {
                        ConcretePracticeMode.canvas => Icons.draw,
                        ConcretePracticeMode.cloze => Icons.text_fields,
                        ConcretePracticeMode.matching => Icons.grid_view,
                      },
                      size: 14,
                      color: b.slate,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: AdaptiveText.label(
                        switch (concreteMode) {
                          ConcretePracticeMode.canvas =>
                            l10n.sessionModeCanvasShort,
                          ConcretePracticeMode.cloze =>
                            l10n.sessionModeClozeShort,
                          ConcretePracticeMode.matching =>
                            l10n.sessionModeMatchingShort,
                        },
                        maxLines: 1,
                        minFontSize: 9.0,
                        maxFontSize: 12.0,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: b.slate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/'),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Modular Bauhaus block progress bar + card SRS status badge
            AdaptivePageContainer(
              padding: EdgeInsets.symmetric(
                horizontal: layout.pageMargin,
                vertical: layout.isCompactHeight ? 4.0 : 8.0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: BauhausProgress(
                      key: const ValueKey('session-progress-bar'),
                      done: completedCards,
                      total: totalCards,
                      height: layout.isCompactHeight ? 6.0 : 7.0,
                      activeColor: b.pastelBlue,
                      currentColor: b.pastelYellow,
                    ),
                  ),
                  if (isRelearningBadge || isNewBadge) ...[
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isRelearningBadge ? b.pastelRed : b.pastelMint,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: b.slate, width: 1),
                      ),
                      child: AdaptiveText.label(
                        isRelearningBadge
                            ? l10n.sessionCardStatusRelearning
                            : l10n.sessionCardStatusNew,
                        maxLines: 1,
                        minFontSize: 8.5,
                        maxFontSize: 10.5,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: b.slate,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Exercise View based on resolved mode
            Expanded(
              child: switch (concreteMode) {
                ConcretePracticeMode.canvas => CanvasPracticeView(
                  key: ValueKey('canvas_$cardInstanceKey'),
                  word: currentCard.word,
                  onEvaluated: (isSuccess, {usedHint = false}) => validate(
                    isSuccess,
                    usedHint: usedHint,
                    effort: RecallEffort.active,
                    concrete: ConcretePracticeMode.canvas,
                  ),
                ),
                ConcretePracticeMode.cloze => allWordsAsync.when(
                  data: (words) => ClozePracticeView(
                    key: ValueKey('cloze_$cardInstanceKey'),
                    word: currentCard.word,
                    availableWords: words,
                    inputMode: resolved.clozeInputMode,
                    onAnswerSubmittedWithMeta: (isSuccess, {usedHint = false}) async {
                      await Future.delayed(const Duration(milliseconds: 700));
                      await validate(
                        isSuccess,
                        usedHint: usedHint,
                        effort:
                            resolved.clozeInputMode == ClozeInputMode.freeText
                            ? RecallEffort.active
                            : RecallEffort.recognition,
                        concrete: ConcretePracticeMode.cloze,
                      );
                    },
                  ),
                  loading: () => Center(
                    child: CircularProgressIndicator(color: b.slate),
                  ),
                  error: (_, __) => Center(
                    child: AdaptiveText.body(l10n.sessionLoadError),
                  ),
                ),
                ConcretePracticeMode.matching => allWordsAsync.when(
                  data: (words) {
                    final pool = List<Word>.from(
                      words.where((w) => w.id != currentCard.word.id),
                    )..shuffle();
                    return MatchingPracticeView(
                      key: ValueKey('matching_$cardInstanceKey'),
                      words: [currentCard.word, ...pool.take(5)],
                      sourceLanguageLabel: learningLanguageName(
                        l10n,
                        currentCard.word.language,
                      ).toUpperCase(),
                      targetLanguageLabel: learningLanguageName(
                        l10n,
                        currentCard.word.targetLanguage,
                      ).toUpperCase(),
                      onCompleteWithResult: (result) async {
                        await Future.delayed(const Duration(milliseconds: 500));
                        final succeeded = !result.hasErrorFor(
                          currentCard.word.id,
                        );
                        await validate(
                          succeeded,
                          effort: RecallEffort.recognition,
                          concrete: ConcretePracticeMode.matching,
                        );
                      },
                    );
                  },
                  loading: () => Center(
                    child: CircularProgressIndicator(color: b.slate),
                  ),
                  error: (_, __) => Center(
                    child: AdaptiveText.body(l10n.sessionLoadError),
                  ),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
