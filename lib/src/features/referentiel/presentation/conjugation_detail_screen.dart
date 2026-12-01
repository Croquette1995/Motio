import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../vocabulary/presentation/vocabulary_controller.dart';
import '../application/pronoun_renderer.dart';
import '../domain/conjugation.dart';
import '../domain/grammar_profile.dart';

typedef _ConjugationBundleData = (ConjugationRecord?, LanguageRecord?);

class ConjugationDetailScreen extends ConsumerWidget {
  final int conjugationId;

  const ConjugationDetailScreen({super.key, required this.conjugationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;

    return ConjugationDetailLoader(
      conjugationId: conjugationId,
      builder: (context, conj, lang) {
        if (conj == null || lang == null) {
          return Scaffold(
            appBar: AppBar(
              toolbarHeight: layout.isCompactHeight ? 48.0 : null,
              title: AdaptiveText.title(
                l10n.conjugationTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            body: Center(
              child: AdaptivePageContainer(
                child: ReadableMeasureBox(
                  child: AdaptiveText.body(
                    l10n.conjugationNotFound,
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
              conj.lemma.toUpperCase(),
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
                  '/referentiel/studio/conjugation',
                  extra: conj,
                ),
              ),
            ],
          ),
          body: ConjugationDetailBody(conj: conj, lang: lang),
        );
      },
    );
  }
}

class ConjugationDetailLoader extends ConsumerStatefulWidget {
  const ConjugationDetailLoader({
    super.key,
    required this.conjugationId,
    required this.builder,
    this.loadingBuilder,
    this.errorBuilder,
  });

  final int conjugationId;
  final Widget Function(
    BuildContext context,
    ConjugationRecord? conj,
    LanguageRecord? lang,
  ) builder;
  final WidgetBuilder? loadingBuilder;
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  @override
  ConsumerState<ConjugationDetailLoader> createState() =>
      _ConjugationDetailLoaderState();
}

class _ConjugationDetailLoaderState
    extends ConsumerState<ConjugationDetailLoader> {
  late Future<_ConjugationBundleData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant ConjugationDetailLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conjugationId != widget.conjugationId) {
      _future = _load();
    }
  }

  Future<_ConjugationBundleData> _load() async {
    final repo = ref.read(referentielRepositoryProvider);
    final conj = await repo.getConjugationById(widget.conjugationId);
    if (conj == null) return (null, null);
    final lang = await repo.getLanguageById(conj.langId);
    return (conj, lang);
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final l10n = AppLocalizations.of(context);

    return FutureBuilder<_ConjugationBundleData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          if (widget.errorBuilder != null) {
            return widget.errorBuilder!(context, snapshot.error!);
          }
          return Scaffold(
            appBar: AppBar(title: AdaptiveText.title(l10n.conjugationTitle)),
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
            appBar: AppBar(title: AdaptiveText.title(l10n.conjugationTitle)),
            body: Center(child: CircularProgressIndicator(color: b.slate)),
          );
        }

        final (conj, lang) = snapshot.data!;
        return widget.builder(context, conj, lang);
      },
    );
  }
}

/// Contenu réutilisable d'une fiche de conjugaison avec grille adaptative
/// de paradigmes (`1` colonne en `compact`, `2–3` colonnes dès `medium`+).
class ConjugationDetailBody extends ConsumerWidget {
  const ConjugationDetailBody({
    super.key,
    required this.conj,
    required this.lang,
    this.showBackButton = false,
    this.onBack,
    this.onOpenFullScreen,
    this.onEditInStudio,
  });

  final ConjugationRecord conj;
  final LanguageRecord lang;
  final bool showBackButton;
  final VoidCallback? onBack;
  final VoidCallback? onOpenFullScreen;
  final VoidCallback? onEditInStudio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bridge = ref.watch(vocabularyBridgeServiceProvider);
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final profile = lang.grammarProfile;

    final paradigmCards = <Widget>[];
    for (final paradigm in profile.paradigms) {
      final matching = conj.forms
          .where((f) => f.mood == paradigm.mood && f.tense == paradigm.tense)
          .toList();
      if (matching.isEmpty && !conj.isDefective) continue;

      final slots = paradigm.expectedSlots(profile);
      paradigmCards.add(
        _buildParadigmCard(
          context: context,
          paradigm: paradigm,
          slots: slots,
          matching: matching,
          profile: profile,
        ),
      );
    }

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
                    conj.lemma.toUpperCase(),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeaderCard(context, conj, lang),
                    SizedBox(height: layout.gutter),
                    FutureBuilder(
                      future: bridge.findWordForMorphology(
                        langCode: conj.langCode,
                        lemma: conj.lemma,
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
                    if (paradigmCards.isNotEmpty)
                      AdaptiveResponsiveGrid(
                        key: const ValueKey('conjugation-paradigms-grid'),
                        minItemWidth: 280.0,
                        minColumns: 1,
                        maxColumns: 3,
                        children: paradigmCards,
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

  Widget _buildHeaderCard(
    BuildContext context,
    ConjugationRecord conj,
    LanguageRecord lang,
  ) {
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
                  conj.lemma,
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
                  _badge(context, lang.code.toUpperCase(), b.pastelYellow),
                  if (!conj.isPublished)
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
              if (conj.group != null) _badge(context, conj.group!, b.chalk),
              if (conj.auxiliaries.isNotEmpty)
                _badge(
                  context,
                  l10n.conjugationAuxiliaries(conj.auxiliaries.join(' / ')),
                  b.pastelBlue.withValues(alpha: 0.3),
                ),
              if (conj.isPronominal)
                _badge(
                  context,
                  conj.reflexiveCase != null
                      ? l10n.conjugationPronominalWithCase(conj.reflexiveCase!)
                      : l10n.conjugationPronominal,
                  b.pastelMint.withValues(alpha: 0.4),
                ),
              if (conj.isIrregular)
                _badge(
                  context,
                  l10n.conjugationIrregular,
                  b.pastelRed.withValues(alpha: 0.4),
                ),
              if (conj.isDefective)
                _badge(
                  context,
                  l10n.conjugationDefective,
                  b.pastelYellow.withValues(alpha: 0.5),
                ),
            ],
          ),
          if (conj.noteText().isNotEmpty) ...[
            const SizedBox(height: 10),
            ReadableMeasureBox(
              alignment: Alignment.centerLeft,
              child: AdaptiveText.body(
                conj.noteText(),
                style: t.bodyMedium?.copyWith(color: b.slate),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildParadigmCard({
    required BuildContext context,
    required VerbParadigm paradigm,
    required List<Map<String, dynamic>> slots,
    required List<ConjugationForm> matching,
    required GrammarProfile profile,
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: b.pastelBlue.withValues(alpha: 0.25),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
              border: Border(bottom: BorderSide(color: b.slate, width: 1.2)),
            ),
            child: AdaptiveText.title(
              paradigm.label(),
              style: t.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
          ),
          if (conj.isDefective && matching.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: AdaptiveText.body(
                l10n.conjugationNotAttested,
                style: t.bodyMedium?.copyWith(color: b.slate),
              ),
            )
          else
            ..._buildParadigmRows(
              context,
              paradigm,
              slots,
              matching,
              conj,
              profile,
            ),
        ],
      ),
    );
  }

  List<Widget> _buildParadigmRows(
    BuildContext context,
    VerbParadigm paradigm,
    List<Map<String, dynamic>> slots,
    List<ConjugationForm> forms,
    ConjugationRecord conj,
    GrammarProfile profile,
  ) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    if (conj.auxiliaries.length > 1 && paradigm.kind == 'compound') {
      return forms
          .map((f) => _formTile(context, f, profile, showAux: true))
          .toList();
    }

    final rows = <Widget>[];
    for (final slot in slots) {
      final slotKey = ConjugationForm.buildSlotKey(
        paradigm.mood,
        paradigm.tense,
        paradigm,
        slot,
      );
      final match = forms.where((f) => f.slotKey(paradigm) == slotKey).toList();
      if (match.isEmpty) {
        if (conj.isDefective) {
          rows.add(
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: b.lineGrey)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 80,
                    child: AdaptiveText.label(
                      slot.values.join(' '),
                      maxLines: 2,
                      style: t.bodySmall?.copyWith(
                        color: b.slate.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '—',
                      style: t.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: b.slate,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        continue;
      }
      for (final f in match) {
        rows.add(_formTile(context, f, profile));
      }
    }
    return rows;
  }

  Widget _formTile(
    BuildContext context,
    ConjugationForm f,
    GrammarProfile profile, {
    bool showAux = false,
  }) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final display = PronounRenderer.renderSubjectWithForm(f, profile);
    final note = f.exceptionNote?['fr'];
    final badges = <Widget>[
      if (showAux && f.auxiliary != null) _badge(context, f.auxiliary!, b.chalk),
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
        color: f.needsReview ? b.pastelRed.withValues(alpha: 0.15) : null,
        border: Border(bottom: BorderSide(color: b.lineGrey)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AdaptiveText.body(
                  display,
                  style: t.bodyMedium?.copyWith(
                    fontWeight: f.isIrregular
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: b.slate,
                  ),
                ),
              ),
              if (badges.isNotEmpty) ...[
                const SizedBox(width: 8),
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
