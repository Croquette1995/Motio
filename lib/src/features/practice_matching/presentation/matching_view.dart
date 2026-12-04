import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../vocabulary/domain/word.dart';

enum MatchingCardType { term, translation }

class MatchingResult {
  final Map<int, int> mistakeCountsByWordId;

  const MatchingResult({this.mistakeCountsByWordId = const {}});

  bool hasErrorFor(int wordId) => (mistakeCountsByWordId[wordId] ?? 0) > 0;
  int mistakesFor(int wordId) => mistakeCountsByWordId[wordId] ?? 0;
}

class MatchingCardItem {
  final int id;
  final int wordId;
  final String text;
  final MatchingCardType type;
  bool isMatched;
  bool isSelected;
  bool isError;

  MatchingCardItem({
    required this.id,
    required this.wordId,
    required this.text,
    required this.type,
    this.isMatched = false,
    this.isSelected = false,
    this.isError = false,
  });
}

class MatchingPracticeView extends StatefulWidget {
  final List<Word> words;
  final int pairCount; // 4, 6 or 8
  final VoidCallback? onComplete;
  final ValueChanged<MatchingResult>? onCompleteWithResult;
  final String? sourceLanguageLabel;
  final String? targetLanguageLabel;

  const MatchingPracticeView({
    super.key,
    required this.words,
    this.pairCount = 6,
    this.onComplete,
    this.onCompleteWithResult,
    this.sourceLanguageLabel,
    this.targetLanguageLabel,
  });

  @override
  State<MatchingPracticeView> createState() => _MatchingPracticeViewState();
}

class _MatchingPracticeViewState extends State<MatchingPracticeView> {
  late List<MatchingCardItem> _leftCards;
  late List<MatchingCardItem> _rightCards;
  MatchingCardItem? _firstSelected;
  bool _isProcessing = false;
  int _matchedPairs = 0;
  final Map<int, int> _mistakeCounts = {};

  @override
  void initState() {
    super.initState();
    _initializeCards();
  }

  void _initializeCards() {
    final effectiveCount = math.min(widget.pairCount, widget.words.length);
    final selectedWords = (List<Word>.from(
      widget.words,
    )..shuffle()).take(effectiveCount).toList();

    _leftCards = [];
    _rightCards = [];
    int idCounter = 0;

    for (final word in selectedWords) {
      _leftCards.add(
        MatchingCardItem(
          id: idCounter++,
          wordId: word.id,
          text: word.term,
          type: MatchingCardType.term,
        ),
      );
      _rightCards.add(
        MatchingCardItem(
          id: idCounter++,
          wordId: word.id,
          text: word.translation,
          type: MatchingCardType.translation,
        ),
      );
    }

    _leftCards.shuffle();
    _rightCards.shuffle();
    _firstSelected = null;
    _isProcessing = false;
    _matchedPairs = 0;
    _mistakeCounts.clear();
  }

  void _handleCardTap(MatchingCardItem card) async {
    if (_isProcessing || card.isMatched || card.isSelected) return;

    setState(() {
      card.isSelected = true;
    });

    if (_firstSelected == null) {
      _firstSelected = card;
    } else {
      _isProcessing = true;
      final first = _firstSelected!;
      final isMatch = first.wordId == card.wordId && first.type != card.type;

      if (isMatch) {
        await Future.delayed(const Duration(milliseconds: 250));
        if (!mounted) return;
        setState(() {
          first.isMatched = true;
          card.isMatched = true;
          first.isSelected = false;
          card.isSelected = false;
          _firstSelected = null;
          _isProcessing = false;
          _matchedPairs++;
        });

        final targetPairs = _leftCards.length;
        if (_matchedPairs >= targetPairs) {
          widget.onComplete?.call();
          widget.onCompleteWithResult?.call(
            MatchingResult(
              mistakeCountsByWordId: Map<int, int>.unmodifiable(_mistakeCounts),
            ),
          );
        }
      } else {
        setState(() {
          first.isError = true;
          card.isError = true;
          _mistakeCounts[first.wordId] = (_mistakeCounts[first.wordId] ?? 0) + 1;
          if (card.wordId != first.wordId) {
            _mistakeCounts[card.wordId] = (_mistakeCounts[card.wordId] ?? 0) + 1;
          }
        });
        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        setState(() {
          first.isSelected = false;
          card.isSelected = false;
          first.isError = false;
          card.isError = false;
          _firstSelected = null;
          _isProcessing = false;
        });
      }
    }
  }

  Widget _buildCardTile(MatchingCardItem card, {required bool isCompactHeight}) {
    final b = context.bauhaus;

    Color bgColor;
    Color textColor;
    if (card.isError) {
      bgColor = b.pastelRed.withValues(alpha: 0.45);
      textColor = b.slate;
    } else if (card.isMatched) {
      bgColor = b.pastelMint;
      textColor = b.slate.withValues(alpha: 0.6);
    } else if (card.isSelected) {
      bgColor = b.pastelYellow;
      textColor = b.slate;
    } else {
      bgColor = b.cardSurface;
      textColor = b.slate;
    }

    return GestureDetector(
      onTap: () => _handleCardTap(card),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        constraints: BoxConstraints(minHeight: isCompactHeight ? 42.0 : 50.0),
        padding: EdgeInsets.symmetric(
          horizontal: 10,
          vertical: isCompactHeight ? 9 : 13,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: b.slate,
            width: card.isSelected ? 2.0 : 1.2,
          ),
          boxShadow: card.isMatched
              ? []
              : [
                  BoxShadow(
                    color: b.slate,
                    offset: const Offset(2, 2),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: AdaptiveText.body(
          card.text,
          minFontSize: 11.5,
          maxFontSize: 15.5,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: textColor,
            decoration: card.isMatched ? TextDecoration.lineThrough : null,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final totalPairs = _leftCards.length;

    final isCompactHeight = layout.isCompactHeight;
    final columnGap = math.min(layout.gutter, 20.0);
    final sideGap = math.min(layout.gutter, 10.0);
    final sideMaxColumns = (isCompactHeight || layout.isExpandedOrLarger)
        ? 2
        : 1;

    return AdaptivePageContainer(
      maxWidth: 880.0,
      child: Column(
        key: const ValueKey('matching-board-container'),
        children: [
          Padding(
            padding: EdgeInsets.only(
              top: isCompactHeight ? 2.0 : 6.0,
              bottom: isCompactHeight ? 2.0 : 6.0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: AdaptiveText.label(
                    l10n.matchingPairsCounter(_matchedPairs, totalPairs),
                    maxLines: 2,
                    softWrap: true,
                    minFontSize: 10.0,
                    maxFontSize: 13.0,
                    style: t.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: b.slate,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: isCompactHeight
                      ? VisualDensity.compact
                      : VisualDensity.standard,
                  icon: const Icon(Icons.refresh, size: 20),
                  tooltip: l10n.matchingReset,
                  onPressed: () => setState(_initializeCards),
                ),
              ],
            ),
          ),

          // Headers for Columns
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: isCompactHeight ? 6 : 8,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: b.pastelBlue,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: b.slate, width: 1.2),
                  ),
                  child: AdaptiveText.label(
                    widget.sourceLanguageLabel ?? l10n.matchingEnglish,
                    maxLines: 1,
                    minFontSize: 10.0,
                    maxFontSize: 13.5,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: b.slate,
                    ),
                  ),
                ),
              ),
              SizedBox(width: columnGap),
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: isCompactHeight ? 6 : 8,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: b.pastelYellow,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: b.slate, width: 1.2),
                  ),
                  child: AdaptiveText.label(
                    widget.targetLanguageLabel ?? l10n.matchingFrench,
                    maxLines: 1,
                    minFontSize: 10.0,
                    maxFontSize: 13.5,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: b.slate,
                    ),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: isCompactHeight ? 8 : 12),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 14.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Column (Source Terms)
                  Expanded(
                    key: const ValueKey('matching-left-column'),
                    child: AdaptiveResponsiveGrid(
                      minItemWidth: 135.0,
                      minColumns: 1,
                      maxColumns: sideMaxColumns,
                      spacing: sideGap,
                      runSpacing: sideGap,
                      children: _leftCards
                          .map(
                            (card) => _buildCardTile(
                              card,
                              isCompactHeight: isCompactHeight,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  SizedBox(width: columnGap),
                  // Right Column (Translations)
                  Expanded(
                    key: const ValueKey('matching-right-column'),
                    child: AdaptiveResponsiveGrid(
                      minItemWidth: 135.0,
                      minColumns: 1,
                      maxColumns: sideMaxColumns,
                      spacing: sideGap,
                      runSpacing: sideGap,
                      children: _rightCards
                          .map(
                            (card) => _buildCardTile(
                              card,
                              isCompactHeight: isCompactHeight,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
