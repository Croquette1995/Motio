import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../l10n/generated/app_localizations.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/bauhaus_theme.dart';
import '../../application/referentiel_controllers.dart';
import '../../domain/declension.dart';
import '../../domain/grammar_profile.dart';
import '../grammar_type_l10n.dart';

class DeclensionEditorScreen extends ConsumerStatefulWidget {
  final DeclensionRecord? initialRecord;

  const DeclensionEditorScreen({super.key, this.initialRecord});

  @override
  ConsumerState<DeclensionEditorScreen> createState() =>
      _DeclensionEditorScreenState();
}

class _DeclensionEditorScreenState
    extends ConsumerState<DeclensionEditorScreen> {
  late TextEditingController _lemmaCtrl;
  late TextEditingController _noteCtrl;
  late DeclensionPos _pos;
  String? _gender;
  String? _declensionClass;
  bool _isIrregular = false;
  bool _isInvariable = false;
  bool _isPublished = false;
  late List<DeclensionForm> _forms;
  String _selectedDefMode = 'DEF';

  @override
  void initState() {
    super.initState();
    final r = widget.initialRecord;
    _lemmaCtrl = TextEditingController(text: r?.lemma ?? '');
    _noteCtrl = TextEditingController(text: r?.noteText() ?? '');
    _pos = r?.pos ?? DeclensionPos.noun;
    _gender = r?.gender;
    _declensionClass = r?.declensionClass;
    _isIrregular = r?.isIrregular ?? false;
    _isInvariable = r?.isInvariable ?? false;
    _isPublished = r?.isPublished ?? false;
    _forms = List<DeclensionForm>.from(r?.forms ?? const []);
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
            l10n.studioDeclensionEditorTitle,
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
        if (lang == null || !lang.grammarProfile.hasDeclensions) {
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
                    l10n.studioDeclensionsDisabled,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }

        final profile = lang.grammarProfile;
        final availablePos = profile.declensionParadigms
            .map((p) => DeclensionPos.tryParse(p.pos))
            .whereType<DeclensionPos>()
            .toList();
        if (availablePos.isNotEmpty && !availablePos.contains(_pos)) {
          _pos = availablePos.first;
        }
        final paradigm = profile.findDeclensionParadigm(_pos.code);
        final slots =
            paradigm?.expectedSlots(profile) ?? const <Map<String, dynamic>>[];
        final hasDefiniteness =
            paradigm?.dimensions.contains('definiteness') ?? false;
        final visibleSlots = (_pos == DeclensionPos.adj && hasDefiniteness)
            ? slots
                .where((s) => s['definiteness'] == _selectedDefMode)
                .toList()
            : slots;
        final hasNeedsReview = _forms.any((f) => f.needsReview);
        final filledCount =
            _forms.where((f) => f.form.trim().isNotEmpty).length;
        final slotLabelWidth = layout.isCompactWidth ? 82.0 : 104.0;

        final primaryContent = Material(
          key: const ValueKey('studio-declension-primary-pane'),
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
                decoration: InputDecoration(labelText: l10n.studioLemma),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DeclensionPos>(
                initialValue: _pos,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.studioPos),
                items: availablePos
                    .map(
                      (p) => DropdownMenuItem(
                        value: p,
                        child: Text(
                          '${p.code} — ${declensionPosLabel(l10n, p)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _pos = v;
                    if (_pos != DeclensionPos.noun) {
                      _gender = null;
                      _declensionClass = null;
                    }
                  });
                },
              ),
              if (_pos == DeclensionPos.noun) ...[
                if (profile.genders.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue:
                        profile.genders.contains(_gender) ? _gender : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.studioIntrinsicGender,
                    ),
                    items: profile.genders
                        .map(
                          (g) => DropdownMenuItem(
                            value: g,
                            child: Text(g, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _gender = v),
                  ),
                ],
                if (profile.hasDeclensionClasses) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue:
                        profile.declensionClasses.contains(_declensionClass)
                            ? _declensionClass
                            : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.studioDeclensionClass,
                    ),
                    items: profile.declensionClasses
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(c, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _declensionClass = v),
                  ),
                ],
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: AdaptiveText.body(
                  l10n.studioIrregularWord,
                  style: t.bodyMedium?.copyWith(color: b.slate),
                ),
                value: _isIrregular,
                onChanged: (v) => setState(() => _isIrregular = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: AdaptiveText.body(
                  l10n.studioInvariableWord,
                  style: t.bodyMedium?.copyWith(color: b.slate),
                ),
                value: _isInvariable,
                onChanged: (v) => setState(() => _isInvariable = v),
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
          key: const ValueKey('studio-declension-supporting-pane'),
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
                  l10n.studioFormsGrid,
                  maxLines: 2,
                  style: t.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
                Chip(label: Text('$filledCount / ${slots.length}')),
              ],
            ),
            if (_pos == DeclensionPos.adj && hasDefiniteness) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final m in const ['DEF', 'INDEF', 'ZERO'])
                    ChoiceChip(
                      label: Text(m),
                      selected: _selectedDefMode == m,
                      selectedColor: b.pastelYellow,
                      onSelected: (_) => setState(() => _selectedDefMode = m),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            if (paradigm != null)
              Container(
                decoration: BoxDecoration(
                  color: b.cardSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: b.slate, width: 1.5),
                ),
                child: Column(
                  children: visibleSlots.map((slot) {
                    final key = DeclensionForm.buildSlotKey(paradigm, slot);
                    final idx = _forms.indexWhere(
                      (f) => f.uniquenessKey(paradigm) == key,
                    );
                    final existing = idx >= 0 ? _forms[idx] : null;
                    final slotLabel = slot.entries
                        .where((e) => e.key != 'definiteness')
                        .map((e) => e.value.toString())
                        .join(' · ');

                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (existing?.needsReview ?? false)
                            ? b.pastelRed.withValues(alpha: 0.2)
                            : null,
                        border: Border(bottom: BorderSide(color: b.lineGrey)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: slotLabelWidth,
                                child: AdaptiveText.label(
                                  slotLabel,
                                  maxLines: 2,
                                  minFontSize: 9.5,
                                  maxFontSize: 12.0,
                                  style: t.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: b.slate,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: TextFormField(
                                  key: ValueKey('decl_form_$key'),
                                  initialValue: existing?.form ?? '',
                                  decoration: InputDecoration(
                                    isDense: true,
                                    hintText: l10n.studioCompleteFormHint,
                                  ),
                                  onChanged: (val) =>
                                      _upsertSlot(paradigm, slot, form: val),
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
                                    : () => _toggleFlag(idx, irregular: true),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                                padding: EdgeInsets.zero,
                                tooltip: l10n.studioNeedsReviewShort,
                                icon: Icon(
                                  Icons.flag,
                                  size: 20,
                                  color: (existing?.needsReview ?? false)
                                      ? b.pastelRed
                                      : b.lineGrey,
                                ),
                                onPressed: existing == null
                                    ? null
                                    : () => _toggleFlag(idx, review: true),
                              ),
                            ],
                          ),
                          if (_pos == DeclensionPos.noun &&
                              existing != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('decl_art_$key'),
                                    initialValue: existing.article ?? '',
                                    decoration: InputDecoration(
                                      isDense: true,
                                      labelText: l10n.studioArticle,
                                    ),
                                    onChanged: (val) => _upsertSlot(
                                      paradigm,
                                      slot,
                                      article: val,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('decl_bare_$key'),
                                    initialValue: existing.bareForm ?? '',
                                    decoration: InputDecoration(
                                      isDense: true,
                                      labelText: l10n.studioBareWord,
                                    ),
                                    onChanged: (val) => _upsertSlot(
                                      paradigm,
                                      slot,
                                      bareForm: val,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (existing != null && existing.isIrregular) ...[
                            const SizedBox(height: 6),
                            TextFormField(
                              key: ValueKey('decl_note_$key'),
                              initialValue: existing.exceptionNote?['fr'] ?? '',
                              decoration: InputDecoration(
                                isDense: true,
                                labelText: l10n.studioExceptionNote,
                              ),
                              onChanged: (val) =>
                                  _upsertSlot(paradigm, slot, note: val),
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        );

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: layout.isCompactHeight ? 48.0 : null,
            title: AdaptiveText.title(
              widget.initialRecord == null
                  ? l10n.referentielNewDeclension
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

  void _upsertSlot(
    DeclensionParadigm paradigm,
    Map<String, dynamic> slot, {
    String? form,
    String? article,
    String? bareForm,
    String? note,
  }) {
    final key = DeclensionForm.buildSlotKey(paradigm, slot);
    final idx = _forms.indexWhere((f) => f.uniquenessKey(paradigm) == key);
    setState(() {
      if (idx >= 0) {
        final prev = _forms[idx];
        _forms[idx] = DeclensionForm(
          dimensions: prev.dimensions,
          article: article ?? prev.article,
          bareForm: bareForm ?? prev.bareForm,
          form: form ?? prev.form,
          variants: prev.variants,
          isIrregular: prev.isIrregular,
          exceptionNote: note != null
              ? (note.trim().isEmpty ? null : {'fr': note.trim()})
              : prev.exceptionNote,
          needsReview: prev.needsReview,
        );
      } else {
        _forms.add(
          DeclensionForm(
            dimensions: Map<String, dynamic>.from(slot),
            article: article,
            bareForm: bareForm,
            form: form ?? '',
          ),
        );
      }
    });
  }

  void _toggleFlag(int idx, {bool irregular = false, bool review = false}) {
    setState(() {
      final f = _forms[idx];
      _forms[idx] = DeclensionForm(
        dimensions: f.dimensions,
        article: f.article,
        bareForm: f.bareForm,
        form: f.form,
        variants: f.variants,
        isIrregular: irregular ? !f.isIrregular : f.isIrregular,
        exceptionNote: f.exceptionNote,
        needsReview: review ? !f.needsReview : f.needsReview,
      );
      if (_forms.any((x) => x.needsReview)) {
        _isPublished = false;
      }
    });
  }

  Future<void> _save(LanguageRecord lang) async {
    final lemma = _lemmaCtrl.text.trim();
    if (lemma.isEmpty) return;

    final cleaned = _forms.where((f) => f.form.trim().isNotEmpty).toList();
    final repo = ref.read(referentielRepositoryProvider);
    await repo.upsertDeclension(
      DeclensionRecord(
        id: widget.initialRecord?.id ?? 0,
        langId: lang.id,
        langCode: lang.code,
        lemma: lemma,
        pos: _pos,
        gender: _pos == DeclensionPos.noun ? _gender : null,
        declensionClass: _pos == DeclensionPos.noun ? _declensionClass : null,
        isIrregular: _isIrregular,
        isInvariable: _isInvariable,
        generalNote: _noteCtrl.text.trim().isEmpty
            ? const {}
            : {'fr': _noteCtrl.text.trim()},
        forms: cleaned,
        source: widget.initialRecord?.source ?? 'manual',
        isPublished: cleaned.any((f) => f.needsReview) ? false : _isPublished,
      ),
    );
    ref.invalidate(referentielDeclensionsProvider);
    if (mounted) context.pop();
  }
}
