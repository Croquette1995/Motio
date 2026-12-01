import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../settings/application/learned_language_controller.dart';
import '../../settings/presentation/cefr_l10n.dart';
import '../application/referentiel_controllers.dart';
import '../domain/conjugation.dart';
import '../domain/declension.dart';
import '../domain/grammar_lesson.dart';
import 'conjugation_detail_screen.dart';
import 'declension_detail_screen.dart';
import 'lesson_detail_screen.dart';

enum _ReferentielSection { lessons, conjugations, declensions }

class ReferentielScreen extends ConsumerStatefulWidget {
  const ReferentielScreen({super.key});

  @override
  ConsumerState<ReferentielScreen> createState() => _ReferentielScreenState();
}

class _ReferentielScreenState extends ConsumerState<ReferentielScreen> {
  _ReferentielSection _section = _ReferentielSection.lessons;
  String _search = '';
  bool _onlyIrregular = false;
  DeclensionPos? _posFilter;
  int? _selectedLessonId;
  int? _selectedConjugationId;
  int? _selectedDeclensionId;

  void _clearSelection(_ReferentielSection section) {
    setState(() {
      switch (section) {
        case _ReferentielSection.lessons:
          _selectedLessonId = null;
        case _ReferentielSection.conjugations:
          _selectedConjugationId = null;
        case _ReferentielSection.declensions:
          _selectedDeclensionId = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final layout = context.layout;
    final langsAsync = ref.watch(referentielLanguagesProvider);
    final activeLangAsync = ref.watch(activeLanguageRecordProvider);
    final isStudio = ref.watch(referentielStudioModeProvider);
    final l10n = AppLocalizations.of(context);

    final lessonsAsync = ref.watch(referentielLessonsProvider);
    final conjAsync = ref.watch(referentielConjugationsProvider);
    final declAsync = ref.watch(referentielDeclensionsProvider);
    final progressMap =
        ref.watch(lessonProgressMapProvider).valueOrNull ?? const {};

    final activeLang = activeLangAsync.valueOrNull;
    final hasDeclensions = activeLang?.grammarProfile.hasDeclensions ?? false;
    final hasVerbParadigms =
        activeLang?.grammarProfile.hasVerbParadigms ?? true;
    var effectiveSection = _section;
    if (!hasDeclensions &&
        effectiveSection == _ReferentielSection.declensions) {
      effectiveSection = _ReferentielSection.lessons;
    }
    if (!hasVerbParadigms &&
        effectiveSection == _ReferentielSection.conjugations) {
      effectiveSection = _ReferentielSection.lessons;
    }

    final selectedLesson = _findById(
      lessonsAsync.valueOrNull,
      _selectedLessonId,
      (l) => l.id,
    );
    final selectedConj = _findById(
      conjAsync.valueOrNull,
      _selectedConjugationId,
      (c) => c.id,
    );
    final selectedDecl = _findById(
      declAsync.valueOrNull,
      _selectedDeclensionId,
      (d) => d.id,
    );

    final detailPane = _buildDetailPane(
      context: context,
      section: effectiveSection,
      isStudio: isStudio,
      selectedLesson: selectedLesson,
      selectedConj: selectedConj,
      selectedDecl: selectedDecl,
      isSinglePane: !layout.isExpandedOrLarger,
    );

    final listPane = CustomScrollView(
      key: const ValueKey('referentiel-list-pane'),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(
            top: layout.isCompactHeight ? 6.0 : 10.0,
            bottom: 8.0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isStudio) ...[
                  _buildStudioToolbar(context, effectiveSection),
                  const SizedBox(height: 8),
                ],
                _buildSearchAndFilters(
                  context,
                  effectiveSection,
                  hasDeclensions,
                ),
              ],
            ),
          ),
        ),
        ...switch (effectiveSection) {
          _ReferentielSection.lessons => _buildLessonsSlivers(
            context: context,
            lessonsAsync: lessonsAsync,
            progressMap: progressMap,
            isStudio: isStudio,
            isTwoPane: layout.isExpandedOrLarger,
          ),
          _ReferentielSection.conjugations => _buildConjugationsSlivers(
            context: context,
            conjAsync: conjAsync,
            isStudio: isStudio,
            isTwoPane: layout.isExpandedOrLarger,
          ),
          _ReferentielSection.declensions => _buildDeclensionsSlivers(
            context: context,
            declAsync: declAsync,
            isStudio: isStudio,
            isTwoPane: layout.isExpandedOrLarger,
          ),
        },
      ],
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
                color: b.pastelYellow,
                shape: BoxShape.circle,
                border: Border.all(color: b.slate, width: 1),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: AdaptiveText.title(
                l10n.referentielTitle,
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
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilterChip(
              avatar: Icon(
                isStudio ? Icons.edit : Icons.school_outlined,
                size: 15,
                color: b.slate,
              ),
              label: Text(
                isStudio
                    ? l10n.referentielStudioMode
                    : l10n.referentielLearnerMode,
              ),
              selected: isStudio,
              selectedColor: b.pastelYellow,
              onSelected: (v) {
                ref.read(referentielStudioModeProvider.notifier).setEnabled(v);
              },
            ),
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
          // Langue : imposée (langue apprise) côté apprenant,
          // sélectionnable uniquement en mode STUDIO.
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              vertical: layout.isCompactHeight ? 5.0 : 8.0,
            ),
            decoration: BoxDecoration(
              color: b.cardSurface,
              border: Border(bottom: BorderSide(color: b.slate, width: 1.5)),
            ),
            child: AdaptivePageContainer(
              padding: layout.pagePadding,
              centerContent: true,
              child: !isStudio
                  ? AdaptiveText.label(
                      l10n.referentielLearnedLanguageBanner(
                        learningLanguageName(
                          l10n,
                          ref.watch(learnedLanguageProvider).code,
                        ),
                      ),
                      maxLines: 2,
                      minFontSize: 10,
                      maxFontSize: 13,
                      style: t.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: b.slate,
                      ),
                    )
                  : langsAsync.when(
                      loading: () => const SizedBox(height: 32),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (langs) => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: langs.map((lang) {
                            final studioLang = ref.watch(
                              studioReferentielLangProvider,
                            );
                            final selected = studioLang == lang.code;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  '${lang.code.toUpperCase()} · ${lang.displayName()}',
                                ),
                                selected: selected,
                                selectedColor: b.pastelBlue,
                                onSelected: (_) {
                                  ref
                                      .read(
                                        studioReferentielLangProvider.notifier,
                                      )
                                      .select(lang.code);
                                },
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
            ),
          ),

          // Sub-tabs (Leçons / Conjugaisons / Déclinaisons si has_declensions)
          Padding(
            padding: EdgeInsets.only(
              top: layout.isCompactHeight ? 6.0 : 10.0,
              bottom: layout.isCompactHeight ? 4.0 : 6.0,
            ),
            child: AdaptivePageContainer(
              padding: layout.pagePadding,
              child: Row(
                children: [
                  _subTabButton(
                    context,
                    label: l10n.referentielLessonsTab,
                    selected: effectiveSection == _ReferentielSection.lessons,
                    accent: b.pastelYellow,
                    onTap: () =>
                        setState(() => _section = _ReferentielSection.lessons),
                  ),
                  if (hasVerbParadigms) ...[
                    const SizedBox(width: 8),
                    _subTabButton(
                      context,
                      label: l10n.referentielConjugationsTab,
                      selected:
                          effectiveSection == _ReferentielSection.conjugations,
                      accent: b.pastelBlue,
                      onTap: () => setState(
                        () => _section = _ReferentielSection.conjugations,
                      ),
                    ),
                  ],
                  if (hasDeclensions) ...[
                    const SizedBox(width: 8),
                    _subTabButton(
                      context,
                      label: l10n.referentielDeclensionsTab,
                      selected:
                          effectiveSection == _ReferentielSection.declensions,
                      accent: b.pastelMint,
                      onTap: () => setState(
                        () => _section = _ReferentielSection.declensions,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          Expanded(
            child: AdaptivePageContainer(
              padding: layout.pagePadding,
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
          ),
        ],
      ),
    );
  }

  T? _findById<T>(List<T>? items, int? id, int Function(T) idOf) {
    if (items == null || id == null) return null;
    for (final item in items) {
      if (idOf(item) == id) return item;
    }
    return null;
  }

  Widget _buildStudioToolbar(
    BuildContext context,
    _ReferentielSection effectiveSection,
  ) {
    final l10n = AppLocalizations.of(context);
    final newLabel = switch (effectiveSection) {
      _ReferentielSection.lessons => l10n.referentielNewLesson,
      _ReferentielSection.conjugations => l10n.referentielNewVerb,
      _ReferentielSection.declensions => l10n.referentielNewDeclension,
    };

    return Wrap(
      key: const ValueKey('referentiel-studio-toolbar'),
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.add, size: 16),
          label: Text(newLabel),
          onPressed: () {
            switch (effectiveSection) {
              case _ReferentielSection.lessons:
                context.push('/referentiel/studio/lesson');
              case _ReferentielSection.conjugations:
                context.push('/referentiel/studio/conjugation');
              case _ReferentielSection.declensions:
                context.push('/referentiel/studio/declension');
            }
          },
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.code, size: 16),
          label: Text(l10n.referentielJsonAndAi),
          onPressed: () => context.push('/referentiel/studio/import'),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilters(
    BuildContext context,
    _ReferentielSection effectiveSection,
    bool hasDeclensions,
  ) {
    final b = context.bauhaus;
    final layout = context.layout;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: InputDecoration(
                  isDense: true,
                  hintText: l10n.referentielFilterHint,
                  prefixIcon: const Icon(Icons.search, size: 18),
                ),
                onChanged: (v) =>
                    setState(() => _search = v.trim().toLowerCase()),
              ),
            ),
            if (effectiveSection != _ReferentielSection.lessons) ...[
              SizedBox(width: layout.gutter * 0.6),
              FilterChip(
                label: Text(l10n.referentielIrregularFilter),
                selected: _onlyIrregular,
                selectedColor: b.pastelRed,
                onSelected: (v) => setState(() => _onlyIrregular = v),
              ),
            ],
          ],
        ),
        if (effectiveSection == _ReferentielSection.declensions &&
            hasDeclensions) ...[
          const SizedBox(height: 8),
          Wrap(
            key: const ValueKey('referentiel-pos-filters'),
            spacing: 6,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: Text(l10n.referentielAllPos),
                selected: _posFilter == null,
                onSelected: (_) => setState(() => _posFilter = null),
              ),
              for (final pos in DeclensionPos.values)
                ChoiceChip(
                  label: Text(pos.code),
                  selected: _posFilter == pos,
                  onSelected: (on) =>
                      setState(() => _posFilter = on ? pos : null),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _subTabButton(
    BuildContext context, {
    required String label,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final layout = context.layout;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: layout.isCompactHeight ? 7 : 9,
            horizontal: 6,
          ),
          decoration: BoxDecoration(
            color: selected ? accent : b.cardSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: b.slate, width: selected ? 2.0 : 1.2),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: b.slate,
                      offset: const Offset(2, 2),
                      blurRadius: 0,
                    ),
                  ]
                : const [],
          ),
          child: Center(
            child: AdaptiveText.label(
              label,
              maxLines: 1,
              minFontSize: 8.5,
              maxFontSize: 12.0,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: t.labelSmall?.copyWith(
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: b.slate,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _buildDetailPane({
    required BuildContext context,
    required _ReferentielSection section,
    required bool isStudio,
    required GrammarLessonRecord? selectedLesson,
    required ConjugationRecord? selectedConj,
    required DeclensionRecord? selectedDecl,
    required bool isSinglePane,
  }) {
    switch (section) {
      case _ReferentielSection.lessons:
        if (selectedLesson == null) return null;
        return KeyedSubtree(
          key: ValueKey('referentiel-detail-pane-lesson-${selectedLesson.id}'),
          child: LessonDetailLoader(
            lessonId: selectedLesson.id,
            previewLesson: isStudio ? selectedLesson : null,
            loadingBuilder: (_) => Center(
              child: CircularProgressIndicator(color: context.bauhaus.slate),
            ),
            errorBuilder: (ctx, err) => Center(
              child: Padding(
                padding: EdgeInsets.all(context.layout.pageMargin),
                child: AdaptiveText.body(
                  AppLocalizations.of(ctx).referentielLoadError(err.toString()),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            builder: (ctx, lesson, lang, verbs, decls) {
              if (lesson == null || lang == null) {
                return Center(
                  child: AdaptiveText.body(
                    AppLocalizations.of(ctx).lessonNotFound,
                  ),
                );
              }
              return LessonDetailBody(
                lesson: lesson,
                lang: lang,
                verbs: verbs,
                decls: decls,
                isPreview: isStudio,
                showBackButton: isSinglePane,
                onBack: () => _clearSelection(_ReferentielSection.lessons),
                onEditInStudio: () =>
                    ctx.push('/referentiel/studio/lesson', extra: selectedLesson),
                onOpenFullScreen: () =>
                    ctx.push('/referentiel/lesson/${lesson.id}'),
                onPractice: () => ctx.push(
                  '/referentiel/lesson/${lesson.id}/practice',
                  extra: isStudio ? selectedLesson : null,
                ),
              );
            },
          ),
        );

      case _ReferentielSection.conjugations:
        if (selectedConj == null) return null;
        return KeyedSubtree(
          key: ValueKey('referentiel-detail-pane-conj-${selectedConj.id}'),
          child: ConjugationDetailLoader(
            conjugationId: selectedConj.id,
            loadingBuilder: (_) => Center(
              child: CircularProgressIndicator(color: context.bauhaus.slate),
            ),
            errorBuilder: (ctx, err) => Center(
              child: Padding(
                padding: EdgeInsets.all(context.layout.pageMargin),
                child: AdaptiveText.body(
                  AppLocalizations.of(ctx).referentielLoadError(err.toString()),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            builder: (ctx, conj, lang) {
              if (conj == null || lang == null) {
                return Center(
                  child: AdaptiveText.body(
                    AppLocalizations.of(ctx).conjugationNotFound,
                  ),
                );
              }
              return ConjugationDetailBody(
                conj: conj,
                lang: lang,
                showBackButton: isSinglePane,
                onBack: () =>
                    _clearSelection(_ReferentielSection.conjugations),
                onEditInStudio: () => ctx.push(
                  '/referentiel/studio/conjugation',
                  extra: conj,
                ),
                onOpenFullScreen: () =>
                    ctx.push('/referentiel/conjugation/${conj.id}'),
              );
            },
          ),
        );

      case _ReferentielSection.declensions:
        if (selectedDecl == null) return null;
        return KeyedSubtree(
          key: ValueKey('referentiel-detail-pane-decl-${selectedDecl.id}'),
          child: DeclensionDetailLoader(
            declensionId: selectedDecl.id,
            loadingBuilder: (_) => Center(
              child: CircularProgressIndicator(color: context.bauhaus.slate),
            ),
            errorBuilder: (ctx, err) => Center(
              child: Padding(
                padding: EdgeInsets.all(context.layout.pageMargin),
                child: AdaptiveText.body(
                  AppLocalizations.of(ctx).referentielLoadError(err.toString()),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            builder: (ctx, decl, lang) {
              if (decl == null || lang == null) {
                return Center(
                  child: AdaptiveText.body(
                    AppLocalizations.of(ctx).declensionNotFound,
                  ),
                );
              }
              return DeclensionDetailBody(
                decl: decl,
                lang: lang,
                showBackButton: isSinglePane,
                onBack: () =>
                    _clearSelection(_ReferentielSection.declensions),
                onEditInStudio: () => ctx.push(
                  '/referentiel/studio/declension',
                  extra: decl,
                ),
                onOpenFullScreen: () =>
                    ctx.push('/referentiel/declension/${decl.id}'),
              );
            },
          ),
        );
    }
  }

  List<Widget> _buildLessonsSlivers({
    required BuildContext context,
    required AsyncValue<List<GrammarLessonRecord>> lessonsAsync,
    required Map<int, LessonProgressRecord> progressMap,
    required bool isStudio,
    required bool isTwoPane,
  }) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    return lessonsAsync.when(
      loading: () => [
        SliverFillRemaining(
          child: Center(child: CircularProgressIndicator(color: b.slate)),
        ),
      ],
      error: (e, _) => [
        SliverFillRemaining(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(layout.pageMargin),
              child: ReadableMeasureBox(
                child: AdaptiveText.body(
                  l10n.referentielLoadError(e.toString()),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ],
      data: (lessons) {
        final filtered = lessons.where((l) {
          if (_search.isEmpty) return true;
          return l.titleText().toLowerCase().contains(_search) ||
              l.slug.toLowerCase().contains(_search);
        }).toList();

        if (filtered.isEmpty) {
          return [
            SliverFillRemaining(
              child: _LessonsEmptyState(isStudio: isStudio),
            ),
          ];
        }

        return [
          SliverPadding(
            padding: EdgeInsets.only(bottom: layout.pageMargin),
            sliver: SliverList.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final lesson = filtered[index];
                final prog = progressMap[lesson.id];
                return _cardItem(
                  context,
                  title: lesson.titleText(),
                  subtitle: l10n.referentielLessonSubtitle(
                    lesson.level,
                    lesson.order,
                    lesson.blocks.length,
                    lesson.exercises.length,
                  ),
                  isSelected: isTwoPane && _selectedLessonId == lesson.id,
                  badges: [
                    if (prog != null)
                      _miniBadge(
                        context,
                        '${(prog.score * 100).round()}%',
                        b.pastelMint,
                      ),
                    if (!lesson.isPublished)
                      _miniBadge(context, l10n.referentielDraft, b.pastelRed),
                  ],
                  onTap: () {
                    if (isTwoPane) {
                      setState(() => _selectedLessonId = lesson.id);
                    } else if (isStudio) {
                      context.push('/referentiel/studio/lesson', extra: lesson);
                    } else {
                      context.push('/referentiel/lesson/${lesson.id}');
                    }
                  },
                );
              },
            ),
          ),
        ];
      },
    );
  }

  List<Widget> _buildConjugationsSlivers({
    required BuildContext context,
    required AsyncValue<List<ConjugationRecord>> conjAsync,
    required bool isStudio,
    required bool isTwoPane,
  }) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    return conjAsync.when(
      loading: () => [
        SliverFillRemaining(
          child: Center(child: CircularProgressIndicator(color: b.slate)),
        ),
      ],
      error: (e, _) => [
        SliverFillRemaining(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(layout.pageMargin),
              child: ReadableMeasureBox(
                child: AdaptiveText.body(
                  l10n.referentielLoadError(e.toString()),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ],
      data: (list) {
        final filtered = list.where((c) {
          if (_onlyIrregular && !c.isIrregular) return false;
          if (_search.isEmpty) return true;
          return c.lemma.toLowerCase().contains(_search);
        }).toList();

        if (filtered.isEmpty) {
          return [
            SliverFillRemaining(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(layout.pageMargin),
                  child: ReadableMeasureBox(
                    child: AdaptiveText.body(
                      l10n.referentielNoConjugations,
                      textAlign: TextAlign.center,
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
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final c = filtered[index];
                final subtitleParts = <String>[
                  if (c.group != null) c.group!,
                  if (c.auxiliaries.isNotEmpty)
                    l10n.referentielAuxiliaries(c.auxiliaries.join('/')),
                  l10n.referentielFormCount(c.forms.length),
                ];
                return _cardItem(
                  context,
                  title: c.lemma,
                  subtitle: subtitleParts.join(' · '),
                  isSelected: isTwoPane && _selectedConjugationId == c.id,
                  badges: [
                    if (c.isIrregular)
                      _miniBadge(
                        context,
                        l10n.referentielIrregularBadge,
                        b.pastelRed.withValues(alpha: 0.4),
                      ),
                    if (c.isDefective)
                      _miniBadge(
                        context,
                        l10n.referentielDefectiveBadge,
                        b.pastelYellow,
                      ),
                    if (c.isPronominal)
                      _miniBadge(
                        context,
                        l10n.referentielPronominalBadge,
                        b.pastelMint.withValues(alpha: 0.4),
                      ),
                    if (c.hasNeedsReview)
                      _miniBadge(
                        context,
                        l10n.referentielNeedsReviewBadge,
                        b.pastelRed,
                      ),
                    if (!c.isPublished)
                      _miniBadge(context, l10n.referentielDraft, b.chalk),
                  ],
                  onTap: () {
                    if (isTwoPane) {
                      setState(() => _selectedConjugationId = c.id);
                    } else if (isStudio) {
                      context.push('/referentiel/studio/conjugation', extra: c);
                    } else {
                      context.push('/referentiel/conjugation/${c.id}');
                    }
                  },
                );
              },
            ),
          ),
        ];
      },
    );
  }

  List<Widget> _buildDeclensionsSlivers({
    required BuildContext context,
    required AsyncValue<List<DeclensionRecord>> declAsync,
    required bool isStudio,
    required bool isTwoPane,
  }) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    return declAsync.when(
      loading: () => [
        SliverFillRemaining(
          child: Center(child: CircularProgressIndicator(color: b.slate)),
        ),
      ],
      error: (e, _) => [
        SliverFillRemaining(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(layout.pageMargin),
              child: ReadableMeasureBox(
                child: AdaptiveText.body(
                  l10n.referentielLoadError(e.toString()),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ],
      data: (list) {
        final filtered = list.where((d) {
          if (_onlyIrregular && !d.isIrregular) return false;
          if (_posFilter != null && d.pos != _posFilter) return false;
          if (_search.isEmpty) return true;
          return d.lemma.toLowerCase().contains(_search);
        }).toList();

        if (filtered.isEmpty) {
          return [
            SliverFillRemaining(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(layout.pageMargin),
                  child: ReadableMeasureBox(
                    child: AdaptiveText.body(
                      l10n.referentielNoDeclensions,
                      textAlign: TextAlign.center,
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
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final d = filtered[index];
                final subtitleParts = <String>[
                  d.pos.code,
                  if (d.gender != null) d.gender!,
                  if (d.declensionClass != null) d.declensionClass!,
                  l10n.referentielFormCount(d.forms.length),
                ];
                return _cardItem(
                  context,
                  title: d.lemma,
                  subtitle: subtitleParts.join(' · '),
                  isSelected: isTwoPane && _selectedDeclensionId == d.id,
                  badges: [
                    _miniBadge(
                      context,
                      d.pos.code,
                      b.pastelBlue.withValues(alpha: 0.3),
                    ),
                    if (d.isIrregular)
                      _miniBadge(
                        context,
                        l10n.referentielIrregularBadge,
                        b.pastelRed.withValues(alpha: 0.4),
                      ),
                    if (d.isInvariable)
                      _miniBadge(
                        context,
                        l10n.referentielInvariableBadge,
                        b.pastelMint.withValues(alpha: 0.4),
                      ),
                    if (d.hasNeedsReview)
                      _miniBadge(
                        context,
                        l10n.referentielNeedsReviewBadge,
                        b.pastelRed,
                      ),
                    if (!d.isPublished)
                      _miniBadge(context, l10n.referentielDraft, b.chalk),
                  ],
                  onTap: () {
                    if (isTwoPane) {
                      setState(() => _selectedDeclensionId = d.id);
                    } else if (isStudio) {
                      context.push('/referentiel/studio/declension', extra: d);
                    } else {
                      context.push('/referentiel/declension/${d.id}');
                    }
                  },
                );
              },
            ),
          ),
        ];
      },
    );
  }

  Widget _cardItem(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<Widget> badges,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isSelected
            ? b.pastelYellow.withValues(alpha: 0.32)
            : b.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.slate, width: isSelected ? 2.0 : 1.5),
        boxShadow: [
          BoxShadow(
            color: b.slate,
            offset: Offset(isSelected ? 3 : 2, isSelected ? 3 : 2),
            blurRadius: 0,
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AdaptiveText.title(
                      title,
                      style: t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: b.slate,
                      ),
                    ),
                    const SizedBox(height: 3),
                    AdaptiveText.body(
                      subtitle,
                      style: t.bodySmall?.copyWith(
                        color: b.slate.withValues(alpha: 0.72),
                      ),
                    ),
                    if (badges.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 4, children: badges),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: b.slate),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniBadge(BuildContext context, String label, Color bg) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: b.slate, width: 1),
      ),
      child: AdaptiveText.label(
        label,
        maxLines: 1,
        minFontSize: 8.5,
        maxFontSize: 11.0,
        style: t.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: b.slate,
        ),
      ),
    );
  }
}

class _LessonsEmptyState extends ConsumerWidget {
  final bool isStudio;

  const _LessonsEmptyState({required this.isStudio});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    final title = isStudio
        ? l10n.referentielEmptyLessonsStudio
        : l10n.referentielEmptyLessonsLearner(
            learningLanguageName(l10n, ref.watch(learnedLanguageProvider).code),
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight = constraints.hasBoundedHeight
            ? (constraints.maxHeight - layout.pageMargin * 2)
                .clamp(0.0, double.infinity)
            : 0.0;
        return SingleChildScrollView(
          padding: EdgeInsets.all(layout.pageMargin),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Center(
              child: ReadableMeasureBox(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: b.pastelYellow,
                        shape: BoxShape.circle,
                        border: Border.all(color: b.slate, width: 2),
                      ),
                      child: Icon(
                        Icons.menu_book_outlined,
                        color: b.slate,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AdaptiveText.title(
                      title,
                      textAlign: TextAlign.center,
                      style: t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: b.slate,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AdaptiveText.body(
                      l10n.referentielEmptyLessonsBody,
                      textAlign: TextAlign.center,
                      style: t.bodyMedium?.copyWith(
                        color: b.slate.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      icon: const Icon(Icons.code, size: 16),
                      label: Text(l10n.referentielEmptyOpenStudio),
                      onPressed: () =>
                          context.push('/referentiel/studio/import'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
