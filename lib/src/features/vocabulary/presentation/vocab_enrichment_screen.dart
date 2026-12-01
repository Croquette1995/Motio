import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../settings/application/learned_language_controller.dart';
import '../../settings/application/user_level_controller.dart';
import '../../settings/domain/cefr_level.dart';
import '../application/vocab_enrichment_service.dart';
import 'vocab_enrichment_controller.dart';

final _levelWordCountProvider =
    FutureProvider.family<int, CefrLevel>((ref, level) async {
  final repo = ref.watch(wordRepositoryProvider);
  final language = ref.watch(learnedLanguageProvider).code;
  final words = await repo.getWordsByLevel(level.code, language: language);
  return words.length;
});

/// Écran d'enrichissement « en 1 clic » du niveau actif : un bouton lance le
/// pipeline automatique jusqu'au quota CECRL, avec progression temps réel.
class VocabEnrichmentScreen extends ConsumerWidget {
  const VocabEnrichmentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final state = ref.watch(vocabEnrichmentProvider);
    final activeLevel = ref.watch(userLevelProvider);
    final notifier = ref.read(vocabEnrichmentProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: layout.isCompactHeight ? 48.0 : null,
        title: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: b.pastelMint,
                shape: BoxShape.circle,
                border: Border.all(color: b.slate, width: 1),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: AdaptiveText.title(
                l10n.enrichTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: b.slate,
                ),
              ),
            ),
          ],
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: AdaptivePageContainer(
                  maxWidth: 600.0,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: layout.isCompactHeight
                          ? layout.gutter
                          : layout.pageMargin,
                    ),
                    child: switch (state.phase) {
                      VocabEnrichmentPhase.running => _ProgressView(
                          state: state,
                          level: state.level ?? activeLevel,
                        ),
                      VocabEnrichmentPhase.done => _ResultView(
                          title: l10n.enrichDoneTitle,
                          level: state.level ?? activeLevel,
                          addedWords: state.addedWords,
                          sentencesAnalyzed: state.sentencesAnalyzed,
                        ),
                      VocabEnrichmentPhase.cancelled => _ResultView(
                          title: l10n.enrichCancelledTitle,
                          level: state.level ?? activeLevel,
                          addedWords: state.addedWords,
                          sentencesAnalyzed: state.sentencesAnalyzed,
                          message: l10n.enrichCancelledMessage,
                        ),
                      VocabEnrichmentPhase.failed => _ErrorView(
                          message: state.errorMessage == null
                              ? l10n.enrichUnknownError
                              : l10n.enrichFailedMessage(state.errorMessage!),
                        ),
                      VocabEnrichmentPhase.idle => _IdleView(
                          level: activeLevel,
                          notifier: notifier,
                        ),
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _IdleView extends ConsumerWidget {
  final CefrLevel level;
  final VocabEnrichmentNotifier notifier;

  const _IdleView({required this.level, required this.notifier});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final coverageAsync = ref.watch(_levelWordCountProvider(level));
    final quota = VocabEnrichmentService.levelQuota(level);

    final wordCount = coverageAsync.asData?.value;
    final quotaReached = wordCount != null && wordCount >= quota;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(layout.isCompactHeight ? 16 : 20),
          decoration: BoxDecoration(
            color: b.cardSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: b.slate, width: 2),
            boxShadow: [
              BoxShadow(
                color: b.slate,
                offset: const Offset(3, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: ReadableMeasureBox(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome,
                  size: layout.isCompactHeight ? 32 : 40,
                  color: b.pastelYellow,
                ),
                SizedBox(height: layout.isCompactHeight ? 8 : 12),
                AdaptiveText.title(
                  l10n.enrichIdleTitle(level.code),
                  textAlign: TextAlign.center,
                  style: t.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
                const SizedBox(height: 8),
                AdaptiveText.body(
                  l10n.enrichIdleDescription(level.code),
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(
                    color: b.slate.withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                coverageAsync.when(
                  data: (count) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: quotaReached ? b.pastelMint : b.chalk,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: b.slate, width: 1),
                    ),
                    child: AdaptiveText.label(
                      l10n.enrichCoverage(level.code, count, quota),
                      maxLines: 2,
                      softWrap: true,
                      textAlign: TextAlign.center,
                      minFontSize: 10.5,
                      maxFontSize: 13.5,
                      style: t.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: b.slate,
                      ),
                    ),
                  ),
                  loading: () => const SizedBox(height: 24),
                  error: (_, __) => const SizedBox(height: 24),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: layout.isCompactHeight ? 14 : 20),
        if (quotaReached)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: b.pastelMint.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: b.slate, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: b.slate, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: AdaptiveText.body(
                    l10n.enrichQuotaReached(level.code),
                    minFontSize: 11.5,
                    maxFontSize: 14.5,
                    style: t.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: b.slate,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: b.slate,
              foregroundColor: b.cardSurface,
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: layout.isCompactHeight ? 12 : 16,
              ),
            ),
            icon: const Icon(Icons.bolt, size: 20),
            label: AdaptiveText.label(
              l10n.enrichCta,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              minFontSize: 12.0,
              maxFontSize: 15.0,
              style: t.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: b.cardSurface,
              ),
            ),
            onPressed: () => notifier.startEnrichment(),
          ),
      ],
    );
  }
}

class _ProgressView extends ConsumerWidget {
  final VocabEnrichmentState state;
  final CefrLevel level;

  const _ProgressView({required this.state, required this.level});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final covered = state.baseWords + state.addedWords;
    final target = state.targetWords;
    final progress = target == 0 ? 0.0 : (covered / target).clamp(0.0, 1.0);

    return ReadableMeasureBox(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.hourglass_top,
            size: layout.isCompactHeight ? 32 : 40,
            color: b.pastelBlue,
          ),
          SizedBox(height: layout.isCompactHeight ? 8 : 12),
          AdaptiveText.title(
            l10n.enrichProgressTitle(level.code),
            textAlign: TextAlign.center,
            style: t.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: b.slate,
            ),
          ),
          const SizedBox(height: 8),
          AdaptiveText.body(
            l10n.enrichProgressHint,
            textAlign: TextAlign.center,
            minFontSize: 11.5,
            maxFontSize: 14.5,
            style: t.bodySmall?.copyWith(
              color: b.slate.withValues(alpha: 0.7),
            ),
          ),
          SizedBox(height: layout.isCompactHeight ? 14 : 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 12,
              backgroundColor: b.chalk,
              valueColor: AlwaysStoppedAnimation<Color>(b.slate),
            ),
          ),
          const SizedBox(height: 14),
          AdaptiveText.title(
            l10n.enrichProgressCounter(covered, target),
            textAlign: TextAlign.center,
            style: t.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: b.slate,
            ),
          ),
          const SizedBox(height: 4),
          AdaptiveText.body(
            l10n.enrichSentences(state.sentencesAnalyzed),
            textAlign: TextAlign.center,
            minFontSize: 11.5,
            maxFontSize: 14.0,
            style: t.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: b.slate.withValues(alpha: 0.7),
            ),
          ),
          SizedBox(height: layout.isCompactHeight ? 14 : 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: b.slate,
              side: BorderSide(color: b.slate, width: 1.5),
            ),
            icon: const Icon(Icons.stop, size: 20),
            label: AdaptiveText.label(
              l10n.enrichCancel,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              style: t.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
            onPressed: () =>
                ref.read(vocabEnrichmentProvider.notifier).cancel(),
          ),
        ],
      ),
    );
  }
}

class _ResultView extends ConsumerWidget {
  final String title;
  final CefrLevel level;
  final int addedWords;
  final int sentencesAnalyzed;
  final String? message;

  const _ResultView({
    required this.title,
    required this.level,
    required this.addedWords,
    required this.sentencesAnalyzed,
    this.message,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(layout.isCompactHeight ? 16 : 20),
          decoration: BoxDecoration(
            color: b.pastelMint.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: b.slate, width: 1.5),
          ),
          child: ReadableMeasureBox(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: layout.isCompactHeight ? 32 : 40,
                  color: b.slate,
                ),
                const SizedBox(height: 10),
                AdaptiveText.title(
                  title.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: t.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
                const SizedBox(height: 8),
                AdaptiveText.body(
                  l10n.enrichResultSummary(
                    addedWords,
                    level.code,
                    sentencesAnalyzed,
                  ),
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: b.slate,
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: 10),
                  AdaptiveText.body(
                    message!,
                    textAlign: TextAlign.center,
                    minFontSize: 11.5,
                    maxFontSize: 14.5,
                    style: t.bodySmall?.copyWith(
                      color: b.slate.withValues(alpha: 0.8),
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        SizedBox(height: layout.isCompactHeight ? 14 : 20),
        if (addedWords > 0)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: b.slate,
              side: BorderSide(color: b.slate, width: 1.5),
            ),
            icon: const Icon(Icons.bolt, size: 20),
            label: AdaptiveText.label(
              l10n.enrichContinueCta,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              style: t.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
            onPressed: () =>
                ref.read(vocabEnrichmentProvider.notifier).startEnrichment(),
          ),
      ],
    );
  }
}

class _ErrorView extends ConsumerWidget {
  final String message;

  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    return ReadableMeasureBox(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.error_outline,
            size: layout.isCompactHeight ? 32 : 40,
            color: b.pastelRed,
          ),
          SizedBox(height: layout.isCompactHeight ? 8 : 12),
          AdaptiveText.title(
            l10n.enrichSuspendedTitle,
            textAlign: TextAlign.center,
            style: t.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: b.slate,
            ),
          ),
          const SizedBox(height: 8),
          AdaptiveText.body(
            message,
            textAlign: TextAlign.center,
            style: t.bodyMedium?.copyWith(
              color: b.slate.withValues(alpha: 0.8),
              height: 1.4,
            ),
          ),
          SizedBox(height: layout.isCompactHeight ? 14 : 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: b.slate,
              foregroundColor: b.cardSurface,
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: layout.isCompactHeight ? 12 : 14,
              ),
            ),
            icon: const Icon(Icons.refresh, size: 20),
            label: AdaptiveText.label(
              l10n.enrichRetry,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              style: t.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.cardSurface,
              ),
            ),
            onPressed: () =>
                ref.read(vocabEnrichmentProvider.notifier).startEnrichment(),
          ),
        ],
      ),
    );
  }
}
