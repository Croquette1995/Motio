import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../settings/application/level_unlock_controller.dart';
import '../../settings/application/user_level_controller.dart';
import '../../settings/domain/cefr_level.dart';
import '../../settings/presentation/cefr_l10n.dart';
import '../../settings/presentation/level_unlock_dialog.dart';
import '../../settings/presentation/level_up_banner.dart';
import '../../vocabulary/application/level_coverage_controller.dart';
import '../../vocabulary/presentation/vocabulary_controller.dart';
import '../../../../l10n/generated/app_localizations.dart';
import 'practice_mode_l10n.dart';
import 'session_controller.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allWordsAsync = ref.watch(allWordsProvider);
    final progressRepo = ref.watch(progressRepositoryProvider);
    final userLevel = ref.watch(userLevelProvider);
    final coverageAsync = ref.watch(levelCoverageProvider(userLevel));
    final unlockState = ref.watch(levelUnlockDisplayProvider);
    // Watch wordProgressMapProvider so the dashboard refreshes automatically on progress updates
    ref.watch(wordProgressMapProvider);
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: layout.isCompactHeight ? 48.0 : null,
        title: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: b.pastelRed,
                shape: BoxShape.circle,
                border: Border.all(color: b.slate, width: 1),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: AdaptiveText.title(
                l10n.appTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: b.slate,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bolt),
            tooltip: l10n.commonEnrichTooltip,
            onPressed: () => context.push('/enrichment'),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: l10n.commonSettingsTooltip,
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: FutureBuilder(
        future: Future.wait([
          progressRepo.getDueProgresses(limit: 50),
          progressRepo.getNewProgresses(limit: 50),
        ]),
        builder: (context, snapshot) {
          final dueCount = snapshot.hasData ? (snapshot.data![0]).length : 0;
          final newCount = snapshot.hasData ? (snapshot.data![1]).length : 0;

          final wordsInActiveLevel = allWordsAsync.when(
            data: (words) => words
                .where((w) => w.level.toUpperCase() == userLevel.code)
                .length,
            loading: () => 0,
            error: (_, __) => 0,
          );

          final heroPadding = layout.isCompactHeight ? 16.0 : 20.0;
          final verticalPadding = layout.isCompactHeight
              ? layout.gutter
              : math.max(layout.gutter, 16.0);

          final kpiCards = [
            _buildMetricCard(
              context: context,
              title: l10n.dashboardDueTitle,
              value: '$dueCount',
              icon: Icons.alarm,
              accentColor: b.pastelRed,
              onTap: () {
                ref
                    .read(selectedStatusFilterProvider.notifier)
                    .select(statusDue);
                ref.read(selectedCategoryProvider.notifier).select(null);
                ref
                    .read(selectedLevelFilterProvider.notifier)
                    .select(userLevel.code);
                context.go('/vocabulary');
              },
            ),
            _buildMetricCard(
              context: context,
              title: l10n.dashboardNewTitle,
              value: '$newCount',
              icon: Icons.fiber_new,
              accentColor: b.pastelBlue,
              onTap: () {
                ref
                    .read(selectedStatusFilterProvider.notifier)
                    .select(statusNew);
                ref.read(selectedCategoryProvider.notifier).select(null);
                ref
                    .read(selectedLevelFilterProvider.notifier)
                    .select(userLevel.code);
                context.go('/vocabulary');
              },
            ),
            _buildMetricCard(
              context: context,
              title: l10n.dashboardLevelCardTitle(userLevel.code),
              value: '$wordsInActiveLevel',
              icon: Icons.school,
              accentColor: b.pastelYellow,
              onTap: () {
                ref.read(selectedStatusFilterProvider.notifier).select(null);
                ref.read(selectedCategoryProvider.notifier).select(null);
                ref
                    .read(selectedLevelFilterProvider.notifier)
                    .select(userLevel.code);
                context.go('/vocabulary');
              },
            ),
          ];

          final primaryPane = Column(
            key: const ValueKey('dashboard-primary-pane'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LevelUpBanner(),

              // Welcome banner - Bauhaus Pastel Hero Card avec sélecteur de niveau CECRL
              Container(
                padding: EdgeInsets.all(heroPadding),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: AdaptiveText.label(
                            l10n.dashboardCurrentLevel,
                            maxLines: 2,
                            softWrap: true,
                            minFontSize: 10.0,
                            maxFontSize: 12.5,
                            style: t.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.6,
                              color: b.slate.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: b.chalk,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: b.lineGrey, width: 1),
                            ),
                            child: AdaptiveText.label(
                              l10n.dashboardQuota(userLevel.levelWordQuota),
                              maxLines: 1,
                              minFontSize: 9.5,
                              maxFontSize: 11.5,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: b.slate.withValues(alpha: 0.72),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    AdaptiveText.headline(
                      cefrLevelLabel(l10n, userLevel),
                      minFontSize: 18.0,
                      maxFontSize: 26.0,
                      style: t.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: b.slate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ReadableMeasureBox(
                      alignment: Alignment.centerLeft,
                      child: AdaptiveText.body(
                        cefrLevelDescription(l10n, userLevel),
                        minFontSize: 12.5,
                        maxFontSize: 16.0,
                        style: t.bodyMedium?.copyWith(height: 1.35),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Suivi de couverture du quota CECRL du niveau actif,
                    // pour la langue apprise courante.
                    coverageAsync.when(
                      data: (coverage) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: AdaptiveText.label(
                                  l10n.dashboardCoverage(
                                    coverage.languageCode.toUpperCase(),
                                  ),
                                  maxLines: 2,
                                  softWrap: true,
                                  minFontSize: 9.5,
                                  maxFontSize: 12.0,
                                  style: t.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.1,
                                    color: b.slate.withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: AdaptiveText.label(
                                  l10n.dashboardCoverageDetails(
                                    coverage.wordCount,
                                    coverage.quota,
                                    coverage.remainingWords,
                                  ),
                                  maxLines: 1,
                                  minFontSize: 9.5,
                                  maxFontSize: 12.0,
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: b.slate.withValues(alpha: 0.8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: coverage.coverageRate,
                              minHeight: 10,
                              backgroundColor: b.chalk,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                b.pastelMint,
                              ),
                            ),
                          ),
                        ],
                      ),
                      loading: () => const SizedBox.shrink(),
                      error: (err, _) => AdaptiveText.body(
                        l10n.dashboardCoverageUnavailable(err.toString()),
                        minFontSize: 11.5,
                        maxFontSize: 14.0,
                        style: t.bodySmall?.copyWith(
                          color: b.slate.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Sélecteur interactif des niveaux CECRL
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CefrLevel.values.map((lvl) {
                        final isSelected = userLevel == lvl;
                        final pastel = switch (lvl) {
                          CefrLevel.a1 => b.pastelMint,
                          CefrLevel.a2 => b.pastelBlue,
                          CefrLevel.b1 => b.pastelYellow,
                          CefrLevel.b2 => b.pastelRed,
                        };

                        return InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () {
                            if (!unlockState.isUnlocked(lvl)) {
                              LevelUnlockDialog.show(context, lvl);
                              return;
                            }
                            ref.read(userLevelProvider.notifier).setLevel(lvl);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected ? pastel : b.chalk,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: b.slate,
                                width: isSelected ? 2.0 : 1.0,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: b.slate,
                                        offset: const Offset(2, 2),
                                        blurRadius: 0,
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isSelected) ...[
                                  Icon(Icons.check, size: 12, color: b.slate),
                                  const SizedBox(width: 4),
                                ],
                                if (!unlockState.isUnlocked(lvl)) ...[
                                  Icon(Icons.lock, size: 12, color: b.slate),
                                  const SizedBox(width: 2),
                                ],
                                AdaptiveText.label(
                                  lvl.code,
                                  minFontSize: 10.5,
                                  maxFontSize: 13.0,
                                  style: TextStyle(
                                    color: b.slate,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              SizedBox(height: layout.gutter + 4),

              // Statistics row - 3 Bauhaus KPI cards
              LayoutBuilder(
                key: const ValueKey('dashboard-kpi-grid'),
                builder: (context, constraints) {
                  final kpiGap = math.min(layout.gutter, 12.0);
                  if (constraints.maxWidth >= 270.0) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < kpiCards.length; i++) ...[
                          if (i > 0) SizedBox(width: kpiGap),
                          Expanded(child: kpiCards[i]),
                        ],
                      ],
                    );
                  }
                  return AdaptiveResponsiveGrid(
                    minItemWidth: 110.0,
                    minColumns: 1,
                    maxColumns: 3,
                    spacing: kpiGap,
                    runSpacing: kpiGap,
                    children: kpiCards,
                  );
                },
              ),

              SizedBox(height: layout.gutter),

              // Carte d'accès direct aux Domaines & Évolution de la catégorie
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: b.cardSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: b.slate, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: b.slate,
                      offset: const Offset(2, 2),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: b.pastelMint,
                        shape: BoxShape.circle,
                        border: Border.all(color: b.slate, width: 1.2),
                      ),
                      child: Icon(Icons.pie_chart, color: b.slate, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AdaptiveText.label(
                            l10n.dashboardDomainsProgression,
                            maxLines: 2,
                            softWrap: true,
                            minFontSize: 9.5,
                            maxFontSize: 12.0,
                            style: t.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                              color: b.slate.withValues(alpha: 0.6),
                            ),
                          ),
                          const SizedBox(height: 2),
                          AdaptiveText.body(
                            l10n.dashboardExploreCategories(userLevel.code),
                            minFontSize: 12.0,
                            maxFontSize: 15.0,
                            style: t.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: b.slate,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: b.slate,
                        foregroundColor: b.cardSurface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      onPressed: () => context.go('/domains'),
                      child: AdaptiveText.label(
                        l10n.dashboardView,
                        minFontSize: 10.0,
                        maxFontSize: 12.5,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: b.cardSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final isCompactHeight = layout.isCompactHeight;
          final supportingPane = Column(
            key: const ValueKey('dashboard-supporting-pane'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!layout.isExpandedOrLarger)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: layout.gutter + 4),
                  child: const BauhausRule(),
                ),
              AdaptiveText.label(
                l10n.dashboardExercises,
                maxLines: 2,
                softWrap: true,
                minFontSize: 10.0,
                maxFontSize: 12.5,
                style: t.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: b.slate.withValues(alpha: 0.6),
                ),
              ),
              SizedBox(height: isCompactHeight ? 2 : 4),
              AdaptiveText.headline(
                l10n.dashboardChooseMode,
                minFontSize: isCompactHeight ? 16.0 : 18.0,
                maxFontSize: isCompactHeight ? 20.0 : 24.0,
                style: t.headlineSmall,
              ),
              SizedBox(height: isCompactHeight ? 8 : 12),
              Consumer(
                builder: (context, ref, _) {
                  final sessionState = ref.watch(sessionControllerProvider);
                  final notifier = ref.read(sessionControllerProvider.notifier);

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: PracticeMode.values.map((mode) {
                      final isSelected = sessionState.currentMode == mode;
                      final icon = switch (mode) {
                        PracticeMode.adaptive => Icons.auto_awesome,
                        PracticeMode.canvas => Icons.draw,
                        PracticeMode.cloze => Icons.text_fields,
                        PracticeMode.matching => Icons.grid_view,
                      };

                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: isCompactHeight ? 6 : 10,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => notifier.switchMode(mode),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompactHeight ? 12 : 14,
                              vertical: isCompactHeight ? 8 : 12,
                            ),
                            decoration: BoxDecoration(
                              color: b.cardSurface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: b.slate,
                                width: isSelected ? 2.0 : 1.2,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: b.slate,
                                        offset: const Offset(3, 3),
                                        blurRadius: 0,
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: isCompactHeight ? 32 : 40,
                                  height: isCompactHeight ? 32 : 40,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? b.pastelBlue
                                        : b.chalk,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: b.slate,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Icon(
                                    icon,
                                    color: b.slate,
                                    size: isCompactHeight ? 17 : 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AdaptiveText.title(
                                        practiceModeLabel(l10n, mode),
                                        minFontSize: 13.0,
                                        maxFontSize: isCompactHeight
                                            ? 15.0
                                            : 17.0,
                                        style: TextStyle(
                                          fontWeight: isSelected
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: b.slate,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      AdaptiveText.body(
                                        switch (mode) {
                                          PracticeMode.adaptive =>
                                            l10n.dashboardModeAdaptiveDesc,
                                          PracticeMode.canvas =>
                                            l10n.dashboardModeCanvasDesc,
                                          PracticeMode.cloze =>
                                            l10n.dashboardModeClozeDesc,
                                          PracticeMode.matching =>
                                            l10n.dashboardModeMatchingDesc,
                                        },
                                        minFontSize: 11.0,
                                        maxFontSize: isCompactHeight
                                            ? 12.5
                                            : 14.0,
                                        maxLines: isCompactHeight ? 1 : null,
                                        overflow: isCompactHeight
                                            ? TextOverflow.ellipsis
                                            : null,
                                        style: TextStyle(
                                          color: b.slate.withValues(alpha: 0.68),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: b.slate,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.check,
                                      size: 13,
                                      color: b.cardSurface,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              SizedBox(height: isCompactHeight ? 6 : 12),
              // Launch session CTA
              FilledButton.icon(
                key: const ValueKey('dashboard-start-session-btn'),
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: isCompactHeight ? 12 : 16,
                  ),
                  backgroundColor: b.slate,
                  foregroundColor: b.cardSurface,
                  shape: bauhausBorder(radius: 10, color: b.slate),
                  elevation: 0,
                ),
                icon: Icon(
                  Icons.play_arrow,
                  size: isCompactHeight ? 20 : 24,
                ),
                label: AdaptiveText.label(
                  dueCount > 0
                      ? l10n.dashboardStartSessionDue(dueCount)
                      : l10n.dashboardStartSession,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  minFontSize: 12.0,
                  maxFontSize: 15.5,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: b.cardSurface,
                  ),
                ),
                onPressed: () async {
                  await ref
                      .read(sessionControllerProvider.notifier)
                      .startSession(maxCards: 20, maxNewCards: 5);
                  if (context.mounted) {
                    context.push('/session');
                  }
                },
              ),
            ],
          );

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            child: AdaptivePageContainer(
              child: AdaptiveSupportingPane(
                supportingFraction: 0.38,
                minSupportingWidth: 280.0,
                maxSupportingWidth: 420.0,
                primaryPane: primaryPane,
                supportingPane: supportingPane,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMetricCard({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color accentColor,
    VoidCallback? onTap,
  }) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(minHeight: 112.0),
      decoration: BoxDecoration(
        color: b.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.slate, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: b.slate,
            offset: const Offset(2, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 8.0,
              vertical: 14.0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: b.slate, width: 1.0),
                    ),
                    child: Icon(icon, color: b.slate, size: 18),
                  ),
                ),
                const SizedBox(height: 8),
                AdaptiveText.metric(
                  value,
                  minFontSize: 16.0,
                  maxFontSize: 28.0,
                  textAlign: TextAlign.center,
                  style: t.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
                const SizedBox(height: 4),
                AdaptiveText.label(
                  title.toUpperCase(),
                  minFontSize: 8.5,
                  maxFontSize: 11.5,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: t.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: b.slate.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
