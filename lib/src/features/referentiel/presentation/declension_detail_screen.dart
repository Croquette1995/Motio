import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../vocabulary/presentation/vocabulary_controller.dart';
import '../domain/declension.dart';
import '../domain/grammar_profile.dart';

typedef _DeclensionBundleData = (DeclensionRecord?, LanguageRecord?);

class DeclensionDetailScreen extends ConsumerWidget {
  final int declensionId;

  const DeclensionDetailScreen({super.key, required this.declensionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;

    return DeclensionDetailLoader(
      declensionId: declensionId,
      builder: (context, decl, lang) {
        if (decl == null || lang == null) {
          return Scaffold(
            appBar: AppBar(
              toolbarHeight: layout.isCompactHeight ? 48.0 : null,
              title: AdaptiveText.title(
                l10n.declensionTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            body: Center(
              child: AdaptivePageContainer(
                child: ReadableMeasureBox(
                  child: AdaptiveText.body(
                    l10n.declensionNotFound,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: layout.isCompactHeight ? 48.0 : null,
            title: AdaptiveText.title(
              '${decl.lemma} (${decl.pos.code})',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: l10n.lessonEditInStudio,
                onPressed: () => context.push(
                  '/referentiel/studio/declension',
                  extra: decl,
                ),
              ),
            ],
          ),
          body: DeclensionDetailBody(decl: decl, lang: lang),
        );
      },
    );
  }
}

class DeclensionDetailLoader extends ConsumerStatefulWidget {
  const DeclensionDetailLoader({
    super.key,
    required this.declensionId,
    required this.builder,
    this.loadingBuilder,
    this.errorBuilder,
  });

  final int declensionId;
  final Widget Function(
    BuildContext context,
    DeclensionRecord? decl,
    LanguageRecord? lang,
  ) builder;
  final WidgetBuilder? loadingBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  @override
  ConsumerState<DeclensionDetailLoader> createState() =>
      _DeclensionDetailLoaderState();
}

class _DeclensionDetailLoaderState extends ConsumerState<DeclensionDetailLoader> {
  late Future<_DeclensionBundleData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant DeclensionDetailLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.declensionId != widget.declensionId) {
      _future = _load();
    }
  }

  Future<_DeclensionBundleData> _load() async {
    final repo = ref.read(referentielRepositoryProvider);
    final decl = await repo.getDeclensionById(widget.declensionId);
    if (decl == null) return (null, null);
    final lang = await repo.getLanguageById(decl.langId);
    return (decl, lang);
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);

    return FutureBuilder<_DeclensionBundleData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          if (widget.errorBuilder != null) {
            return widget.errorBuilder!(context, snapshot.error!);
          }
          return Scaffold(
            appBar: AppBar(title: AdaptiveText.title(l10n.declensionTitle)),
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
            appBar: AppBar(title: AdaptiveText.title(l10n.declensionTitle)),
            body: Center(child: CircularProgressIndicator(color: b.slate)),
          );
        }

        final (decl, lang) = snapshot.data!;
        return widget.builder(context, decl, lang);
      },
    );
  }
}

/// Contenu réutilisable d'une fiche de déclinaison avec grille adaptative
/// de sous-paradigmes (`1` colonne en `compact`, `2–3` colonnes dès `medium`+).
class DeclensionDetailBody extends ConsumerStatefulWidget {
  const DeclensionDetailBody({
    super.key,
    required this.decl,
    required this.lang,
    this.showBackButton = false,
    this.onBack,
    this.onOpenFullScreen,
    this.onEditInStudio,
  });

  final DeclensionRecord decl;
  final LanguageRecord lang;
  final bool showBackButton;
  final VoidCallback? onBack;
  final VoidCallback? onOpenFullScreen;
  final VoidCallback? onEditInStudio;

  @override
  ConsumerState<DeclensionDetailBody> createState() =>
      _DeclensionDetailBodyState();
}

class _DeclensionDetailBodyState extends ConsumerState<DeclensionDetailBody> {
  String _selectedDefiniteness = 'DEF';

  @override
  Widget build(BuildContext context) {
    final bridge = ref.watch(vocabularyBridgeServiceProvider);
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    final decl = widget.decl;
    final lang = widget.lang;
    final profile = lang.grammarProfile;
    final paradigm = profile.findDeclensionParadigm(decl.pos.code);
    final hasDefinitenessFilter =
        decl.pos == DeclensionPos.adj &&
        (paradigm?.dimensions.contains('definiteness') ?? false);

    final visibleForms = hasDefinitenessFilter
        ? decl.forms
              .where((f) => f.definiteness == _selectedDefiniteness)
              .toList()
        : decl.forms;

    final groupedCards = _buildGroupCards(
      context: context,
      forms: visibleForms,
      profile: profile,
      hasDefinitenessFilter: hasDefinitenessFilter,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showBackButton ||
            widget.onOpenFullScreen != null ||
            widget.onEditInStudio != null)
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
                if (widget.showBackButton && widget.onBack != null) ...[
                  IconButton(
                    key: const ValueKey('referentiel-detail-back'),
                    icon: Icon(Icons.arrow_back, color: b.slate),
                    tooltip: l10n.commonBack,
                    onPressed: widget.onBack,
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: AdaptiveText.title(
                    '${decl.lemma} (${decl.pos.code})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: b.slate,
                    ),
                  ),
                ),
                if (widget.onEditInStudio != null)
                  IconButton(
                    icon: Icon(Icons.edit_outlined, color: b.slate),
                    tooltip: l10n.lessonEditInStudio,
                    onPressed: widget.onEditInStudio,
                  ),
                if (widget.onOpenFullScreen != null)
                  IconButton(
                    icon: Icon(Icons.open_in_full, color: b.slate),
                    tooltip: l10n.referentielOpenFullScreen,
                    onPressed: widget.onOpenFullScreen,
                  ),
              ],
            ),
          ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.symmetric(vertical: layout.gutter),
            children: [
              AdaptivePageContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeaderCard(context, decl),
                    SizedBox(height: layout.gutter),
                    FutureBuilder(
                      future: bridge.findWordForMorphology(
                        langCode: decl.langCode,
                        lemma: decl.lemma,
                      ),
                      builder: (context, wordSnap) {
                        final word = wordSnap.data;
                        if (word == null) return const SizedBox.shrink();
                        return Padding(
                          padding: EdgeInsets.only(bottom: layout.gutter),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.link, size: 18),
                              label: Text(
                                l10n.conjugationSeeInVocabulary(word.term),
                              ),
                              onPressed: () {
                                ref
                                    .read(vocabularySearchQueryProvider.notifier)
                                    .update(word.term);
                                context.go('/vocabulary');
                              },
                            ),
                          ),
                        );
                      },
                    ),
                    if (hasDefinitenessFilter) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final entry in [
                            ('DEF', l10n.declensionWeak),
                            ('INDEF', l10n.declensionMixed),
                            ('ZERO', l10n.declensionStrong),
                          ])
                            ChoiceChip(
                              label: Text(entry.$2),
                              selected: _selectedDefiniteness == entry.$1,
                              selectedColor: b.pastelYellow,
                              onSelected: (_) => setState(
                                () => _selectedDefiniteness = entry.$1,
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: layout.gutter),
                    ],
                    if (groupedCards.isNotEmpty)
                      AdaptiveResponsiveGrid(
                        key: const ValueKey('declension-paradigms-grid'),
                        minItemWidth: 280.0,
                        minColumns: 1,
                        maxColumns: 3,
                        children: groupedCards,
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderCard(BuildContext context, DeclensionRecord decl) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: b.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: b.slate, width: 1.5),
        boxShadow: [
          BoxShadow(color: b.slate, offset: const Offset(3, 3), blurRadius: 0),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AdaptiveText.headline(
                  decl.lemma,
                  style: t.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _badge(context, decl.pos.code, b.pastelYellow),
                  if (!decl.isPublished)
                    _badge(context, l10n.referentielDraft, b.pastelRed),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (decl.gender != null)
                _badge(
                  context,
                  decl.gender!,
                  b.pastelBlue.withValues(alpha: 0.3),
                ),
              if (decl.declensionClass != null)
                _badge(context, decl.declensionClass!, b.chalk),
              if (decl.isIrregular)
                _badge(
                  context,
                  l10n.conjugationIrregular,
                  b.pastelRed.withValues(alpha: 0.35),
                ),
              if (decl.isInvariable)
                _badge(
                  context,
                  l10n.declensionInvariable,
                  b.pastelMint.withValues(alpha: 0.4),
                ),
            ],
          ),
          if (decl.noteText().isNotEmpty) ...[
            const SizedBox(height: 10),
            ReadableMeasureBox(
              alignment: Alignment.centerLeft,
              child: AdaptiveText.body(
                decl.noteText(),
                style: t.bodyMedium?.copyWith(color: b.slate),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildGroupCards({
    required BuildContext context,
    required List<DeclensionForm> forms,
    required GrammarProfile profile,
    required bool hasDefinitenessFilter,
  }) {
    if (forms.isEmpty) return const [];

    final groups = <String, List<DeclensionForm>>{};
    for (final f in forms) {
      final key = _groupKey(f);
      groups.putIfAbsent(key, () => []).add(f);
    }

    return groups.entries
        .map(
          (entry) => _buildParadigmGroupCard(
            context: context,
            title: entry.key,
            forms: entry.value,
            profile: profile,
            hasDefinitenessFilter: hasDefinitenessFilter,
          ),
        )
        .toList();
  }

  String _groupKey(DeclensionForm f) {
    final parts = <String>[
      if (f.gender != null && f.gender!.isNotEmpty) f.gender!,
      if (f.number != null && f.number!.isNotEmpty) f.number!,
    ];
    return parts.join(' · ');
  }

  Widget _buildParadigmGroupCard({
    required BuildContext context,
    required String title,
    required List<DeclensionForm> forms,
    required GrammarProfile profile,
    required bool hasDefinitenessFilter,
  }) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: b.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.slate, width: 1.5),
        boxShadow: [
          BoxShadow(color: b.slate, offset: const Offset(2, 2), blurRadius: 0),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: b.pastelMint.withValues(alpha: 0.28),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                border: Border(bottom: BorderSide(color: b.slate, width: 1.2)),
              ),
              child: AdaptiveText.title(
                title,
                style: t.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: b.slate,
                ),
              ),
            ),
          ...forms.map((f) {
            final caseLabel = f.caseCode != null
                ? profile.caseLabel(f.caseCode!)
                : '';
            final dims = [
              if (caseLabel.isNotEmpty) caseLabel,
              if (title.isEmpty && f.number != null) f.number!,
              if (title.isEmpty && f.gender != null) f.gender!,
              if (!hasDefinitenessFilter && f.definiteness != null)
                f.definiteness!,
            ].join(' · ');
            final note = f.exceptionNote?['fr'];
            final badges = <Widget>[
              if (f.isIrregular)
                _badge(
                  context,
                  l10n.referentielIrregularBadge,
                  b.pastelRed.withValues(alpha: 0.35),
                ),
              if (f.needsReview)
                _badge(context, l10n.referentielNeedsReviewBadge, b.pastelRed),
            ];

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: f.needsReview
                    ? b.pastelRed.withValues(alpha: 0.15)
                    : null,
                border: Border(bottom: BorderSide(color: b.lineGrey)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (dims.isNotEmpty) ...[
                        Expanded(
                          flex: 3,
                          child: AdaptiveText.body(
                            dims,
                            style: t.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: b.slate.withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        flex: 3,
                        child: AdaptiveText.body(
                          f.form,
                          style: t.bodyMedium?.copyWith(
                            fontWeight: f.isIrregular
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: b.slate,
                          ),
                        ),
                      ),
                      if (badges.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 4,
                            runSpacing: 4,
                            children: badges,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (f.variants.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: AdaptiveText.body(
                        l10n.conjugationVariants(f.variants.join(', ')),
                        style: t.bodySmall?.copyWith(
                          color: b.slate.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  if (note != null && note.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: AdaptiveText.body(
                        note,
                        style: t.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: b.slate.withValues(alpha: 0.8),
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

  Widget _badge(BuildContext context, String text, Color bg) {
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
