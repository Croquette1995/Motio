import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../../core/widgets/adaptive_bauhaus_dialog.dart';
import '../../learning_engine/domain/practice_mode.dart';
import '../../referentiel/domain/text_normalizer.dart';
import '../../vocabulary/domain/word.dart';

class ClozePracticeView extends StatefulWidget {
  final Word word;
  final List<Word> availableWords;
  final ClozeInputMode inputMode;
  final ValueChanged<bool>? onAnswerSubmitted;
  final void Function(bool isSuccess, {bool usedHint})? onAnswerSubmittedWithMeta;

  const ClozePracticeView({
    super.key,
    required this.word,
    this.availableWords = const [],
    this.inputMode = ClozeInputMode.multipleChoice,
    this.onAnswerSubmitted,
    this.onAnswerSubmittedWithMeta,
  });

  @override
  State<ClozePracticeView> createState() => _ClozePracticeViewState();
}

class _ClozePracticeViewState extends State<ClozePracticeView> {
  final TextEditingController _textController = TextEditingController();
  bool _isAnswered = false;
  bool _isCorrect = false;
  bool _usedHint = false;
  late List<String> _choiceOptions;

  @override
  void initState() {
    super.initState();
    _setupOptions();
  }

  @override
  void didUpdateWidget(covariant ClozePracticeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.id != widget.word.id ||
        oldWidget.inputMode != widget.inputMode) {
      _textController.clear();
      _isAnswered = false;
      _isCorrect = false;
      _usedHint = false;
      _setupOptions();
    }
  }

  void _setupOptions() {
    final targetNorm = widget.word.term.trim().toLowerCase();
    final targetPos = widget.word.pos.trim().toLowerCase();
    final targetLevel = widget.word.level.trim().toUpperCase();

    final pool = widget.availableWords
        .where(
          (w) =>
              w.id != widget.word.id &&
              w.term.trim().toLowerCase() != targetNorm,
        )
        .toList();

    final samePosAndLevel =
        pool
            .where(
              (w) =>
                  w.pos.trim().toLowerCase() == targetPos &&
                  w.level.trim().toUpperCase() == targetLevel,
            )
            .toList()
          ..shuffle();
    final samePos =
        pool
            .where(
              (w) =>
                  w.pos.trim().toLowerCase() == targetPos &&
                  w.level.trim().toUpperCase() != targetLevel,
            )
            .toList()
          ..shuffle();
    final sameLevel =
        pool
            .where(
              (w) =>
                  w.pos.trim().toLowerCase() != targetPos &&
                  w.level.trim().toUpperCase() == targetLevel,
            )
            .toList()
          ..shuffle();
    final remaining =
        pool
            .where(
              (w) =>
                  w.pos.trim().toLowerCase() != targetPos &&
                  w.level.trim().toUpperCase() != targetLevel,
            )
            .toList()
          ..shuffle();

    final selectedDistractors = <String>[];
    final seen = <String>{targetNorm};
    for (final candidate in [
      ...samePosAndLevel,
      ...samePos,
      ...sameLevel,
      ...remaining,
    ]) {
      final term = candidate.term.trim();
      final lower = term.toLowerCase();
      if (term.isNotEmpty && seen.add(lower)) {
        selectedDistractors.add(term);
        if (selectedDistractors.length >= 3) break;
      }
    }

    _choiceOptions = [widget.word.term, ...selectedDistractors]..shuffle();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _validateSelection(String selected) {
    if (_isAnswered) return;

    final eval = TextNormalizer.evaluateAnswer(
      input: selected,
      expected: widget.word.term,
      langCode: widget.word.language,
    );
    final correct = widget.inputMode == ClozeInputMode.freeText
        ? !eval.isWrong
        : selected.trim().toLowerCase() ==
              widget.word.term.trim().toLowerCase();

    setState(() {
      _isAnswered = true;
      _isCorrect = correct;
    });

    widget.onAnswerSubmitted?.call(correct);
    widget.onAnswerSubmittedWithMeta?.call(
      correct,
      usedHint: correct && _usedHint,
    );
  }

  String _buildHintMask(String term) {
    final clean = term.trim();
    if (clean.length <= 2) return clean;
    final buffer = StringBuffer(clean[0]);
    for (var i = 1; i < clean.length; i++) {
      buffer.write(clean[i] == ' ' ? '  ' : ' _');
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;

    final pattern = RegExp(
      RegExp.escape(widget.word.term),
      caseSensitive: false,
    );
    final sentenceWithBlank = widget.word.contextSentence.replaceAll(
      pattern,
      '__________',
    );

    final primaryPane = Column(
      key: const ValueKey('cloze-prompt-pane'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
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
          padding: EdgeInsets.all(layout.isCompactHeight ? 16.0 : 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: b.pastelBlue,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: b.slate, width: 1),
                      ),
                      child: AdaptiveText.label(
                        widget.word.category.toUpperCase(),
                        maxLines: 1,
                        minFontSize: 9.0,
                        maxFontSize: 11.5,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: b.slate,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: b.pastelYellow,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: b.slate, width: 1),
                    ),
                    child: AdaptiveText.label(
                      widget.word.level.toUpperCase(),
                      maxLines: 1,
                      minFontSize: 9.0,
                      maxFontSize: 11.5,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: b.slate,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: layout.isCompactHeight ? 12 : 16),
              ReadableMeasureBox(
                alignment: Alignment.centerLeft,
                child: AdaptiveText.title(
                  _isAnswered ? widget.word.contextSentence : sentenceWithBlank,
                  minFontSize: 15.0,
                  maxFontSize: 20.0,
                  style: t.titleMedium?.copyWith(
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: b.slate,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ReadableMeasureBox(
                alignment: Alignment.centerLeft,
                child: AdaptiveText.body(
                  l10n.clozeTranslation(widget.word.translation),
                  minFontSize: 12.5,
                  maxFontSize: 15.5,
                  style: t.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                    color: b.slate.withValues(alpha: 0.75),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_isAnswered) ...[
          SizedBox(height: layout.gutter),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _isCorrect ? b.pastelMint : b.pastelYellow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: b.slate, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(
                  _isCorrect ? Icons.check_circle : Icons.info_outline,
                  color: b.slate,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AdaptiveText.body(
                    _isCorrect
                        ? (_usedHint
                              ? l10n.clozeCorrectWithHint
                              : l10n.clozeCorrect)
                        : l10n.clozeRecall(
                            widget.word.term,
                            widget.word.translation,
                          ),
                    minFontSize: 12.0,
                    maxFontSize: 15.0,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: b.slate,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );

    final isFreeText = widget.inputMode == ClozeInputMode.freeText;

    final optionTiles = _choiceOptions.map((option) {
      Color tileBg = b.cardSurface;
      if (_isAnswered) {
        if (option.toLowerCase() == widget.word.term.toLowerCase()) {
          tileBg = b.pastelMint;
        } else {
          tileBg = b.chalk;
        }
      }

      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _isAnswered ? null : () => _validateSelection(option),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: layout.isCompactHeight ? 13 : 16,
            horizontal: 16,
          ),
          decoration: BoxDecoration(
            color: tileBg,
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: AdaptiveText.body(
                  option,
                  minFontSize: 13.5,
                  maxFontSize: 17.5,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700, color: b.slate),
                ),
              ),
              if (_isAnswered &&
                  option.toLowerCase() == widget.word.term.toLowerCase()) ...[
                const SizedBox(width: 8),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: b.slate,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.check, size: 14, color: b.cardSurface),
                ),
              ],
            ],
          ),
        ),
      );
    }).toList();

    final useSingleColumnOptions = layout.isCompactWidth;
    final optionSpacing = math.min(layout.gutter, 14.0);

    final supportingPane = Column(
      key: const ValueKey('cloze-options-pane'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdaptiveText.label(
          isFreeText ? l10n.clozeTypeMissingWord : l10n.clozeChooseExact,
          maxLines: 2,
          softWrap: true,
          minFontSize: 10.0,
          maxFontSize: 12.5,
          style: t.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: b.slate.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 10),
        if (isFreeText) ...[
          TextField(
            key: const ValueKey('cloze-freetext-input'),
            controller: _textController,
            enabled: !_isAnswered,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: _isAnswered
                ? null
                : (value) {
                    if (value.trim().isNotEmpty) _validateSelection(value);
                  },
            decoration: InputDecoration(
              hintText: l10n.clozeAnswerHint,
              filled: true,
              fillColor: b.cardSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: b.slate, width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: b.slate, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: b.slate, width: 2.0),
              ),
            ),
          ),
          if (_usedHint) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: b.pastelYellow.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: b.slate, width: 1.2),
              ),
              child: AdaptiveText.body(
                l10n.clozeHintPattern(_buildHintMask(widget.word.term)),
                minFontSize: 12.0,
                maxFontSize: 15.0,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: b.slate,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          AdaptiveActionButtons(
            stretchOnWide: true,
            minWideWidth: 220.0,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('cloze-hint-btn'),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: b.slate, width: 1.2),
                  foregroundColor: b.slate,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                onPressed: (_isAnswered || _usedHint)
                    ? null
                    : () => setState(() => _usedHint = true),
                icon: const Icon(Icons.lightbulb_outline, size: 18),
                label: AdaptiveText.label(
                  l10n.clozeShowHint,
                  minFontSize: 11.0,
                  maxFontSize: 14.0,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: b.slate,
                  ),
                ),
              ),
              FilledButton.icon(
                key: const ValueKey('cloze-submit-btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: b.slate,
                  foregroundColor: b.cardSurface,
                  shape: bauhausBorder(radius: 8, color: b.slate),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                onPressed: _isAnswered
                    ? null
                    : () {
                        if (_textController.text.trim().isNotEmpty) {
                          _validateSelection(_textController.text);
                        }
                      },
                icon: const Icon(Icons.check, size: 18),
                label: AdaptiveText.label(
                  l10n.clozeSubmit,
                  minFontSize: 11.0,
                  maxFontSize: 14.0,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: b.cardSurface,
                  ),
                ),
              ),
            ],
          ),
        ] else
          AdaptiveResponsiveGrid(
            key: const ValueKey('cloze-options-grid'),
            minItemWidth: useSingleColumnOptions ? 320.0 : 155.0,
            minColumns: useSingleColumnOptions ? 1 : 2,
            maxColumns: useSingleColumnOptions ? 1 : 2,
            spacing: optionSpacing,
            runSpacing: math.min(layout.gutter, 12.0),
            children: optionTiles,
          ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        vertical: layout.isCompactHeight ? layout.gutter : 14.0,
      ),
      child: AdaptivePageContainer(
        child: AdaptiveSupportingPane(
          supportingFraction: 0.46,
          minSupportingWidth: 280.0,
          maxSupportingWidth: 480.0,
          primaryPane: primaryPane,
          supportingPane: supportingPane,
        ),
      ),
    );
  }
}
