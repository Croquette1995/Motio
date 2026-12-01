import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../l10n/generated/app_localizations.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/bauhaus_theme.dart';
import '../../application/referentiel_controllers.dart';
import '../../domain/conjugation.dart';
import '../../domain/grammar_profile.dart';

class ConjugationEditorScreen extends ConsumerStatefulWidget {
  final ConjugationRecord? initialRecord;

  const ConjugationEditorScreen({super.key, this.initialRecord});

  @override
  ConsumerState<ConjugationEditorScreen> createState() =>
      _ConjugationEditorScreenState();
}

class _ConjugationEditorScreenState
    extends ConsumerState<ConjugationEditorScreen> {
  late TextEditingController _lemmaCtrl;
  late TextEditingController _noteCtrl;
  String? _group;
  List<String> _auxiliaries = [];
  bool _isPronominal = false;
  String? _reflexiveCase;
  bool _isIrregular = false;
  bool _isDefective = false;
  bool _isPublished = false;
  late List<ConjugationForm> _forms;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    final r = widget.initialRecord;
    _lemmaCtrl = TextEditingController(text: r?.lemma ?? '');
    _noteCtrl = TextEditingController(text: r?.noteText() ?? '');
    _group = r?.group;
    _auxiliaries = List<String>.from(r?.auxiliaries ?? const []);
    _isPronominal = r?.isPronominal ?? false;
    _reflexiveCase = r?.reflexiveCase;
    _isIrregular = r?.isIrregular ?? false;
    _isDefective = r?.isDefective ?? false;
    _isPublished = r?.isPublished ?? false;
    _forms = List<ConjugationForm>.from(r?.forms ?? const []);
  }

  @override
  void dispose() {
    _lemmaCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final langAsync = ref.watch(activeLanguageRecordProvider);
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    return langAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(
          toolbarHeight: layout.isCompactHeight ? 48.0 : null,
          title: AdaptiveText.title(
            l10n.studioConjugationEditorTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: Center(child: CircularProgressIndicator(color: b.slate)),
      ),
      error: (e, _) => Scaffold(
        body: Center(
          child: AdaptivePageContainer(
            child: ReadableMeasureBox(
              child: AdaptiveText.body(
                l10n.referentielLoadError(e.toString()),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
      data: (lang) {
        if (lang == null) {
          return Scaffold(
            body: Center(
              child: AdaptivePageContainer(
                child: ReadableMeasureBox(
                  child: AdaptiveText.body(
                    l10n.studioNoActiveLanguage,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }
        final profile = lang.grammarProfile;
        if (!_initialized) {
          if (!profile.hasVerbGroups) _group = null;
          if (!profile.hasAuxiliaries) _auxiliaries = [];
          if (!profile.hasPronominalVerbs) {
            _isPronominal = false;
            _reflexiveCase = null;
          }
          _initialized = true;
        }

        final hasNeedsReview = _forms.any((f) => f.needsReview);
        final expectedTotal = profile.paradigms.fold<int>(
          0,
          (acc, p) => acc + p.expectedSlots(profile).length,
        );
        final filledCount =
            _forms.where((f) => f.form.trim().isNotEmpty).length;

        final primaryContent = Material(
          key: const ValueKey('studio-conjugation-primary-pane'),
          color: b.cardSurface,
          shape: bauhausBorder(radius: 10, color: b.slate, width: 1.5),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _lemmaCtrl,
                decoration: InputDecoration(
                  labelText: l10n.studioLemmaInfinitive,
                ),
              ),
              if (profile.hasVerbGroups) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue:
                      profile.verbGroups.contains(_group) ? _group : null,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.studioVerbGroup),
                  items: profile.verbGroups
                      .map(
                        (g) => DropdownMenuItem(
                          value: g,
                          child: Text(g, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _group = v),
                ),
              ],
              if (profile.hasAuxiliaries) ...[
                const SizedBox(height: 12),
                AdaptiveText.label(
                  l10n.studioAuxiliaries,
                  style: t.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: b.slate,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: profile.auxiliaries.map((aux) {
                    final selected = _auxiliaries.contains(aux);
                    return FilterChip(
                      label: Text(aux),
                      selected: selected,
                      onSelected: (v) {
                        setState(() {
                          if (v) {
                            _auxiliaries.add(aux);
                          } else {
                            _auxiliaries.remove(aux);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
              if (profile.hasPronominalVerbs) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: AdaptiveText.body(
                    l10n.studioPronominalVerb,
                    style: t.bodyMedium?.copyWith(color: b.slate),
                  ),
                  value: _isPronominal,
                  onChanged: (v) => setState(() => _isPronominal = v),
                ),
                if (_isPronominal && profile.reflexiveCases.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: profile.reflexiveCases.contains(_reflexiveCase)
                        ? _reflexiveCase
                        : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.studioReflexiveCase,
                    ),
                    items: profile.reflexiveCases
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(c, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _reflexiveCase = v),
                  ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: AdaptiveText.body(
                  l10n.studioIrregularVerb,
                  style: t.bodyMedium?.copyWith(color: b.slate),
                ),
                value: _isIrregular,
                onChanged: (v) => setState(() => _isIrregular = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: AdaptiveText.body(
                  l10n.studioDefectiveVerb,
                  style: t.bodyMedium?.copyWith(color: b.slate),
                ),
                value: _isDefective,
                onChanged: (v) => setState(() => _isDefective = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: AdaptiveText.body(
                  hasNeedsReview
                      ? l10n.studioPublishedLocked
                      : l10n.studioPublishedVisible,
                  style: t.bodyMedium?.copyWith(color: b.slate),
                ),
                value: hasNeedsReview ? false : _isPublished,
                onChanged: hasNeedsReview
                    ? null
                    : (v) => setState(() => _isPublished = v),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.studioTeachingNote),
              ),
            ],
          ),
          ),
        );

        final supportingContent = Column(
          key: const ValueKey('studio-conjugation-supporting-pane'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AdaptiveText.label(
                  l10n.studioFormsByParadigm,
                  maxLines: 2,
                  style: t.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
                Chip(label: Text('$filledCount / $expectedTotal')),
              ],
            ),
            const SizedBox(height: 8),
            ...profile.paradigms.map(
              (p) => _buildParadigmSection(context, p, profile),
            ),
          ],
        );

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: layout.isCompactHeight ? 48.0 : null,
            title: AdaptiveText.title(
              widget.initialRecord == null
                  ? l10n.referentielNewVerb
                  : l10n.studioEditRecord(widget.initialRecord!.lemma),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
            actions: [
              TextButton.icon(
                icon: const Icon(Icons.save_outlined),
                label: Text(l10n.studioSave),
                onPressed: () => _save(lang),
              ),
            ],
          ),
          body: layout.isExpandedOrLarger
              ? AdaptivePageContainer(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final pane = Padding(
                        padding: EdgeInsets.symmetric(vertical: layout.gutter),
                        child: AdaptiveSupportingPane(
                          fillHeight: true,
                          supportingFraction: 0.48,
                          minSupportingWidth: 320.0,
                          maxSupportingWidth: 560.0,
                          primaryPane: SingleChildScrollView(
                            child: primaryContent,
                          ),
                          supportingPane: SingleChildScrollView(
                            child: supportingContent,
                          ),
                        ),
                      );
                      if (constraints.hasBoundedHeight) {
                        return SizedBox(
                          height: constraints.maxHeight,
                          child: pane,
                        );
                      }
                      return pane;
                    },
                  ),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.symmetric(vertical: layout.gutter),
                  child: AdaptivePageContainer(
                    child: AdaptiveSupportingPane(
                      primaryPane: primaryContent,
                      supportingPane: supportingContent,
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildParadigmSection(
    BuildContext context,
    VerbParadigm paradigm,
    GrammarProfile profile,
  ) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final slots = paradigm.expectedSlots(profile);
    final sectionForms = _forms
        .where((f) => f.mood == paradigm.mood && f.tense == paradigm.tense)
        .toList();
    final slotLabelWidth = context.layout.isCompactWidth ? 72.0 : 88.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: b.cardSurface,
        shape: bauhausBorder(radius: 10, color: b.slate, width: 1.5),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
        title: AdaptiveText.title(
          '${paradigm.label()} (${sectionForms.length}/${slots.length})',
          style: t.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: b.slate,
          ),
        ),
        children: slots.map((slot) {
          final slotKey = ConjugationForm.buildSlotKey(
            paradigm.mood,
            paradigm.tense,
            paradigm,
            slot,
          );
          final idx = _forms.indexWhere(
            (f) =>
                f.mood == paradigm.mood &&
                f.tense == paradigm.tense &&
                f.slotKey(paradigm) == slotKey,
          );
          final existing = idx >= 0 ? _forms[idx] : null;
          final slotLabel = slot.isEmpty
              ? l10n.studioFormSlotDefault
              : slot.entries.map((e) => '${e.value}').join(' · ');

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: (existing?.needsReview ?? false)
                  ? b.pastelRed.withValues(alpha: 0.2)
                  : null,
              border: Border(top: BorderSide(color: b.lineGrey)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: slotLabelWidth,
                      child: AdaptiveText.label(
                        slotLabel,
                        maxLines: 2,
                        minFontSize: 10,
                        maxFontSize: 12.5,
                        style: t.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: b.slate,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _isDefective && existing == null
                          ? Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              alignment: WrapAlignment.spaceBetween,
                              children: [
                                Text(
                                  '—',
                                  style: t.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _upsertFormSlot(paradigm, slot, ''),
                                  child: Text(l10n.studioAdd),
                                ),
                              ],
                            )
                          : TextFormField(
                              initialValue: existing?.form ?? '',
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: l10n.studioInflectedFormHint,
                              ),
                              onChanged: (val) =>
                                  _upsertFormSlot(paradigm, slot, val),
                            ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                      tooltip: l10n.conjugationIrregular,
                      icon: Icon(
                        Icons.bolt,
                        size: 20,
                        color: (existing?.isIrregular ?? false)
                            ? b.pastelRed
                            : b.lineGrey,
                      ),
                      onPressed: existing == null
                          ? null
                          : () => _toggleIrregular(idx),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                      tooltip: l10n.studioNeedsReviewTooltip,
                      icon: Icon(
                        Icons.flag,
                        size: 20,
                        color: (existing?.needsReview ?? false)
                            ? b.pastelRed
                            : b.lineGrey,
                      ),
                      onPressed: existing == null
                          ? null
                          : () => _toggleNeedsReview(idx),
                    ),
                  ],
                ),
                if (existing != null &&
                    profile.hasPronominalVerbs &&
                    _isPronominal) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: existing.pronoun ?? '',
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: l10n.studioPronoun,
                          ),
                          onChanged: (val) =>
                              _updatePronounBare(idx, pronoun: val),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: existing.bareForm ?? '',
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: l10n.studioVerbPart,
                          ),
                          onChanged: (val) =>
                              _updatePronounBare(idx, bareForm: val),
                        ),
                      ),
                    ],
                  ),
                ],
                if (existing != null && existing.isIrregular) ...[
                  const SizedBox(height: 6),
                  TextFormField(
                    initialValue: existing.exceptionNote?['fr'] ?? '',
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: l10n.studioExceptionNote,
                    ),
                    onChanged: (val) => _updateExceptionNote(idx, val),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
      ),
    );
  }

  void _upsertFormSlot(
    VerbParadigm paradigm,
    Map<String, dynamic> slot,
    String value,
  ) {
    final slotKey = ConjugationForm.buildSlotKey(
      paradigm.mood,
      paradigm.tense,
      paradigm,
      slot,
    );
    final idx = _forms.indexWhere(
      (f) =>
          f.mood == paradigm.mood &&
          f.tense == paradigm.tense &&
          f.slotKey(paradigm) == slotKey,
    );
    setState(() {
      if (idx >= 0) {
        final prev = _forms[idx];
        _forms[idx] = ConjugationForm(
          mood: prev.mood,
          tense: prev.tense,
          dimensions: prev.dimensions,
          form: value,
          variants: prev.variants,
          auxiliary: prev.auxiliary,
          pronoun: prev.pronoun,
          bareForm: prev.bareForm,
          noElision: prev.noElision,
          isIrregular: prev.isIrregular,
          exceptionNote: prev.exceptionNote,
          needsReview: prev.needsReview,
        );
      } else {
        _forms.add(
          ConjugationForm(
            mood: paradigm.mood,
            tense: paradigm.tense,
            dimensions: Map<String, dynamic>.from(slot),
            auxiliary: paradigm.kind == 'compound' && _auxiliaries.isNotEmpty
                ? _auxiliaries.first
                : null,
            form: value,
          ),
        );
      }
    });
  }

  void _toggleIrregular(int idx) {
    setState(() {
      final f = _forms[idx];
      _forms[idx] = ConjugationForm(
        mood: f.mood,
        tense: f.tense,
        dimensions: f.dimensions,
        form: f.form,
        variants: f.variants,
        auxiliary: f.auxiliary,
        pronoun: f.pronoun,
        bareForm: f.bareForm,
        noElision: f.noElision,
        isIrregular: !f.isIrregular,
        exceptionNote: f.exceptionNote,
        needsReview: f.needsReview,
      );
    });
  }

  void _toggleNeedsReview(int idx) {
    setState(() {
      final f = _forms[idx];
      _forms[idx] = ConjugationForm(
        mood: f.mood,
        tense: f.tense,
        dimensions: f.dimensions,
        form: f.form,
        variants: f.variants,
        auxiliary: f.auxiliary,
        pronoun: f.pronoun,
        bareForm: f.bareForm,
        noElision: f.noElision,
        isIrregular: f.isIrregular,
        exceptionNote: f.exceptionNote,
        needsReview: !f.needsReview,
      );
      if (_forms.any((x) => x.needsReview)) {
        _isPublished = false;
      }
    });
  }

  void _updatePronounBare(int idx, {String? pronoun, String? bareForm}) {
    final f = _forms[idx];
    _forms[idx] = ConjugationForm(
      mood: f.mood,
      tense: f.tense,
      dimensions: f.dimensions,
      form: f.form,
      variants: f.variants,
      auxiliary: f.auxiliary,
      pronoun: pronoun ?? f.pronoun,
      bareForm: bareForm ?? f.bareForm,
      noElision: f.noElision,
      isIrregular: f.isIrregular,
      exceptionNote: f.exceptionNote,
      needsReview: f.needsReview,
    );
  }

  void _updateExceptionNote(int idx, String note) {
    final f = _forms[idx];
    _forms[idx] = ConjugationForm(
      mood: f.mood,
      tense: f.tense,
      dimensions: f.dimensions,
      form: f.form,
      variants: f.variants,
      auxiliary: f.auxiliary,
      pronoun: f.pronoun,
      bareForm: f.bareForm,
      noElision: f.noElision,
      isIrregular: f.isIrregular,
      exceptionNote: note.trim().isEmpty ? null : {'fr': note.trim()},
      needsReview: f.needsReview,
    );
  }

  Future<void> _save(LanguageRecord lang) async {
    final lemma = _lemmaCtrl.text.trim();
    if (lemma.isEmpty) return;

    final cleanedForms = _forms.where((f) => f.form.trim().isNotEmpty).toList();
    final repo = ref.read(referentielRepositoryProvider);
    await repo.upsertConjugation(
      ConjugationRecord(
        id: widget.initialRecord?.id ?? 0,
        langId: lang.id,
        langCode: lang.code,
        lemma: lemma,
        group: lang.grammarProfile.hasVerbGroups ? _group : null,
        auxiliaries:
            lang.grammarProfile.hasAuxiliaries ? _auxiliaries : const [],
        isPronominal: _isPronominal,
        reflexiveCase: _isPronominal ? _reflexiveCase : null,
        isIrregular: _isIrregular,
        isDefective: _isDefective,
        generalNote: _noteCtrl.text.trim().isEmpty
            ? const {}
            : {'fr': _noteCtrl.text.trim()},
        forms: cleanedForms,
        source: widget.initialRecord?.source ?? 'manual',
        isPublished:
            cleanedForms.any((f) => f.needsReview) ? false : _isPublished,
      ),
    );
    ref.invalidate(referentielConjugationsProvider);
    if (mounted) context.pop();
  }
}
