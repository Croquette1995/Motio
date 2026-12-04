import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../../core/widgets/adaptive_bauhaus_dialog.dart';
import '../../vocabulary/domain/word.dart';
import 'canvas_controller.dart';
import 'digital_ink_providers.dart';
import 'tracing_painter.dart';

class CanvasPracticeView extends ConsumerStatefulWidget {
  final Word word;
  final ValueChanged<bool>? onSelfEvaluation;
  final void Function(bool isSuccess, {bool usedHint})? onEvaluated;

  const CanvasPracticeView({
    super.key,
    required this.word,
    this.onSelfEvaluation,
    this.onEvaluated,
  });

  @override
  ConsumerState<CanvasPracticeView> createState() => _CanvasPracticeViewState();
}

class _CanvasPracticeViewState extends ConsumerState<CanvasPracticeView> {
  late final CanvasController _controller;
  Timer? _autoAdvanceTimer;
  bool _hasValidated = false;

  void _emitEvaluation(bool isSuccess) {
    final usedHint = isSuccess && _controller.state.showWatermark;
    widget.onSelfEvaluation?.call(isSuccess);
    widget.onEvaluated?.call(isSuccess, usedHint: usedHint);
  }

  @override
  void initState() {
    super.initState();
    _controller = CanvasController();
    _controller.addListener(_handleStateChange);
  }

  void _handleStateChange() {
    final state = _controller.state;
    if (state.isMatch == true && !_hasValidated) {
      _hasValidated = true;
      debugPrint(
        '[CanvasPracticeView] isMatch is true for "${widget.word.term}". Revealing card and auto-advancing in 1200ms...',
      );
      _controller.revealAnswer();
      _autoAdvanceTimer?.cancel();
      _autoAdvanceTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted) {
          debugPrint(
            '[CanvasPracticeView] Auto-advancing via onSelfEvaluation(true)...',
          );
          _emitEvaluation(true);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant CanvasPracticeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.id != widget.word.id) {
      _autoAdvanceTimer?.cancel();
      _hasValidated = false;
      _controller.resetForNewCard();
    }
  }

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    _controller.removeListener(_handleStateChange);
    _controller.dispose();
    super.dispose();
  }

  String _formatMaskedSentence(String sentence, String term) {
    final pattern = RegExp(RegExp.escape(term), caseSensitive: false);
    return sentence.replaceAll(pattern, '_______');
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final inkService = ref.watch(digitalInkServiceProvider);
    _controller.strokeColor = b.slate;

    final useHorizontalSplit =
        layout.isCompactHeight || layout.isExpandedOrLarger;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final state = _controller.state;
        final maskedSentence = _formatMaskedSentence(
          widget.word.contextSentence,
          widget.word.term,
        );

        final promptCard = Container(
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
          padding: EdgeInsets.all(layout.isCompactHeight ? 12.0 : 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              SizedBox(height: layout.isCompactHeight ? 8 : 12),
              ReadableMeasureBox(
                alignment: Alignment.centerLeft,
                child: AdaptiveText.title(
                  state.isRevealed
                      ? widget.word.contextSentence
                      : maskedSentence,
                  minFontSize: 14.5,
                  maxFontSize: 19.0,
                  style: t.titleMedium?.copyWith(
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: b.slate,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              AdaptiveText.body(
                l10n.canvasTranslation(widget.word.translation),
                minFontSize: 12.5,
                maxFontSize: 15.5,
                style: t.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w500,
                  color: b.slate.withValues(alpha: 0.75),
                ),
              ),
              if (state.isRevealed) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: b.pastelMint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: b.slate, width: 1.2),
                  ),
                  child: AdaptiveText.label(
                    l10n.canvasTargetWord(widget.word.term.toUpperCase()),
                    maxLines: 2,
                    softWrap: true,
                    textAlign: TextAlign.center,
                    minFontSize: 12.0,
                    maxFontSize: 16.0,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: b.slate,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );

        final drawingSurface = Container(
          key: const ValueKey('canvas-drawing-pane'),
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
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: GestureDetector(
              onPanStart: (details) =>
                  _controller.onPanStart(details.localPosition),
              onPanUpdate: (details) =>
                  _controller.onPanUpdate(details.localPosition),
              onPanEnd: (_) => _controller.onPanEnd(),
              child: CustomPaint(
                painter: TracingPainter(
                  strokes: state.strokes,
                  currentStroke: state.currentStroke,
                  watermarkWord: widget.word.term,
                  showWatermark: state.showWatermark,
                  watermarkColor: b.slate.withValues(alpha: 0.15),
                  lineColor: b.lineGrey,
                ),
                size: Size.infinite,
              ),
            ),
          ),
        );

        Widget? feedbackBanner;
        if (state.isRecognizing) {
          feedbackBanner = Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: b.pastelYellow.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: b.slate, width: 1.2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: b.slate,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: AdaptiveText.body(
                    l10n.canvasAnalyzing,
                    minFontSize: 12.0,
                    maxFontSize: 14.5,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: b.slate,
                    ),
                  ),
                ),
              ],
            ),
          );
        } else if (state.isMatch != null) {
          feedbackBanner = Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: state.isMatch!
                  ? b.pastelMint
                  : b.pastelRed.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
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
              children: [
                Icon(
                  state.isMatch! ? Icons.check_circle : Icons.cancel,
                  color: b.slate,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AdaptiveText.body(
                        state.isMatch!
                            ? l10n.canvasRecognizedMatch(
                                state.recognizedText ?? '',
                              )
                            : l10n.canvasRecognizedMismatch(
                                (state.recognizedText ?? '').isEmpty
                                    ? l10n.canvasNotRecognized
                                    : state.recognizedText!,
                              ),
                        minFontSize: 12.0,
                        maxFontSize: 14.5,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: b.slate,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AdaptiveText.body(
                        state.isMatch!
                            ? l10n.canvasAutoAdvance
                            : l10n.canvasExpected(widget.word.term),
                        minFontSize: 11.5,
                        maxFontSize: 13.5,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: b.slate.withValues(alpha: 0.85),
                        ),
                      ),
                      if (!state.isMatch! && state.candidates.length > 1) ...[
                        const SizedBox(height: 4),
                        AdaptiveText.body(
                          l10n.canvasSuggestions(
                            state.candidates.take(3).join(', '),
                          ),
                          minFontSize: 11.0,
                          maxFontSize: 13.0,
                          style: TextStyle(
                            fontStyle: FontStyle.italic,
                            color: b.slate.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (state.isMatch!)
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: b.slate,
                        foregroundColor: b.cardSurface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        _autoAdvanceTimer?.cancel();
                        _emitEvaluation(true);
                      },
                      child: AdaptiveText.label(
                        l10n.canvasContinue,
                        minFontSize: 10.5,
                        maxFontSize: 12.5,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: b.cardSurface,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }

        final controlsSection = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: b.slate, width: 1.2),
                    foregroundColor: b.slate,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  onPressed: () {
                    _autoAdvanceTimer?.cancel();
                    _hasValidated = false;
                    _controller.clearCanvas();
                  },
                  icon: const Icon(Icons.clear, size: 18),
                  label: AdaptiveText.label(
                    l10n.canvasClear,
                    minFontSize: 11.0,
                    maxFontSize: 14.0,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: b.slate,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: b.slate, width: 1.2),
                    foregroundColor: b.slate,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  onPressed: _controller.toggleWatermark,
                  icon: Icon(
                    state.showWatermark
                        ? Icons.visibility_off
                        : Icons.visibility,
                    size: 18,
                  ),
                  label: AdaptiveText.label(
                    state.showWatermark ? l10n.canvasHide : l10n.canvasTracing,
                    minFontSize: 11.0,
                    maxFontSize: 14.0,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: b.slate,
                    ),
                  ),
                ),
                if (inkService.isPlatformSupported)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: b.pastelYellow,
                      side: BorderSide(color: b.slate, width: 1.2),
                      foregroundColor: b.slate,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    onPressed: (state.strokes.isEmpty || state.isRecognizing)
                        ? null
                        : () {
                            debugPrint(
                              '[CanvasPracticeView] User tapped VÉRIFIER for "${widget.word.term}"',
                            );
                            _controller.recognizeHandwriting(
                              inkService,
                              widget.word.term,
                              languageCode: widget.word.language,
                            );
                          },
                    icon: state.isRecognizing
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: b.slate,
                            ),
                          )
                        : const Icon(Icons.draw, size: 18),
                    label: AdaptiveText.label(
                      state.isRecognizing
                          ? l10n.canvasAnalyzingShort
                          : l10n.canvasCheck,
                      minFontSize: 11.0,
                      maxFontSize: 14.0,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: b.slate,
                      ),
                    ),
                  ),
                if (!state.isRevealed)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: b.slate,
                      foregroundColor: b.cardSurface,
                      shape: bauhausBorder(radius: 8, color: b.slate),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    onPressed: _controller.revealAnswer,
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: AdaptiveText.label(
                      l10n.canvasReveal,
                      minFontSize: 11.0,
                      maxFontSize: 14.0,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: b.cardSurface,
                      ),
                    ),
                  ),
              ],
            ),
            if (state.isRevealed) ...[
              if (state.showWatermark) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: b.pastelYellow.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: b.slate, width: 1),
                  ),
                  child: AdaptiveText.body(
                    l10n.canvasUsedTracingHint,
                    textAlign: TextAlign.center,
                    minFontSize: 11.0,
                    maxFontSize: 13.0,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: b.slate,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              AdaptiveActionButtons(
                stretchOnWide: true,
                minWideWidth: 250.0,
                spacing: math.min(layout.gutter, 14.0),
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: b.pastelRed,
                      foregroundColor: b.slate,
                      side: BorderSide(color: b.slate, width: 1.5),
                      shape: bauhausBorder(radius: 8, color: b.slate),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                    ),
                    onPressed: () => _emitEvaluation(false),
                    icon: const Icon(Icons.close, size: 20),
                    label: AdaptiveText.label(
                      l10n.canvasToReview,
                      minFontSize: 11.0,
                      maxFontSize: 14.5,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: b.slate,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: b.pastelMint,
                      foregroundColor: b.slate,
                      side: BorderSide(color: b.slate, width: 1.5),
                      shape: bauhausBorder(radius: 8, color: b.slate),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                    ),
                    onPressed: () => _emitEvaluation(true),
                    icon: const Icon(Icons.check, size: 20),
                    label: AdaptiveText.label(
                      l10n.canvasMemorized,
                      minFontSize: 11.0,
                      maxFontSize: 14.5,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: b.slate,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );

        return AdaptivePageContainer(
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: layout.isCompactHeight ? 6.0 : 10.0,
            ),
            child: useHorizontalSplit
                ? LayoutBuilder(
                    key: const ValueKey('canvas-split-layout'),
                    builder: (context, constraints) {
                      final gutter = layout.gutter;
                      final availableWidth = constraints.hasBoundedWidth
                          ? constraints.maxWidth
                          : layout.width;
                      final maxSafeLeft = math.max(
                        220.0,
                        availableWidth - gutter - 260.0,
                      );
                      final leftWidth = math.min(
                        (availableWidth * 0.42).clamp(260.0, 440.0),
                        maxSafeLeft,
                      );

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            key: const ValueKey('canvas-prompt-pane'),
                            width: leftWidth,
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  promptCard,
                                  if (feedbackBanner != null) ...[
                                    const SizedBox(height: 10),
                                    feedbackBanner,
                                  ],
                                  const SizedBox(height: 12),
                                  controlsSection,
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: gutter),
                          Expanded(child: drawingSurface),
                        ],
                      );
                    },
                  )
                : Column(
                    key: const ValueKey('canvas-stacked-layout'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      promptCard,
                      const SizedBox(height: 10),
                      Expanded(child: drawingSurface),
                      if (feedbackBanner != null) ...[
                        const SizedBox(height: 10),
                        feedbackBanner,
                      ],
                      const SizedBox(height: 12),
                      controlsSection,
                    ],
                  ),
          ),
        );
      },
    );
  }
}
