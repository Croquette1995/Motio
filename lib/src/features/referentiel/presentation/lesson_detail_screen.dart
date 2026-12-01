import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../application/pronoun_renderer.dart';
import '../domain/conjugation.dart';
import '../domain/declension.dart';
import '../domain/grammar_lesson.dart';
import '../domain/grammar_profile.dart';
import 'grammar_type_l10n.dart';

typedef _LessonBundleData = (
  GrammarLessonRecord?,
  LanguageRecord?,
  List<ConjugationRecord>,
  List<DeclensionRecord>,
);

class LessonDetailScreen extends ConsumerWidget {
  final int lessonId;
  final GrammarLessonRecord? previewLesson;

  const LessonDetailScreen({
    super.key,
    required this.lessonId,
    this.previewLesson,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final isPreview = previewLesson != null;

    return LessonDetailLoader(
      lessonId: lessonId,
      previewLesson: previewLesson,
      builder: (context, lesson, lang, verbs, decls) {
        if (lesson == null || lang == null) {
          return Scaffold(
            appBar: AppBar(
              toolbarHeight: layout.isCompactHeight ? 48.0 : null,
              title: AdaptiveText.title(
                l10n.lessonTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            body: Center(
              child: AdaptivePageContainer(
                child: ReadableMeasureBox(
                  child: AdaptiveText.body(
                    l10n.lessonNotFound,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }

        final canPractice =
            lesson.exercises.isNotEmpty || verbs.isNotEmpty || decls.isNotEmpty;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: layout.isCompactHeight ? 48.0 : null,
            title: AdaptiveText.title(
              isPreview
                  ? l10n.lessonStudentPreview
                  : l10n.lessonLevelTitle(lesson.level),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
            actions: [
              if (!isPreview)
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: l10n.lessonEditInStudio,
                  onPressed: () =>
                      context.push('/referentiel/studio/lesson', extra: lesson),
                ),
            ],
          ),
          body: LessonDetailBody(
            lesson: lesson,
            lang: lang,
            verbs: verbs,
            decls: decls,
            isPreview: isPreview,
          ),
          bottomNavigationBar: canPractice
              ? SafeArea(
                  top: false,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      0,
                      layout.isCompactHeight ? 8 : 10,
                      0,
                      layout.isCompactHeight ? 8 : 12,
                    ),
                    decoration: BoxDecoration(
                      color: b.cardSurface,
                      border: Border(
                        top: BorderSide(color: b.slate, width: 1.5),
                      ),
                    ),
                    child: AdaptivePageContainer(
                      child: ReadableMeasureBox(
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: AdaptiveText.label(
                              l10n.lessonPractice,
                              maxLines: 1,
                              minFontSize: 11,
                              maxFontSize: 14,
                              style: TextStyle(
                                color: b.cardSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () {
                              context.push(
                                '/referentiel/lesson/${lesson.id}/practice',
                                extra: isPreview ? lesson : null,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }
}

class LessonDetailLoader extends ConsumerStatefulWidget {
  const LessonDetailLoader({
    super.key,
    required this.lessonId,
    this.previewLesson,
    required this.builder,
    this.loadingBuilder,
    this.errorBuilder,
  });

  final int lessonId;
  final GrammarLessonRecord? previewLesson;
  final Widget Function(
    BuildContext context,
    GrammarLessonRecord? lesson,
    LanguageRecord? lang,
    List<ConjugationRecord> verbs,
    List<DeclensionRecord> decls,
  ) builder;
  final WidgetBuilder? loadingBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  @override
  ConsumerState<LessonDetailLoader> createState() => _LessonDetailLoaderState();
}

class _LessonDetailLoaderState extends ConsumerState<LessonDetailLoader> {
  late Future<_LessonBundleData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant LessonDetailLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lessonId != widget.lessonId ||
        oldWidget.previewLesson != widget.previewLesson) {
      _future = _load();
    }
  }

  Future<_LessonBundleData> _load() async {
    final repo = ref.read(referentielRepositoryProvider);
    final lesson =
        widget.previewLesson ?? await repo.getLessonById(widget.lessonId);
    if (lesson == null) {
      return (null, null, <ConjugationRecord>[], <DeclensionRecord>[]);
    }
    final lang = await repo.getLanguageById(lesson.langId);
    final verbs = <ConjugationRecord>[];
    for (final id in lesson.linkedVerbIds) {
      final v = await repo.getConjugationById(id);
      if (v != null) verbs.add(v);
    }
    final decls = <DeclensionRecord>[];
    for (final id in lesson.linkedDeclensionIds) {
      final d = await repo.getDeclensionById(id);
      if (d != null) decls.add(d);
    }
    return (lesson, lang, verbs, decls);
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);

    return FutureBuilder<_LessonBundleData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          if (widget.errorBuilder != null) {
            return widget.errorBuilder!(context, snapshot.error!);
          }
          return Scaffold(
            appBar: AppBar(title: AdaptiveText.title(l10n.lessonTitle)),
            body: Center(
              child: AdaptivePageContainer(
                child: ReadableMeasureBox(
                  child: AdaptiveText.body(
                    l10n.referentielLoadError(snapshot.error.toString()),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          if (widget.loadingBuilder != null) {
            return widget.loadingBuilder!(context);
          }
          return Scaffold(
            appBar: AppBar(title: AdaptiveText.title(l10n.lessonTitle)),
            body: Center(child: CircularProgressIndicator(color: b.slate)),
          );
        }

        final (lesson, lang, verbs, decls) = snapshot.data!;
        return widget.builder(context, lesson, lang, verbs, decls);
      },
    );
  }
}

/// Contenu réutilisable d'une fiche leçon, partagé entre [LessonDetailScreen]
/// et le panneau de détail intégré de `ReferentielScreen`.
class LessonDetailBody extends StatelessWidget {
  const LessonDetailBody({
    super.key,
    required this.lesson,
    required this.lang,
    required this.verbs,
    required this.decls,
    this.isPreview = false,
    this.showBackButton = false,
    this.onBack,
    this.onOpenFullScreen,
    this.onEditInStudio,
    this.onPractice,
  });

  final GrammarLessonRecord lesson;
  final LanguageRecord lang;
  final List<ConjugationRecord> verbs;
  final List<DeclensionRecord> decls;
  final bool isPreview;
  final bool showBackButton;
  final VoidCallback? onBack;
  final VoidCallback? onOpenFullScreen;
  final VoidCallback? onEditInStudio;
  final VoidCallback? onPractice;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final profile = lang.grammarProfile;
    final canPractice =
        onPractice != null &&
        (lesson.exercises.isNotEmpty || verbs.isNotEmpty || decls.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showBackButton || onOpenFullScreen != null || onEditInStudio != null)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: layout.gutter,
              vertical: layout.isCompactHeight ? 6 : 8,
            ),
            decoration: BoxDecoration(
              color: b.chalk,
              border: Border(bottom: BorderSide(color: b.lineGrey, width: 1.2)),
            ),
            child: Row(
              children: [
                if (showBackButton && onBack != null) ...[
                  IconButton(
                    key: const ValueKey('referentiel-detail-back'),
                    icon: Icon(Icons.arrow_back, color: b.slate),
                    tooltip: l10n.commonBack,
                    onPressed: onBack,
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: AdaptiveText.title(
                    l10n.lessonLevelTitle(lesson.level),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: b.slate,
                    ),
                  ),
                ),
                if (onEditInStudio != null)
                  IconButton(
                    icon: Icon(Icons.edit_outlined, color: b.slate),
                    tooltip: l10n.lessonEditInStudio,
                    onPressed: onEditInStudio,
                  ),
                if (onOpenFullScreen != null)
                  IconButton(
                    icon: Icon(Icons.open_in_full, color: b.slate),
                    tooltip: l10n.referentielOpenFullScreen,
                    onPressed: onOpenFullScreen,
                  ),
              ],
            ),
          ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.symmetric(vertical: layout.gutter),
            children: [
              AdaptivePageContainer(
                child: ReadableMeasureBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: EdgeInsets.all(layout.isCompactWidth ? 16 : 18),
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
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _pill(
                                  context,
                                  lang.code.toUpperCase(),
                                  b.pastelYellow,
                                ),
                                _pill(
                                  context,
                                  lesson.level,
                                  b.pastelBlue.withValues(alpha: 0.35),
                                ),
                                if (isPreview)
                                  _pill(
                                    context,
                                    l10n.lessonPreviewBadge,
                                    b.pastelMint,
                                  ),
                                if (!lesson.isPublished)
                                  _pill(
                                    context,
                                    l10n.referentielDraft,
                                    b.pastelRed.withValues(alpha: 0.4),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            AdaptiveText.headline(
                              lesson.titleText(),
                              style: t.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: b.slate,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: layout.gutter),
                      ...lesson.blocks.map(
                        (block) => _buildBlockCard(context, block),
                      ),
                      if (verbs.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        AdaptiveText.label(
                          l10n.lessonLinkedConjugations,
                          maxLines: 2,
                          style: t.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: b.slate,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...verbs.map(
                          (v) => _buildLinkedVerbTable(
                            context,
                            v,
                            lesson.targetTenses,
                            profile,
                          ),
                        ),
                      ],
                      if (decls.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        AdaptiveText.label(
                          l10n.lessonLinkedDeclensions,
                          maxLines: 2,
                          style: t.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: b.slate,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...decls.map(
                          (d) => _buildLinkedDeclTable(
                            context,
                            d,
                            lesson.targetCases,
                            profile,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (canPractice)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: layout.pageMargin,
              vertical: layout.isCompactHeight ? 8 : 10,
            ),
            decoration: BoxDecoration(
              color: b.cardSurface,
              border: Border(top: BorderSide(color: b.slate, width: 1.5)),
            ),
            child: ReadableMeasureBox(
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: AdaptiveText.label(
                    l10n.lessonPractice,
                    maxLines: 1,
                    minFontSize: 11,
                    maxFontSize: 14,
                    style: TextStyle(
                      color: b.cardSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: onPractice,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBlockCard(BuildContext context, LessonBlock block) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final bg = switch (block.type) {
      LessonBlockType.exception => b.pastelRed.withValues(alpha: 0.16),
      LessonBlockType.tip => b.pastelYellow.withValues(alpha: 0.2),
      LessonBlockType.rule => b.cardSurface,
      LessonBlockType.table => b.cardSurface,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.slate, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _pill(
                context,
                lessonBlockTypeLabel(l10n, block.type).toUpperCase(),
                block.type == LessonBlockType.exception
                    ? b.pastelRed
                    : b.pastelBlue.withValues(alpha: 0.3),
              ),
              AdaptiveText.title(
                block.titleText(),
                style: t.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: b.slate,
                ),
              ),
            ],
          ),
          if (block.type != LessonBlockType.table &&
              block.contentText().isNotEmpty) ...[
            const SizedBox(height: 10),
            AdaptiveText.body(
              block.contentText(),
              style: t.bodyMedium?.copyWith(height: 1.45, color: b.slate),
            ),
          ],
          if (block.examples.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...block.examples.map(
              (ex) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: b.cardSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: b.lineGrey, width: 1.2),
                ),
                child: _highlightedExample(context, ex),
              ),
            ),
          ],
          if (block.type == LessonBlockType.table &&
              block.headers.isNotEmpty) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Table(
                defaultColumnWidth: const IntrinsicColumnWidth(),
                border: TableBorder.all(color: b.slate, width: 1.2),
                children: [
                  TableRow(
                    decoration: BoxDecoration(
                      color: b.pastelYellow.withValues(alpha: 0.4),
                    ),
                    children: block.headers
                        .map(
                          (h) => Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            child: Text(
                              h,
                              style: t.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: b.slate,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  ...block.rows.map(
                    (row) => TableRow(
                      children: row
                          .map(
                            (cell) => Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: Text(
                                cell,
                                style: t.bodySmall?.copyWith(color: b.slate),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _highlightedExample(BuildContext context, LessonExample ex) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final baseStyle = t.bodyMedium?.copyWith(color: b.slate);
    final hl = ex.highlight;
    if (hl == null || hl.isEmpty || !ex.sentence.contains(hl)) {
      return AdaptiveText.body(ex.sentence, style: baseStyle);
    }
    final idx = ex.sentence.indexOf(hl);
    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: ex.sentence.substring(0, idx)),
          TextSpan(
            text: hl,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              backgroundColor: b.pastelYellow.withValues(alpha: 0.65),
            ),
          ),
          TextSpan(text: ex.sentence.substring(idx + hl.length)),
        ],
      ),
    );
  }

  Widget _buildLinkedVerbTable(
    BuildContext context,
    ConjugationRecord verb,
    List<TargetTense> targetTenses,
    GrammarProfile profile,
  ) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final filtered = verb.forms.where((f) {
      if (targetTenses.isEmpty) return true;
      return targetTenses.any((t) => t.mood == f.mood && t.tense == f.tense);
    }).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: b.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.slate, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => context.push('/referentiel/conjugation/${verb.id}'),
            child: Row(
              children: [
                Expanded(
                  child: AdaptiveText.title(
                    verb.lemma,
                    style: t.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: b.slate,
                    ),
                  ),
                ),
                Icon(Icons.open_in_new, size: 16, color: b.slate),
              ],
            ),
          ),
          const Divider(),
          ...filtered.map(
            (f) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: AdaptiveText.body(
                '${f.mood} ${f.tense} : ${PronounRenderer.renderSubjectWithForm(f, profile)}',
                style: t.bodySmall?.copyWith(color: b.slate),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkedDeclTable(
    BuildContext context,
    DeclensionRecord decl,
    List<String> targetCases,
    GrammarProfile profile,
  ) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final filtered = decl.forms.where((f) {
      if (targetCases.isEmpty) return true;
      return f.caseCode != null && targetCases.contains(f.caseCode);
    }).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: b.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.slate, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => context.push('/referentiel/declension/${decl.id}'),
            child: Row(
              children: [
                Expanded(
                  child: AdaptiveText.title(
                    '${decl.lemma} (${decl.pos.code})',
                    style: t.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: b.slate,
                    ),
                  ),
                ),
                Icon(Icons.open_in_new, size: 16, color: b.slate),
              ],
            ),
          ),
          const Divider(),
          ...filtered.take(12).map((f) {
            final label = [
              if (f.caseCode != null) profile.caseLabel(f.caseCode!),
              if (f.number != null) f.number!,
              if (f.gender != null) f.gender!,
            ].join(' · ');
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: AdaptiveText.body(
                      label,
                      style: t.bodySmall?.copyWith(
                        color: b.slate.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: AdaptiveText.body(
                      f.form,
                      textAlign: TextAlign.end,
                      style: t.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: b.slate,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _pill(BuildContext context, String text, Color bg) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: b.slate, width: 1),
      ),
      child: AdaptiveText.label(
        text,
        maxLines: 1,
        minFontSize: 9,
        maxFontSize: 11.5,
        style: t.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: b.slate,
        ),
      ),
    );
  }
}
