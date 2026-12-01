import 'package:flutter/material.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../../core/widgets/adaptive_bauhaus_dialog.dart';
import '../../settings/domain/cefr_level.dart';
import '../../settings/presentation/cefr_l10n.dart';
import '../application/placement_quiz_service.dart';

/// Test de positionnement intégré à l'onboarding : le quiz présente les mots
/// niveau par niveau, du plus courant au plus rare, et s'arrête dès qu'un
/// niveau n'est plus reconnu à 60 %.
class PlacementQuizCard extends StatefulWidget {
  const PlacementQuizCard({
    super.key,
    required this.language,
    required this.onCompleted,
    required this.onCancelled,
  });

  /// Langue apprise choisie à l'onboarding : le corpus du test est extrait
  /// des seeds de cette langue (Issue 74).
  final String language;

  /// Appelé quand l'utilisateur valide le niveau recommandé ou passe le test.
  final ValueChanged<CefrLevel> onCompleted;

  /// Appelé quand l'utilisateur revient au formulaire ; le niveau proposé
  /// (si le test a abouti) pré-sélectionne l'écran de confirmation.
  final ValueChanged<CefrLevel?> onCancelled;

  @override
  State<PlacementQuizCard> createState() => _PlacementQuizCardState();
}

class _PlacementQuizCardState extends State<PlacementQuizCard> {
  late final List<List<PlacementQuizWord>> _blocks;
  int _blockIndex = 0;
  int _wordIndex = 0;
  final Map<CefrLevel, int> _knownByLevel = {};
  CefrLevel? _recommendation;

  @override
  void initState() {
    super.initState();
    _blocks = PlacementQuizService.blocks(language: widget.language);
  }

  List<PlacementQuizWord> get _currentBlock => _blocks[_blockIndex];

  PlacementQuizWord get _currentWord => _currentBlock[_wordIndex];

  void _answer(bool known) {
    final level = _currentWord.level;
    if (known) {
      _knownByLevel[level] = (_knownByLevel[level] ?? 0) + 1;
    }
    if (_wordIndex + 1 < _currentBlock.length) {
      setState(() => _wordIndex++);
      return;
    }
    final total = _currentBlock.length;
    final ratio = total == 0 ? 0.0 : (_knownByLevel[level] ?? 0) / total;
    final passed = ratio >= PlacementQuizService.requiredRecognitionRate;
    if (passed && _blockIndex + 1 < _blocks.length) {
      setState(() {
        _blockIndex++;
        _wordIndex = 0;
      });
      return;
    }
    setState(() {
      _recommendation = PlacementQuizService.recommendLevel(
        _knownByLevel,
        language: widget.language,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final isCompactHeight = context.layout.isCompactHeight;

    if (_recommendation != null) {
      final rec = _recommendation!;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdaptiveText.label(
            l10n.placementRecommendedLevel,
            maxLines: 2,
            softWrap: true,
            style: t.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: b.slate,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          AdaptiveText.metric(
            rec.code,
            minFontSize: 24.0,
            maxFontSize: 40.0,
            style: t.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: b.pastelBlue,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          AdaptiveText.title(
            cefrLevelLabel(l10n, rec),
            style: t.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: b.slate,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: isCompactHeight ? 14 : 20),
          AdaptiveActionButtons(
            stretchOnWide: true,
            minWideWidth: 380.0,
            children: [
              OutlinedButton(
                onPressed: () => widget.onCancelled(rec),
                child: AdaptiveText.label(
                  l10n.placementChooseOtherLevel,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: b.slate),
                ),
              ),
              FilledButton(
                onPressed: () => widget.onCompleted(rec),
                child: AdaptiveText.label(
                  l10n.placementUseLevel,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: b.cardSurface),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: AdaptiveText.label(
                l10n.placementTitle,
                maxLines: 2,
                softWrap: true,
                style: t.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: b.slate,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => widget.onCompleted(CefrLevel.a1),
              child: AdaptiveText.label(
                l10n.placementSkip,
                style: TextStyle(color: b.slate),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        AdaptiveText.body(
          l10n.placementProgress(
            _currentWord.level.code,
            _wordIndex + 1,
            _currentBlock.length,
          ),
          minFontSize: 11.0,
          maxFontSize: 14.0,
          style: t.bodySmall?.copyWith(
            color: b.slate.withValues(alpha: 0.7),
          ),
        ),
        SizedBox(height: isCompactHeight ? 12 : 16),
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            vertical: isCompactHeight ? 18 : 28,
            horizontal: 16,
          ),
          decoration: BoxDecoration(
            color: b.chalk,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: b.lineGrey),
          ),
          child: Column(
            children: [
              AdaptiveText.headline(
                _currentWord.term,
                style: t.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: b.slate,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              AdaptiveText.body(
                l10n.placementDoYouKnowWord,
                style: t.bodyMedium?.copyWith(
                  color: b.slate.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        SizedBox(height: isCompactHeight ? 14 : 20),
        AdaptiveActionButtons(
          stretchOnWide: true,
          minWideWidth: 280.0,
          children: [
            OutlinedButton(
              onPressed: () => _answer(false),
              child: AdaptiveText.label(
                l10n.placementDontKnow,
                maxLines: 2,
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(color: b.slate),
              ),
            ),
            FilledButton(
              onPressed: () => _answer(true),
              child: AdaptiveText.label(
                l10n.placementKnow,
                maxLines: 2,
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(color: b.cardSurface),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
