import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../../core/widgets/adaptive_bauhaus_dialog.dart';
import '../../settings/application/user_level_controller.dart';
import '../../settings/application/voice_settings_controller.dart';
import '../../settings/domain/cefr_level.dart';
import '../../settings/domain/voice_settings.dart';
import '../../settings/presentation/cefr_l10n.dart';
import '../../vocabulary/presentation/vocab_enrichment_controller.dart';
import '../application/placement_quiz_service.dart';
import 'placement_quiz_card.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  LearningLanguage _language = LearningLanguage.all.first;
  CefrLevel _level = CefrLevel.a1;
  bool _showQuiz = false;
  CefrLevel? _recommendedLevel;

  /// Le test de positionnement existe par langue : il est proposé seulement
  /// si le corpus de la langue contient des mots (sinon il est ignoré
  /// proprement, Issue 74).
  bool get _quizAvailable =>
      PlacementQuizService.blocks(language: _language.code).isNotEmpty;

  void _onQuizCancelled(CefrLevel? recommended) {
    setState(() {
      _showQuiz = false;
      if (recommended != null) {
        _recommendedLevel = recommended;
        _level = recommended;
      }
    });
  }

  void _selectLanguage(LearningLanguage lang) {
    setState(() {
      _language = lang;
      if (_showQuiz &&
          PlacementQuizService.blocks(language: lang.code).isEmpty) {
        _showQuiz = false;
      }
    });
  }

  Future<void> _complete(CefrLevel level) async {
    ref.read(voiceSettingsProvider.notifier).setLanguage(_language.code);
    await ref.read(userLevelProvider.notifier).setLevel(level);
    ref.invalidate(isLevelOnboardedProvider);
    await ref.read(isLevelOnboardedProvider.future);
    if (mounted) {
      // Pré-remplissage automatique du niveau choisi (idempotent).
      ref.read(vocabEnrichmentProvider.notifier).startAutoEnrichment();
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final isTwoColumns = layout.isExpandedOrLarger;
    final isCompactHeight = layout.isCompactHeight;
    final cardPadding = isCompactHeight
        ? 18.0
        : (layout.isCompactWidth ? 20.0 : 24.0);
    final verticalPadding =
        isCompactHeight ? layout.gutter : math.max(layout.pageMargin, 20.0);

    Widget sectionTitle(String text, {bool withTopPadding = true}) => Padding(
      padding: EdgeInsets.only(
        top: withTopPadding ? (isCompactHeight ? 16 : 22) : 0,
        bottom: 8,
      ),
      child: AdaptiveText.label(
        text,
        maxLines: 2,
        softWrap: true,
        style: t.labelLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: b.slate,
        ),
      ),
    );

    Widget languageCard(LearningLanguage lang) {
      final selected = lang.code == _language.code;
      return Card(
        margin: EdgeInsets.only(bottom: isCompactHeight ? 8 : 10),
        elevation: 0,
        color: selected ? b.pastelBlue.withValues(alpha: 0.18) : b.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? b.pastelBlue : b.lineGrey,
            width: selected ? 2 : 1.5,
          ),
        ),
        child: ListTile(
          dense: isCompactHeight,
          visualDensity:
              isCompactHeight ? VisualDensity.compact : VisualDensity.standard,
          onTap: () => _selectLanguage(lang),
          leading: Text(
            lang.flag,
            style: t.titleLarge,
          ),
          title: AdaptiveText.title(
            learningLanguageName(l10n, lang.code),
            minFontSize: 13.0,
            maxFontSize: 18.0,
            style: t.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: b.slate,
            ),
          ),
          trailing: selected
              ? Icon(Icons.check_circle, color: b.pastelBlue)
              : null,
        ),
      );
    }

    Widget buildHeader() => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdaptiveText.headline(
          l10n.onboardingWelcome,
          style: t.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: b.slate,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        ReadableMeasureBox(
          child: AdaptiveText.body(
            l10n.onboardingSubtitle,
            style: t.bodyMedium?.copyWith(
              color: b.slate.withValues(alpha: 0.75),
            ),
            textAlign: TextAlign.center,
          ),
        ),
        SizedBox(height: isCompactHeight ? 12 : 16),
        const BauhausRule(),
      ],
    );

    Widget buildLanguageColumn({bool withTopPadding = true}) => Column(
      key: const ValueKey('onboarding-language-column'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sectionTitle(
          l10n.onboardingLearnedLanguageSection,
          withTopPadding: withTopPadding,
        ),
        for (final lang in LearningLanguage.all) languageCard(lang),
      ],
    );

    Widget buildLevelAndActionsColumn({bool withTopPadding = true}) => Column(
      key: const ValueKey('onboarding-level-column'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sectionTitle(
          l10n.onboardingStartingLevelSection,
          withTopPadding: withTopPadding,
        ),
        if (_recommendedLevel != null)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: b.pastelBlue.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: b.pastelBlue),
            ),
            child: Row(
              children: [
                Icon(Icons.emoji_events, size: 18, color: b.pastelBlue),
                const SizedBox(width: 8),
                Expanded(
                  child: AdaptiveText.body(
                    l10n.onboardingRecommendedLevel(_recommendedLevel!.code),
                    minFontSize: 11.0,
                    maxFontSize: 14.0,
                    style: t.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: b.slate,
                    ),
                  ),
                ),
              ],
            ),
          ),
        RadioGroup<CefrLevel>(
          groupValue: _level,
          onChanged: (val) {
            if (val != null) setState(() => _level = val);
          },
          child: Column(
            children: [
              for (final lvl in CefrLevel.values)
                Material(
                  type: MaterialType.transparency,
                  child: RadioListTile<CefrLevel>(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    title: AdaptiveText.body(
                      cefrLevelLabel(l10n, lvl),
                      minFontSize: 12.0,
                      maxFontSize: 15.0,
                      style: t.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: b.slate,
                      ),
                    ),
                    subtitle: AdaptiveText.body(
                      cefrLevelDescription(l10n, lvl),
                      minFontSize: 11.0,
                      maxFontSize: 13.0,
                      style: t.bodySmall?.copyWith(
                        color: b.slate.withValues(alpha: 0.7),
                      ),
                    ),
                    value: lvl,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AdaptiveText.title(
          l10n.onboardingLearningSummary(
            learningLanguageName(l10n, _language.code),
            _level.code,
          ),
          minFontSize: 13.0,
          maxFontSize: 17.0,
          style: t.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: b.pastelBlue,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: isCompactHeight ? 14 : 20),
        if (_quizAvailable)
          AdaptiveActionButtons(
            stretchOnWide: true,
            minWideWidth: 280.0,
            children: [
              OutlinedButton(
                onPressed: () => setState(() => _showQuiz = true),
                child: AdaptiveText.label(
                  l10n.onboardingIDontKnow,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: b.slate),
                ),
              ),
              FilledButton(
                onPressed: () => _complete(_level),
                child: AdaptiveText.label(
                  l10n.onboardingStart,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: b.cardSurface),
                ),
              ),
            ],
          )
        else
          FilledButton(
            onPressed: () => _complete(_level),
            child: AdaptiveText.label(
              l10n.onboardingStart,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              style: TextStyle(color: b.cardSurface),
            ),
          ),
      ],
    );

    Widget buildCardContent() {
      if (!isTwoColumns) {
        if (_showQuiz) {
          return PlacementQuizCard(
            key: ValueKey(_language.code),
            language: _language.code,
            onCompleted: _complete,
            onCancelled: _onQuizCancelled,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildHeader(),
            buildLanguageColumn(),
            buildLevelAndActionsColumn(),
          ],
        );
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          buildHeader(),
          SizedBox(height: isCompactHeight ? 14 : 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: buildLanguageColumn(withTopPadding: false),
              ),
              SizedBox(width: layout.gutter),
              Expanded(
                flex: 7,
                child: _showQuiz
                    ? PlacementQuizCard(
                        key: ValueKey(_language.code),
                        language: _language.code,
                        onCompleted: _complete,
                        onCancelled: _onQuizCancelled,
                      )
                    : buildLevelAndActionsColumn(withTopPadding: false),
              ),
            ],
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: b.chalk,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: verticalPadding),
            child: AdaptivePageContainer(
              maxWidth: isTwoColumns ? 960.0 : 520.0,
              child: Container(
                padding: EdgeInsets.all(cardPadding),
                decoration: BoxDecoration(
                  color: b.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: b.slate, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: b.slate,
                      offset: const Offset(4, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: buildCardContent(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
