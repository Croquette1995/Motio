import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../settings/application/learned_language_controller.dart';
import '../../settings/presentation/cefr_l10n.dart';
import '../application/referentiel_controllers.dart';
import '../domain/declension.dart';
import '../domain/grammar_profile.dart';
import '../../../../l10n/generated/app_localizations.dart';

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

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final langsAsync = ref.watch(referentielLanguagesProvider);
    final activeLangAsync = ref.watch(activeLanguageRecordProvider);
    final isStudio = ref.watch(referentielStudioModeProvider);
    final l10n = AppLocalizations.of(context);

    final activeLang = activeLangAsync.valueOrNull;
    final hasDeclensions = activeLang?.grammarProfile.hasDeclensions ?? false;
    final hasVerbParadigms = activeLang?.grammarProfile.hasVerbParadigms ?? true;
    var effectiveSection = _section;
    if (!hasDeclensions && effectiveSection == _ReferentielSection.declensions) {
      effectiveSection = _ReferentielSection.lessons;
    }
    if (!hasVerbParadigms && effectiveSection == _ReferentielSection.conjugations) {
      effectiveSection = _ReferentielSection.lessons;
    }

    return Scaffold(
      appBar: AppBar(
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
            Text(
              l10n.referentielTitle,
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5, fontSize: 16),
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
              label: Text(isStudio ? l10n.referentielStudioMode : l10n.referentielLearnerMode),
              selected: isStudio,
              selectedColor: b.pastelYellow,
              onSelected: (v) =>
                  ref.read(referentielStudioModeProvider.notifier).setEnabled(v),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: b.cardSurface,
              border: Border(bottom: BorderSide(color: b.slate, width: 1.5)),
            ),
            child: !isStudio
                ? Text(
                    l10n.referentielLearnedLanguageBanner(
                      learningLanguageName(
                          l10n, ref.watch(learnedLanguageProvider).code),
                    ),
                    style: TextStyle(
                      fontSize: 12,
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
                          final studioLang =
                              ref.watch(studioReferentielLangProvider);
                          final selected = studioLang == lang.code;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(
                                  '${lang.code.toUpperCase()} · ${lang.displayName()}'),
                              selected: selected,
                              selectedColor: b.pastelBlue,
                              onSelected: (_) {
                                ref
                                    .read(studioReferentielLangProvider.notifier)
                                    .select(lang.code);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
          ),

          // Sub-tabs (Leçons / Conjugaisons / Déclinaisons si has_declensions)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                _subTabButton(
                  context,
                  label: l10n.referentielLessonsTab,
                  selected: effectiveSection == _ReferentielSection.lessons,
                  accent: b.pastelYellow,
                  onTap: () => setState(() => _section = _ReferentielSection.lessons),
                ),
                const SizedBox(width: 8),
                if (hasVerbParadigms) ...[
                  _subTabButton(
                    context,
                    label: l10n.referentielConjugationsTab,
                    selected: effectiveSection == _ReferentielSection.conjugations,
                    accent: b.pastelBlue,
                    onTap: () => setState(() => _section = _ReferentielSection.conjugations),
                  ),
                  const SizedBox(width: 8),
                ],
                if (hasDeclensions) ...[
                  _subTabButton(
                    context,
                    label: l10n.referentielDeclensionsTab,
                    selected: effectiveSection == _ReferentielSection.declensions,
                    accent: b.pastelMint,
                    onTap: () => setState(() => _section = _ReferentielSection.declensions),
                  ),
                ],
              ],
            ),
          ),

          // Studio quick toolbar
          if (isStudio)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.add, size: 16),
                      label: Text(
                        switch (effectiveSection) {
                          _ReferentielSection.lessons => l10n.referentielNewLesson,
                          _ReferentielSection.conjugations => l10n.referentielNewVerb,
                          _ReferentielSection.declensions =>
                              l10n.referentielNewDeclension,
                        },
                        style: const TextStyle(fontSize: 11),
                      ),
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
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.code, size: 16),
                    label: Text(l10n.referentielJsonAndAi,
                        style: const TextStyle(fontSize: 11)),
                    onPressed: () => context.push('/referentiel/studio/import'),
                  ),
                ],
              ),
            ),

          // Search + filters
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: l10n.referentielFilterHint,
                      prefixIcon: const Icon(Icons.search, size: 18),
                    ),
                    onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                  ),
                ),
                if (effectiveSection != _ReferentielSection.lessons) ...[
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(l10n.referentielIrregularFilter),
                    selected: _onlyIrregular,
                    selectedColor: b.pastelRed,
                    onSelected: (v) => setState(() => _onlyIrregular = v),
                  ),
                ],
              ],
            ),
          ),

          if (effectiveSection == _ReferentielSection.declensions && hasDeclensions)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text(l10n.referentielAllPos),
                    selected: _posFilter == null,
                    onSelected: (_) => setState(() => _posFilter = null),
                  ),
                  const SizedBox(width: 6),
                  for (final pos in DeclensionPos.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(pos.code),
                        selected: _posFilter == pos,
                        onSelected: (on) => setState(() => _posFilter = on ? pos : null),
                      ),
                    ),
                ],
              ),
            ),

          Expanded(
            child: switch (effectiveSection) {
              _ReferentielSection.lessons => _buildLessonsList(context, isStudio),
              _ReferentielSection.conjugations => _buildConjugationsList(context, activeLang, isStudio),
              _ReferentielSection.declensions => _buildDeclensionsList(context, isStudio),
            },
          ),
        ],
      ),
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
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? accent : b.cardSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: b.slate, width: selected ? 2.0 : 1.2),
            boxShadow: selected
                ? [BoxShadow(color: b.slate, offset: const Offset(2, 2), blurRadius: 0)]
                : const [],
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: b.slate,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLessonsList(BuildContext context, bool isStudio) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);
    final lessonsAsync = ref.watch(referentielLessonsProvider);
    final progressMap = ref.watch(lessonProgressMapProvider).valueOrNull ?? const {};

    return lessonsAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: b.slate)),
      error: (e, _) => Center(child: Text(l10n.referentielLoadError(e.toString()))),
      data: (lessons) {
        final filtered = lessons.where((l) {
          if (_search.isEmpty) return true;
          return l.titleText().toLowerCase().contains(_search) ||
              l.slug.toLowerCase().contains(_search);
        }).toList();

        if (filtered.isEmpty) {
          return _LessonsEmptyState(isStudio: isStudio);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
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
              badges: [
                if (prog != null)
                  _miniBadge(context, '${(prog.score * 100).round()}%', b.pastelMint),
                if (!lesson.isPublished)
                  _miniBadge(context, l10n.referentielDraft, b.pastelRed),
              ],
              onTap: () {
                if (isStudio) {
                  context.push('/referentiel/studio/lesson', extra: lesson);
                } else {
                  context.push('/referentiel/lesson/${lesson.id}');
                }
              },
            );
          },
        );
      },
    );
  }

  Widget _buildConjugationsList(
    BuildContext context,
    LanguageRecord? lang,
    bool isStudio,
  ) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);
    final conjAsync = ref.watch(referentielConjugationsProvider);

    return conjAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: b.slate)),
      error: (e, _) => Center(child: Text(l10n.referentielLoadError(e.toString()))),
      data: (list) {
        final filtered = list.where((c) {
          if (_onlyIrregular && !c.isIrregular) return false;
          if (_search.isEmpty) return true;
          return c.lemma.toLowerCase().contains(_search);
        }).toList();

        if (filtered.isEmpty) {
          return Center(
              child: Text(l10n.referentielNoConjugations));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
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
              badges: [
                if (c.isIrregular)
                  _miniBadge(
                      context, l10n.referentielIrregularBadge,
                      b.pastelRed.withValues(alpha: 0.4)),
                if (c.isDefective)
                  _miniBadge(context, l10n.referentielDefectiveBadge, b.pastelYellow),
                if (c.isPronominal)
                  _miniBadge(
                      context, l10n.referentielPronominalBadge,
                      b.pastelMint.withValues(alpha: 0.4)),
                if (c.hasNeedsReview)
                  _miniBadge(context, l10n.referentielNeedsReviewBadge, b.pastelRed),
                if (!c.isPublished)
                  _miniBadge(context, l10n.referentielDraft, b.chalk),
              ],
              onTap: () {
                if (isStudio) {
                  context.push('/referentiel/studio/conjugation', extra: c);
                } else {
                  context.push('/referentiel/conjugation/${c.id}');
                }
              },
            );
          },
        );
      },
    );
  }

  Widget _buildDeclensionsList(BuildContext context, bool isStudio) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);
    final declAsync = ref.watch(referentielDeclensionsProvider);

    return declAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: b.slate)),
      error: (e, _) => Center(child: Text(l10n.referentielLoadError(e.toString()))),
      data: (list) {
        final filtered = list.where((d) {
          if (_onlyIrregular && !d.isIrregular) return false;
          if (_posFilter != null && d.pos != _posFilter) return false;
          if (_search.isEmpty) return true;
          return d.lemma.toLowerCase().contains(_search);
        }).toList();

        if (filtered.isEmpty) {
          return Center(
              child: Text(l10n.referentielNoDeclensions));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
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
              badges: [
                _miniBadge(context, d.pos.code, b.pastelBlue.withValues(alpha: 0.3)),
                if (d.isIrregular)
                  _miniBadge(
                      context, l10n.referentielIrregularBadge,
                      b.pastelRed.withValues(alpha: 0.4)),
                if (d.isInvariable)
                  _miniBadge(
                      context, l10n.referentielInvariableBadge,
                      b.pastelMint.withValues(alpha: 0.4)),
                if (d.hasNeedsReview)
                  _miniBadge(context, l10n.referentielNeedsReviewBadge, b.pastelRed),
                if (!d.isPublished)
                  _miniBadge(context, l10n.referentielDraft, b.chalk),
              ],
              onTap: () {
                if (isStudio) {
                  context.push('/referentiel/studio/declension', extra: d);
                } else {
                  context.push('/referentiel/declension/${d.id}');
                }
              },
            );
          },
        );
      },
    );
  }

  Widget _cardItem(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<Widget> badges,
    required VoidCallback onTap,
  }) {
    final b = context.bauhaus;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: b.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.slate, width: 1.5),
        boxShadow: [BoxShadow(color: b.slate, offset: const Offset(2, 2), blurRadius: 0)],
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
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: b.slate.withValues(alpha: 0.7)),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: b.slate, width: 1),
      ),
      child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
    );
  }
}

class _LessonsEmptyState extends ConsumerWidget {
  final bool isStudio;

  const _LessonsEmptyState({required this.isStudio});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);

    final title = isStudio
        ? l10n.referentielEmptyLessonsStudio
        : l10n.referentielEmptyLessonsLearner(
            learningLanguageName(l10n, ref.watch(learnedLanguageProvider).code),
          );

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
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
              child: Icon(Icons.menu_book_outlined, color: b.slate, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.referentielEmptyLessonsBody,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: b.slate.withValues(alpha: 0.8)),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.code, size: 16),
              label: Text(l10n.referentielEmptyOpenStudio),
              onPressed: () => context.push('/referentiel/studio/import'),
            ),
          ],
        ),
      ),
    );
  }
}
