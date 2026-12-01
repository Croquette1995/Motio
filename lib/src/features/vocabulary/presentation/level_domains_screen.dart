import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../learning_engine/presentation/session_controller.dart';
import '../../settings/application/level_unlock_controller.dart';
import '../../settings/application/user_level_controller.dart';
import '../../settings/application/voice_settings_controller.dart';
import '../../settings/domain/cefr_level.dart';
import '../../settings/presentation/cefr_l10n.dart';
import '../../settings/presentation/level_unlock_dialog.dart';
import '../application/category_progress_service.dart';
import '../application/level_coverage_controller.dart';
import '../domain/level_coverage_service.dart';
import '../domain/word.dart';
import '../domain/word_categorizer_service.dart';
import 'vocabulary_controller.dart';
import 'widgets/tatoeba_examples_sheet.dart';

class LevelDomainsScreen extends ConsumerStatefulWidget {
  const LevelDomainsScreen({super.key});

  @override
  ConsumerState<LevelDomainsScreen> createState() => _LevelDomainsScreenState();
}

class _LevelDomainsScreenState extends ConsumerState<LevelDomainsScreen> {
  CefrLevel? _selectedLevel;
  String? _selectedCategoryName;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final activeUserLevel = ref.watch(userLevelProvider);
    final unlockState = ref.watch(levelUnlockDisplayProvider);
    final currentLevel = _selectedLevel ?? activeUserLevel;

    final progressAsync = ref.watch(levelCategoryProgressProvider(currentLevel));
    final coverageAsync = ref.watch(levelCoverageProvider(currentLevel));
    final progressMap = ref.watch(wordProgressMapProvider).valueOrNull ?? {};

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
                l10n.domainsTitle,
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
      body: Column(
        children: [
          // Sélecteur de niveau CECRL (Tabs Bauhaus)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              vertical: layout.isCompactHeight ? 4.0 : 8.0,
            ),
            decoration: BoxDecoration(
              color: b.cardSurface,
              border: Border(bottom: BorderSide(color: b.slate, width: 1.5)),
            ),
            child: AdaptivePageContainer(
              padding: EdgeInsets.symmetric(horizontal: layout.pageMargin),
              child: Row(
                children: CefrLevel.values.map((lvl) {
                  final isSelected = currentLevel == lvl;
                  final unlocked = unlockState.isUnlocked(lvl);
                  final pastel = switch (lvl) {
                    CefrLevel.a1 => b.pastelMint,
                    CefrLevel.a2 => b.pastelBlue,
                    CefrLevel.b1 => b.pastelYellow,
                    CefrLevel.b2 => b.pastelRed,
                  };

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        onTap: () {
                          if (!unlocked) {
                            LevelUnlockDialog.show(context, lvl);
                            return;
                          }
                          setState(() {
                            _selectedLevel = lvl;
                            _selectedCategoryName = null;
                          });
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            vertical: layout.isCompactHeight ? 6.0 : 8.0,
                            horizontal: 4.0,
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
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!unlocked) ...[
                                  Icon(Icons.lock, size: 12, color: b.slate),
                                  const SizedBox(width: 2),
                                ],
                                Flexible(
                                  child: AdaptiveText.label(
                                    lvl.code,
                                    maxLines: 1,
                                    minFontSize: 10.0,
                                    maxFontSize: 14.0,
                                    style: t.labelMedium?.copyWith(
                                      color: b.slate,
                                      fontWeight: isSelected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      letterSpacing: 0.5,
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
                }).toList(),
              ),
            ),
          ),

          // Contenu principal adaptatif (1-pane / 2-pane)
          Expanded(
            child: progressAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: AdaptivePageContainer(
                  child: ReadableMeasureBox(
                    child: AdaptiveText.body(
                      l10n.domainsProgressError(err.toString()),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              data: (data) {
                CategoryProgressData? selectedCategory;
                if (_selectedCategoryName != null) {
                  for (final cat in data.categories) {
                    if (cat.categoryName == _selectedCategoryName) {
                      selectedCategory = cat;
                      break;
                    }
                  }
                }

                final listPane = CustomScrollView(
                  key: const ValueKey('domains-list-pane'),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.only(
                        top: layout.isCompactHeight ? 10.0 : 16.0,
                        bottom: layout.pageMargin,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _buildLevelSummaryCard(
                            context,
                            data,
                            activeUserLevel,
                            coverageAsync,
                          ),
                          SizedBox(height: layout.isCompactHeight ? 12 : 20),
                          Row(
                            children: [
                              Expanded(
                                child: AdaptiveText.label(
                                  l10n.domainsCount(data.categories.length),
                                  maxLines: 2,
                                  softWrap: true,
                                  minFontSize: 10.0,
                                  maxFontSize: 13.0,
                                  style: t.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                    color: b.slate.withValues(alpha: 0.7),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: AdaptiveText.label(
                                  l10n.domainsLevelLabel(data.level.code),
                                  maxLines: 1,
                                  minFontSize: 10.0,
                                  maxFontSize: 13.0,
                                  style: t.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: b.slate.withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (data.categories.isEmpty)
                            _buildEmptyDomainsCard(context)
                          else if (!layout.isExpandedOrLarger &&
                              layout.isMediumWidth)
                            AdaptiveResponsiveGrid(
                              key: const ValueKey('domains-medium-grid'),
                              minItemWidth: 280.0,
                              minColumns: 1,
                              maxColumns: 2,
                              children: [
                                for (final cat in data.categories)
                                  _buildCategoryCard(
                                    context,
                                    cat,
                                    isSelected: false,
                                    isTwoPane: false,
                                  ),
                              ],
                            )
                          else
                            for (final cat in data.categories)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14.0),
                                child: _buildCategoryCard(
                                  context,
                                  cat,
                                  isSelected:
                                      _selectedCategoryName == cat.categoryName,
                                  isTwoPane: layout.isExpandedOrLarger,
                                ),
                              ),
                        ]),
                      ),
                    ),
                  ],
                );

                final detailPane = selectedCategory == null
                    ? null
                    : _buildDomainDetailPane(
                        context,
                        selectedCategory,
                        progressMap,
                        isSinglePane: !layout.isExpandedOrLarger,
                      );

                return AdaptivePageContainer(
                  padding: EdgeInsets.symmetric(horizontal: layout.pageMargin),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final listDetail = Padding(
                        padding: EdgeInsets.only(
                          bottom:
                              layout.isExpandedOrLarger ? layout.gutter : 0.0,
                        ),
                        child: AdaptiveListDetail(
                          listFraction: 0.42,
                          minListWidth: 300.0,
                          maxListWidth: 460.0,
                          listPane: listPane,
                          detailPane: detailPane,
                        ),
                      );
                      if (constraints.hasBoundedHeight) {
                        return SizedBox(
                          height: constraints.maxHeight,
                          child: listDetail,
                        );
                      }
                      return listDetail;
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDomainsCard(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: b.chalk,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: b.lineGrey, width: 1),
      ),
      child: ReadableMeasureBox(
        child: Column(
          children: [
            Icon(
              Icons.inbox,
              size: 40,
              color: b.slate.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 10),
            AdaptiveText.body(
              l10n.domainsEmpty,
              textAlign: TextAlign.center,
              style: t.bodyMedium?.copyWith(
                color: b.slate.withValues(alpha: 0.8),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: b.slate,
                foregroundColor: b.cardSurface,
              ),
              icon: const Icon(Icons.bolt, size: 18),
              label: Text(l10n.domainsEnrichCta),
              onPressed: () => context.push('/enrichment'),
            ),
          ],
        ),
      ),
    );
  }

  /// Carte de synthèse globale pour le niveau sélectionné
  Widget _buildLevelSummaryCard(
    BuildContext context,
    LevelProgressData data,
    CefrLevel activeUserLevel,
    AsyncValue<LevelCoverage> coverageAsync,
  ) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: AdaptiveText.title(
                  cefrLevelLabel(l10n, data.level).toUpperCase(),
                  style: t.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 4,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (data.level.index < activeUserLevel.index)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: b.pastelBlue,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: b.slate, width: 1),
                        ),
                        child: AdaptiveText.label(
                          l10n.domainsLevelRevision(data.level.code),
                          maxLines: 1,
                          minFontSize: 9.0,
                          maxFontSize: 12.0,
                          style: t.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: b.slate,
                          ),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: b.pastelYellow,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: b.slate, width: 1),
                      ),
                      child: AdaptiveText.label(
                        l10n.domainsWordQuota(
                          data.totalWords,
                          data.level.levelWordQuota,
                        ),
                        maxLines: 1,
                        minFontSize: 9.0,
                        maxFontSize: 12.0,
                        style: t.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: b.slate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AdaptiveText.body(
            cefrLevelDescription(l10n, data.level),
            minFontSize: 11.0,
            maxFontSize: 14.0,
            style: t.bodySmall?.copyWith(
              color: b.slate.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 12),

          // Suivi de couverture : remplissage du quota non cumulé du niveau
          coverageAsync.when(
            data: (coverage) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AdaptiveText.label(
                        l10n.domainsCoverage(
                          coverage.languageCode.toUpperCase(),
                        ),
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
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: AdaptiveText.label(
                        coverage.isQuotaReached
                            ? l10n.domainsQuotaReached
                            : l10n.domainsRemaining(coverage.remainingWords),
                        maxLines: 2,
                        softWrap: true,
                        textAlign: TextAlign.right,
                        minFontSize: 9.5,
                        maxFontSize: 12.0,
                        style: t.labelSmall?.copyWith(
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
                    valueColor: AlwaysStoppedAnimation<Color>(b.pastelMint),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
            loading: () => const SizedBox.shrink(),
            error: (err, _) => AdaptiveText.body(
              l10n.domainsCoverageError(err.toString()),
              minFontSize: 11.0,
              maxFontSize: 13.0,
              style: t.bodySmall?.copyWith(
                color: b.slate.withValues(alpha: 0.6),
              ),
            ),
          ),

          // Barre d'avancement du niveau
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: data.levelCompletionRate,
              minHeight: 10,
              backgroundColor: b.chalk,
              valueColor: AlwaysStoppedAnimation<Color>(b.slate),
            ),
          ),
          const SizedBox(height: 8),

          // Décompte par statuts (Wrap anti-overflow)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _buildStatBadge(
                b.pastelMint,
                l10n.domainsMasteredBadge(data.totalMastered),
              ),
              _buildStatBadge(
                b.pastelYellow,
                l10n.domainsReviewBadge(data.totalReview),
              ),
              _buildStatBadge(
                b.pastelBlue,
                l10n.domainsLearningBadge(data.totalLearning),
              ),
              _buildStatBadge(
                b.chalk,
                l10n.domainsNewBadge(data.totalNew),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatBadge(Color bg, String text) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: b.slate, width: 0.8),
      ),
      child: AdaptiveText.label(
        text,
        maxLines: 1,
        minFontSize: 9.0,
        maxFontSize: 11.0,
        style: t.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: b.slate,
        ),
      ),
    );
  }

  /// Carte d'une catégorie / domaine (sélectionnable pour 1-pane / 2-pane)
  Widget _buildCategoryCard(
    BuildContext context,
    CategoryProgressData cat, {
    required bool isSelected,
    required bool isTwoPane,
  }) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final highlightSelected = isTwoPane && isSelected;

    return Container(
      key: ValueKey('domain-card-${cat.categoryName}'),
      decoration: BoxDecoration(
        color: highlightSelected
            ? b.pastelYellow.withValues(alpha: 0.28)
            : b.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: b.slate,
          width: highlightSelected ? 2.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: b.slate,
            offset: highlightSelected ? const Offset(3, 3) : const Offset(2, 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        onTap: () {
          setState(() {
            _selectedCategoryName = cat.categoryName;
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: cat.domain.accentColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: b.slate, width: 1.2),
                    ),
                    child: Icon(cat.domain.icon, size: 20, color: b.slate),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AdaptiveText.title(
                          _semanticDomainLabel(l10n, cat.domain),
                          style: t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: b.slate,
                          ),
                        ),
                        const SizedBox(height: 2),
                        AdaptiveText.body(
                          l10n.domainsCategorySubtitle(
                            cat.categoryName,
                            cat.totalCount,
                          ),
                          minFontSize: 10.5,
                          maxFontSize: 13.0,
                          style: t.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: b.slate.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right,
                    color: b.slate,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: cat.explorationRate > 0 ? b.pastelMint : b.chalk,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: b.slate, width: 1),
                ),
                child: AdaptiveText.label(
                  _categoryStatusLabel(l10n, cat).toUpperCase(),
                  maxLines: 1,
                  minFontSize: 9.0,
                  maxFontSize: 11.0,
                  style: t.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Barre de progression multi-statuts de la catégorie
              _buildSegmentedProgressBar(context, cat),

              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: AdaptiveText.label(
                      l10n.domainsMastery(
                        (cat.masteryRate * 100).toInt(),
                        cat.masteredCount,
                        cat.totalCount,
                      ),
                      maxLines: 2,
                      softWrap: true,
                      minFontSize: 9.5,
                      maxFontSize: 12.0,
                      style: t.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: b.slate.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: AdaptiveText.label(
                      l10n.domainsStudied(cat.totalCount - cat.newCount),
                      maxLines: 2,
                      softWrap: true,
                      textAlign: TextAlign.right,
                      minFontSize: 9.5,
                      maxFontSize: 12.0,
                      style: t.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: b.slate.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDomainDetailPane(
    BuildContext context,
    CategoryProgressData cat,
    Map<int, String> progressMap, {
    required bool isSinglePane,
  }) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    return Column(
      key: ValueKey('domains-detail-pane-${cat.categoryName}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isSinglePane) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6.0),
            child: Row(
              children: [
                TextButton.icon(
                  key: const ValueKey('domains-detail-back'),
                  style: TextButton.styleFrom(
                    foregroundColor: b.slate,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: Text(
                    l10n.commonBack,
                    style: t.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: b.slate,
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _selectedCategoryName = null;
                    });
                  },
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1.5, color: b.lineGrey),
        ],
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(
              isSinglePane
                  ? (layout.isCompactHeight ? 12.0 : 16.0)
                  : layout.pageMargin,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cat.domain.accentColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: b.slate, width: 1.5),
                      ),
                      child: Icon(cat.domain.icon, size: 24, color: b.slate),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AdaptiveText.headline(
                            _semanticDomainLabel(l10n, cat.domain),
                            style: t.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: b.slate,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AdaptiveText.body(
                            l10n.domainsCategorySubtitle(
                              cat.categoryName,
                              cat.totalCount,
                            ),
                            style: t.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: b.slate.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildSegmentedProgressBar(context, cat),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    AdaptiveText.label(
                      l10n.domainsMastery(
                        (cat.masteryRate * 100).toInt(),
                        cat.masteredCount,
                        cat.totalCount,
                      ),
                      maxLines: 2,
                      softWrap: true,
                      style: t.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: b.slate.withValues(alpha: 0.8),
                      ),
                    ),
                    AdaptiveText.label(
                      l10n.domainsStudied(cat.totalCount - cat.newCount),
                      maxLines: 2,
                      softWrap: true,
                      style: t.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: b.slate.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: layout.gutter),
                AdaptiveResponsiveGrid(
                  minItemWidth: 290.0,
                  minColumns: 1,
                  maxColumns: 2,
                  children: [
                    for (final word in cat.words)
                      _buildWordLearningCard(
                        context,
                        word,
                        progressMap[word.id] ?? statusNew,
                      ),
                  ],
                ),
                SizedBox(height: layout.gutter),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: b.slate,
                      side: BorderSide(color: b.slate, width: 1.2),
                    ),
                    icon: const Icon(Icons.bolt, size: 16),
                    label: Text(l10n.domainsEnrichExpandedCta),
                    onPressed: () => context.push('/enrichment'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Barre de progression segmentée Bauhaus (Maîtrisé, Révision, En cours, Nouveau)
  Widget _buildSegmentedProgressBar(
    BuildContext context,
    CategoryProgressData cat,
  ) {
    final b = context.bauhaus;
    if (cat.totalCount == 0) return const SizedBox.shrink();

    return Container(
      height: 8,
      decoration: BoxDecoration(
        color: b.chalk,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: b.slate, width: 0.8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: Row(
          children: [
            if (cat.masteredCount > 0)
              Expanded(
                flex: cat.masteredCount,
                child: Container(color: b.pastelMint),
              ),
            if (cat.reviewCount > 0)
              Expanded(
                flex: cat.reviewCount,
                child: Container(color: b.pastelYellow),
              ),
            if (cat.learningCount > 0)
              Expanded(
                flex: cat.learningCount,
                child: Container(color: b.pastelBlue),
              ),
            if (cat.newCount > 0)
              Expanded(
                flex: cat.newCount,
                child: Container(color: b.chalk),
              ),
          ],
        ),
      ),
    );
  }

  /// Carte d'apprentissage individuelle pour un mot du domaine
  Widget _buildWordLearningCard(
    BuildContext context,
    Word word,
    String status,
  ) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final voiceNotifier = ref.read(voiceSettingsProvider.notifier);

    final (Color statusBg, Color statusFg) = switch (status) {
      statusMastered => (b.pastelMint, b.slate),
      statusDue => (b.pastelRed, b.slate),
      statusReview => (b.pastelYellow, b.slate),
      statusLearning => (b.pastelBlue, b.slate),
      _ => (b.chalk, b.slate),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: b.cardSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: b.slate, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: AdaptiveText.title(
                  word.term,
                  style: t.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 4,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: b.chalk,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: b.lineGrey, width: 1),
                      ),
                      child: AdaptiveText.label(
                        word.pos.toUpperCase(),
                        maxLines: 1,
                        minFontSize: 8.5,
                        maxFontSize: 11.0,
                        style: t.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: b.slate.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: b.slate, width: 0.8),
                      ),
                      child: AdaptiveText.label(
                        vocabularyStatusLabel(l10n, status).toUpperCase(),
                        maxLines: 1,
                        minFontSize: 8.5,
                        maxFontSize: 11.0,
                        style: t.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: statusFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          AdaptiveText.body(
            word.translation,
            style: t.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: b.slate.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: b.chalk,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: b.lineGrey, width: 1),
            ),
            child: AdaptiveText.body(
              word.contextSentence,
              minFontSize: 11.0,
              maxFontSize: 14.0,
              style: t.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: b.slate.withValues(alpha: 0.8),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.volume_up, size: 18),
                tooltip: l10n.domainsListenWord,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.only(right: 8),
                onPressed: () {
                  voiceNotifier.speak(word.term);
                },
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(Icons.library_books, size: 14, color: b.slate),
                    label: Text(
                      l10n.domainsOtherTatoebaExamples,
                      style: t.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: b.slate,
                      ),
                    ),
                    onPressed: () {
                      TatoebaExamplesSheet.show(context, word);
                    },
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_note, size: 20),
                tooltip: l10n.domainsPracticeTooltip,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.only(left: 4),
                onPressed: () async {
                  await ref.read(sessionControllerProvider.notifier).startSession(
                        maxCards: 5,
                        maxNewCards: 2,
                      );
                  if (context.mounted) {
                    context.push('/session');
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _categoryStatusLabel(AppLocalizations l10n, CategoryProgressData cat) {
  return switch (cat.statusKey) {
    'empty' => l10n.domainsStatusEmpty,
    'mastered' => l10n.domainsStatusMastered,
    'inProgress' => l10n.domainsStatusInProgress,
    _ => l10n.domainsStatusNotStarted,
  };
}

String _semanticDomainLabel(AppLocalizations l10n, SemanticDomain domain) {
  return l10n.localeName == 'en' ? domain.labelEn : domain.labelFr;
}
