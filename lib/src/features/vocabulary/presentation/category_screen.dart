import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../referentiel/application/referentiel_controllers.dart';
import '../../settings/application/level_unlock_controller.dart';
import '../../settings/application/voice_settings_controller.dart';
import '../../settings/domain/cefr_level.dart';
import '../../settings/presentation/level_unlock_dialog.dart';
import '../domain/word.dart';
import 'vocabulary_controller.dart';
import 'widgets/tatoeba_examples_sheet.dart';
import 'wiktionary_enrichment_widget.dart';

class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key});

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  int? _selectedWordId;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(vocabularySearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildStatusBadge(BuildContext context, String status) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final (Color bg, Color fg) = switch (status) {
      statusDue => (b.pastelRed, b.slate),
      statusMastered => (b.pastelMint, b.slate),
      statusReview => (b.pastelYellow, b.slate),
      statusLearning => (b.pastelBlue, b.slate),
      _ => (b.chalk, b.slate),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: b.slate, width: 1),
      ),
      child: AdaptiveText.label(
        vocabularyStatusLabel(l10n, status).toUpperCase(),
        maxLines: 1,
        minFontSize: 9.0,
        maxFontSize: 11.5,
        style: t.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: fg,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTagBadge(
    BuildContext context,
    String text, {
    required Color backgroundColor,
    required Color borderColor,
    required Color textColor,
  }) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: AdaptiveText.label(
        text,
        maxLines: 1,
        minFontSize: 9.0,
        maxFontSize: 11.5,
        style: t.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: textColor,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final layout = context.layout;
    final filteredWordsAsync = ref.watch(filteredWordsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final selectedLevel = ref.watch(selectedLevelFilterProvider);
    final selectedStatus = ref.watch(selectedStatusFilterProvider);
    final progressMapAsync = ref.watch(wordProgressMapProvider);
    final unlockState = ref.watch(levelUnlockDisplayProvider);
    final l10n = AppLocalizations.of(context);

    final currentWords = filteredWordsAsync.valueOrNull;
    Word? selectedWord;
    if (_selectedWordId != null && currentWords != null) {
      for (final word in currentWords) {
        if (word.id == _selectedWordId) {
          selectedWord = word;
          break;
        }
      }
    }

    final listPane = CustomScrollView(
      key: const ValueKey('vocab-list-pane'),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(
            top: layout.isCompactHeight ? 6.0 : 10.0,
            bottom: 8.0,
          ),
          sliver: SliverToBoxAdapter(
            child: _buildFiltersSection(
              context: context,
              categoriesAsync: categoriesAsync,
              selectedCategory: selectedCategory,
              selectedLevel: selectedLevel,
              selectedStatus: selectedStatus,
              unlockState: unlockState,
            ),
          ),
        ),
        ...filteredWordsAsync.when(
          data: (words) {
            if (words.isEmpty) {
              return [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(layout.pageMargin),
                      child: ReadableMeasureBox(
                        child: AdaptiveText.body(
                          l10n.vocabularyEmptySearch,
                          textAlign: TextAlign.center,
                          style: t.bodyMedium?.copyWith(
                            color: b.slate.withValues(alpha: 0.65),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ];
            }

            return [
              SliverPadding(
                padding: EdgeInsets.only(bottom: layout.pageMargin),
                sliver: SliverList.builder(
                  itemCount: words.length,
                  itemBuilder: (context, index) {
                    final word = words[index];
                    final status = progressMapAsync.hasValue
                        ? (progressMapAsync.value![word.id] ?? statusNew)
                        : null;
                    return _buildWordCard(
                      context: context,
                      word: word,
                      status: status,
                      isSelected: _selectedWordId == word.id,
                      isTwoPane: layout.isExpandedOrLarger,
                    );
                  },
                ),
              ),
            ];
          },
          loading: () => [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: b.slate),
              ),
            ),
          ],
          error: (err, __) => [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(layout.pageMargin),
                  child: ReadableMeasureBox(
                    child: AdaptiveText.body(
                      l10n.vocabularyLoadError(err.toString()),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    final detailPane = selectedWord == null
        ? null
        : _buildDetailPane(
            context: context,
            word: selectedWord,
            status: progressMapAsync.hasValue
                ? (progressMapAsync.value![selectedWord.id] ?? statusNew)
                : null,
            isSinglePane: !layout.isExpandedOrLarger,
          );

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: layout.isCompactHeight ? 48.0 : null,
        title: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: b.pastelBlue,
                shape: BoxShape.circle,
                border: Border.all(color: b.slate, width: 1),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: AdaptiveText.title(
                l10n.vocabularyTitle,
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
      body: AdaptivePageContainer(
        padding: EdgeInsets.symmetric(horizontal: layout.pageMargin),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final listDetail = Padding(
              padding: EdgeInsets.only(
                bottom: layout.isExpandedOrLarger ? layout.gutter : 0.0,
              ),
              child: AdaptiveListDetail(
                listFraction: 0.40,
                minListWidth: 280.0,
                maxListWidth: 440.0,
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
      ),
    );
  }

  Widget _buildFiltersSection({
    required BuildContext context,
    required AsyncValue<List<String>> categoriesAsync,
    required String? selectedCategory,
    required String? selectedLevel,
    required String? selectedStatus,
    required LevelUnlockState unlockState,
  }) {
    final b = context.bauhaus;
    final layout = context.layout;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search TextField
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            isDense: layout.isCompactHeight,
            hintText: l10n.vocabularySearchHint,
            prefixIcon: Icon(Icons.search, color: b.slate),
          ),
          onChanged: (val) {
            ref.read(vocabularySearchQueryProvider.notifier).update(val);
          },
        ),
        const SizedBox(height: 8),

        // Category Chips
        categoriesAsync.when(
          data: (categories) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 2.0),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(l10n.vocabularyAllCategories),
                  selected: selectedCategory == null,
                  selectedColor: b.pastelYellow,
                  onSelected: (_) {
                    ref.read(selectedCategoryProvider.notifier).select(null);
                  },
                ),
                const SizedBox(width: 8),
                ...categories.map((cat) {
                  final isSelected = selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(cat.toUpperCase()),
                      selected: isSelected,
                      selectedColor: b.pastelYellow,
                      onSelected: (selected) {
                        ref.read(selectedCategoryProvider.notifier).select(
                              selected ? cat : null,
                            );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),

        const SizedBox(height: 4),

        // Level Filter Chips (A1, A2, B1, B2)
        Wrap(
          spacing: 8.0,
          runSpacing: 6.0,
          children: CefrLevel.values.map((lvl) {
            final isSelected = selectedLevel?.toUpperCase() == lvl.code;
            final unlocked = unlockState.isUnlocked(lvl);
            final isReview = unlockState.isReviewLevel(lvl);
            final chipColor = switch (lvl) {
              CefrLevel.a1 => b.pastelMint,
              CefrLevel.a2 => b.pastelBlue,
              CefrLevel.b1 => b.pastelYellow,
              CefrLevel.b2 => b.pastelRed,
            };

            final chipLabel = unlocked && isReview
                ? l10n.vocabularyReviewLevelChip(lvl.code)
                : l10n.vocabularyLevelChip(lvl.code);

            return ChoiceChip(
              avatar: unlocked
                  ? null
                  : Icon(Icons.lock, size: 14, color: b.slate),
              label: Text(chipLabel),
              selected: isSelected,
              selectedColor: unlocked ? chipColor : b.chalk,
              onSelected: (selected) {
                if (!unlocked) {
                  LevelUnlockDialog.show(context, lvl);
                  return;
                }
                if (selected) {
                  ref
                      .read(selectedLevelFilterProvider.notifier)
                      .select(lvl.code);
                }
              },
            );
          }).toList(),
        ),

        const SizedBox(height: 6),

        // Status Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(vertical: 2.0),
          child: Row(
            children: [
              FilterChip(
                label: Text(l10n.vocabularyAllStatuses),
                selected: selectedStatus == null,
                selectedColor: b.pastelBlue,
                onSelected: (_) {
                  ref.read(selectedStatusFilterProvider.notifier).select(null);
                },
              ),
              const SizedBox(width: 8),
              ...statusLabelKeys.map((st) {
                final isSelected = selectedStatus == st;
                final chipAccent = switch (st) {
                  statusDue => b.pastelRed,
                  statusMastered => b.pastelMint,
                  statusReview => b.pastelYellow,
                  _ => b.pastelBlue,
                };

                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    avatar: st == statusDue
                        ? Icon(Icons.alarm, size: 14, color: b.slate)
                        : null,
                    label: Text(vocabularyStatusLabel(l10n, st).toUpperCase()),
                    selected: isSelected,
                    selectedColor: chipAccent,
                    onSelected: (selected) {
                      ref.read(selectedStatusFilterProvider.notifier).select(
                            selected ? st : null,
                          );
                    },
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWordCard({
    required BuildContext context,
    required Word word,
    required String? status,
    required bool isSelected,
    required bool isTwoPane,
  }) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final highlightSelected = isTwoPane && isSelected;

    return Container(
      key: ValueKey('vocab-word-card-${word.id}'),
      margin: const EdgeInsets.only(bottom: 12.0),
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
            _selectedWordId = word.id;
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(14.0),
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
                        if (status != null) _buildStatusBadge(context, status),
                        _buildTagBadge(
                          context,
                          word.level.toUpperCase(),
                          backgroundColor: b.cardSurface,
                          borderColor: b.slate,
                          textColor: b.slate,
                        ),
                        _buildTagBadge(
                          context,
                          word.pos.toUpperCase(),
                          backgroundColor: b.chalk,
                          borderColor: b.lineGrey,
                          textColor: b.slate.withValues(alpha: 0.75),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              AdaptiveText.body(
                word.translation,
                style: t.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w600,
                  color: b.slate.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: b.chalk,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: b.lineGrey, width: 1.2),
                ),
                child: AdaptiveText.body(
                  word.contextSentence,
                  maxLines: isTwoPane ? 3 : null,
                  overflow: isTwoPane ? TextOverflow.ellipsis : null,
                  style: t.bodyMedium?.copyWith(height: 1.3),
                ),
              ),
              if (!isTwoPane) ...[
                WiktionaryEnrichmentWidget(term: word.term),
                const SizedBox(height: 6),
                _WordMorphologyBridgeRow(word: word),
                Align(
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
                      l10n.vocabularyOtherTatoebaSentences,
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
              ] else ...[
                const SizedBox(height: 8),
                _WordMorphologyBridgeRow(word: word),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailPane({
    required BuildContext context,
    required Word word,
    required String? status,
    required bool isSinglePane,
  }) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final voiceNotifier = ref.read(voiceSettingsProvider.notifier);

    return Column(
      key: ValueKey('vocab-detail-pane-${word.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isSinglePane) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6.0),
            child: Row(
              children: [
                TextButton.icon(
                  key: const ValueKey('vocab-detail-back'),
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
                      _selectedWordId = null;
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
            child: ReadableMeasureBox(
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AdaptiveText.headline(
                              word.term,
                              style: t.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: b.slate,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AdaptiveText.title(
                              word.translation,
                              style: t.titleMedium?.copyWith(
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w600,
                                color: b.slate.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.volume_up),
                        tooltip: l10n.domainsListenWord,
                        onPressed: () => voiceNotifier.speak(word.term),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (status != null) _buildStatusBadge(context, status),
                      _buildTagBadge(
                        context,
                        word.level.toUpperCase(),
                        backgroundColor: b.pastelYellow,
                        borderColor: b.slate,
                        textColor: b.slate,
                      ),
                      _buildTagBadge(
                        context,
                        word.pos.toUpperCase(),
                        backgroundColor: b.chalk,
                        borderColor: b.slate,
                        textColor: b.slate,
                      ),
                      _buildTagBadge(
                        context,
                        word.category.toUpperCase(),
                        backgroundColor: b.pastelBlue.withValues(alpha: 0.25),
                        borderColor: b.slate,
                        textColor: b.slate,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: b.chalk,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: b.lineGrey, width: 1.5),
                    ),
                    child: AdaptiveText.body(
                      word.contextSentence,
                      style: t.bodyMedium?.copyWith(
                        height: 1.4,
                        color: b.slate,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _WordMorphologyBridgeRow(word: word),
                  WiktionaryEnrichmentWidget(
                    term: word.term,
                    collapsible: false,
                    initiallyExpanded: true,
                  ),
                  SizedBox(height: layout.gutter),
                  TatoebaExamplesPanel(word: word),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WordMorphologyBridgeRow extends ConsumerWidget {
  final Word word;
  const _WordMorphologyBridgeRow({required this.word});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);
    final linksAsync = ref.watch(wordMorphologyLinksProvider(word));
    final links = linksAsync.valueOrNull;
    if (links == null || !links.hasAny) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          if (links.conjugation != null)
            ActionChip(
              avatar: Icon(Icons.menu_book, size: 14, color: b.slate),
              backgroundColor: b.pastelYellow,
              label: Text(l10n.vocabularySeeConjugation),
              onPressed: () =>
                  context.push('/referentiel/conjugation/${links.conjugation!.id}'),
            ),
          ...links.declensions.map(
            (d) => ActionChip(
              avatar: Icon(Icons.table_chart_outlined, size: 14, color: b.slate),
              backgroundColor: b.pastelMint,
              label: Text(l10n.vocabularySeeDeclension(d.pos.code)),
              onPressed: () => context.push('/referentiel/declension/${d.id}'),
            ),
          ),
        ],
      ),
    );
  }
}
