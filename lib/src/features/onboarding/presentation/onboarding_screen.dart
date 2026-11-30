import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../settings/application/user_level_controller.dart';
import '../../settings/application/voice_settings_controller.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/cefr_level.dart';
import '../../settings/presentation/cefr_l10n.dart';
import '../../settings/domain/voice_settings.dart';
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

    Widget sectionTitle(String text) => Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 8),
          child: Text(
            text,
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
        margin: const EdgeInsets.only(bottom: 10),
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
          onTap: () => setState(() => _language = lang),
          leading: Text(
            lang.flag,
            style: const TextStyle(fontSize: 22),
          ),
          title: Text(
            learningLanguageName(l10n, lang.code),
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

    return Scaffold(
      backgroundColor: b.chalk,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.all(24),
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
              child: _showQuiz
                  ? PlacementQuizCard(
                      language: _language.code,
                      onCompleted: _complete,
                      onCancelled: _onQuizCancelled,
                    )
                  : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.onboardingWelcome,
                    style: t.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: b.slate,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.onboardingSubtitle,
                    style: t.bodyMedium?.copyWith(
                      color: b.slate.withValues(alpha: 0.75),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  const BauhausRule(),
                  sectionTitle(l10n.onboardingLearnedLanguageSection),
                  for (final lang in LearningLanguage.all) languageCard(lang),
                  sectionTitle(l10n.onboardingStartingLevelSection),
                  if (_recommendedLevel != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: b.pastelBlue.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: b.pastelBlue),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.emoji_events,
                              size: 18, color: b.pastelBlue),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.onboardingRecommendedLevel(_recommendedLevel!.code),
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
                              title: Text(
                                cefrLevelLabel(l10n, lvl),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                cefrLevelDescription(l10n, lvl),
                                style: TextStyle(
                                  fontSize: 12,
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
                  Text(
                    l10n.onboardingLearningSummary(
                        learningLanguageName(l10n, _language.code),
                        _level.code),
                    style: t.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: b.pastelBlue,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  if (_quizAvailable)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _showQuiz = true),
                            child: Text(l10n.onboardingIDontKnow),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => _complete(_level),
                            child: Text(l10n.onboardingStart),
                          ),
                        ),
                      ],
                    )
                  else
                    FilledButton(
                      onPressed: () => _complete(_level),
                      child: Text(l10n.onboardingStart),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
