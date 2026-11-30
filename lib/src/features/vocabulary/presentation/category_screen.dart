import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../referentiel/application/referentiel_controllers.dart';
import '../../settings/application/level_unlock_controller.dart';
import '../../settings/domain/cefr_level.dart';
import '../../settings/presentation/level_unlock_dialog.dart';
import '../domain/word.dart';
import '../../../../l10n/generated/app_localizations.dart';
import 'vocabulary_controller.dart';
import 'widgets/tatoeba_examples_sheet.dart';
import 'wiktionary_enrichment_widget.dart';

class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({super.key});

  Widget _buildStatusBadge(BuildContext context, String status) {
    final b = context.bauhaus;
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
      child: Text(
        vocabularyStatusLabel(l10n, status).toUpperCase(),
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: fg,
          fontSize: 10,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final filteredWordsAsync = ref.watch(filteredWordsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final selectedLevel = ref.watch(selectedLevelFilterProvider);
    final selectedStatus = ref.watch(selectedStatusFilterProvider);
    final progressMapAsync = ref.watch(wordProgressMapProvider);
    final unlockState = ref.watch(levelUnlockDisplayProvider);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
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
            Text(
              l10n.vocabularyTitle,
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5, fontSize: 16),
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
          // Search TextField
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: l10n.vocabularySearchHint,
                prefixIcon: Icon(Icons.search, color: b.slate),
              ),
              onChanged: (val) {
                ref.read(vocabularySearchQueryProvider.notifier).update(val);
              },
            ),
          ),

              // Category Chips
              categoriesAsync.when(
                data: (categories) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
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

              // Level Filter Chips (A1, A2, B1, B2)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 2.0),
                child: Row(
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

                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        avatar:
                            unlocked ? null : Icon(Icons.lock, size: 14, color: b.slate),
                        label: Text(chipLabel),
                        selected: isSelected,
                        selectedColor: unlocked ? chipColor : b.chalk,
                        onSelected: (selected) {
                          if (!unlocked) {
                            LevelUnlockDialog.show(context, lvl);
                            return;
                          }
                          if (selected) {
                            ref.read(selectedLevelFilterProvider.notifier).select(lvl.code);
                          }
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 4),

              // Status Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 2.0),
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

              const SizedBox(height: 8),

              // Words list
              Expanded(
                child: filteredWordsAsync.when(
                  data: (words) {
                    if (words.isEmpty) {
                      return Center(
                        child: Text(
                          l10n.vocabularyEmptySearch,
                          style: t.bodyMedium?.copyWith(color: b.slate.withValues(alpha: 0.6)),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: words.length,
                      itemBuilder: (context, index) {
                        final word = words[index];

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12.0),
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
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      word.term,
                                      style: t.titleMedium?.copyWith(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: b.slate,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        if (progressMapAsync.hasValue) ...[
                                          _buildStatusBadge(
                                            context,
                                            progressMapAsync.value![word.id] ?? statusNew,
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: b.cardSurface,
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: b.slate, width: 1),
                                            ),
                                            child: Text(
                                              word.level.toUpperCase(),
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: b.slate,
                                                fontSize: 10,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: b.chalk,
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: b.lineGrey, width: 1),
                                            ),
                                            child: Text(
                                              word.pos.toUpperCase(),
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: b.slate.withValues(alpha: 0.7),
                                                fontSize: 9,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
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
                                  child: Text(
                                    word.contextSentence,
                                    style: t.bodyMedium?.copyWith(height: 1.3),
                                  ),
                                ),
                                WiktionaryEnrichmentWidget(term: word.term),
                                const SizedBox(height: 6),
                                _WordMorphologyBridgeRow(word: word),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    icon: Icon(Icons.library_books, size: 14, color: b.slate),
                                    label: Text(
                                      l10n.vocabularyOtherTatoebaSentences,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: b.slate,
                                      ),
                                    ),
                                    onPressed: () {
                                      TatoebaExamplesSheet.show(context, word);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                  loading: () => Center(
                    child: CircularProgressIndicator(color: b.slate),
                  ),
                  error: (err, __) =>
                      Center(child: Text(l10n.vocabularyLoadError(err.toString()))),
                ),
              ),
            ],
          ),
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
