import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../../core/widgets/adaptive_bauhaus_dialog.dart';
import '../../vocabulary/application/category_progress_service.dart';
import '../../vocabulary/presentation/vocabulary_controller.dart';
import '../application/learned_language_controller.dart';
import '../application/learning_reset_service.dart';
import '../application/level_unlock_controller.dart';
import '../application/level_up_suggestion_controller.dart';
import '../application/user_level_controller.dart';
import 'settings_l10n.dart';

/// Dialogue « Recommencer » en deux étapes :
/// 1. choix explicite de ce qui est réinitialisé (cases à cocher) ;
/// 2. récapitulatif avant l'étape finale, annulable à tout instant.
class LearningResetDialog extends ConsumerStatefulWidget {
  const LearningResetDialog({super.key});

  static Future<void> show(BuildContext context) => showDialog<void>(
        context: context,
        builder: (_) => const LearningResetDialog(),
      );

  @override
  ConsumerState<LearningResetDialog> createState() =>
      _LearningResetDialogState();
}

class _LearningResetDialogState extends ConsumerState<LearningResetDialog> {
  bool _showFinalConfirmation = false;
  bool _resetProgress = true;
  bool _deleteTatoebaWords = false;
  bool _relaunchOnboarding = true;
  bool _running = false;

  LearningResetOptions get _options => LearningResetOptions(
        resetProgress: _resetProgress,
        deleteTatoebaWords: _deleteTatoebaWords,
        relaunchOnboarding: _relaunchOnboarding,
      );

  bool get _hasSelection => _options.hasAnyAction;

  Future<void> _runReset() async {
    setState(() => _running = true);
    final l10n = AppLocalizations.of(context);
    final options = _options;
    final navigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final router = GoRouter.maybeOf(context);

    // Reset scopé par langue apprise (Issue 74) : les autres langues
    // conservent leur progression et leur niveau.
    final language = ref.read(learnedLanguageProvider).code;
    final summary = await ref
        .read(learningResetServiceProvider)
        .reset(options: options, language: language);

    if (options.relaunchOnboarding) {
      await ref.read(userLevelProvider.notifier).reset();
      await ref
          .read(learningResetServiceProvider)
          .clearUnlocks(language: language);
    }
    ref.invalidate(allWordsProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(wordProgressMapProvider);
    ref.invalidate(levelCategoryProgressProvider);
    ref.invalidate(levelUnlockStateProvider);
    ref.invalidate(levelUpSuggestionStateProvider);
    ref.invalidate(isLevelOnboardedProvider);

    navigator.pop();

    if (options.relaunchOnboarding) {
      router?.go('/onboarding');
    } else {
      messenger?.showSnackBar(
        SnackBar(content: Text(learningResetSummaryMessage(l10n, summary))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    Widget checkboxTile(
      String title,
      String subtitle,
      bool value,
      ValueChanged<bool?> onChanged,
    ) {
      return CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        visualDensity: VisualDensity.compact,
        minVerticalPadding: 2,
        controlAffinity: ListTileControlAffinity.leading,
        title: AdaptiveText.body(
          title,
          minFontSize: 12.0,
          maxFontSize: 14.0,
          style: TextStyle(fontWeight: FontWeight.w700, color: b.slate),
        ),
        subtitle: AdaptiveText.label(
          subtitle,
          maxLines: 3,
          softWrap: true,
          minFontSize: 10.0,
          maxFontSize: 12.0,
          style: TextStyle(
            fontWeight: FontWeight.w400,
            letterSpacing: 0.1,
            color: b.slate.withValues(alpha: 0.72),
          ),
        ),
        value: value,
        onChanged: _running ? null : onChanged,
      );
    }

    final content = ReadableMeasureBox(
      alignment: Alignment.centerLeft,
      child: _showFinalConfirmation
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdaptiveText.body(
                  l10n.settingsResetRecapTitle,
                  style: t.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
                const SizedBox(height: 10),
                if (_resetProgress)
                  _recapRow(context, Icons.spa, l10n.settingsResetRecapProgress),
                if (_deleteTatoebaWords)
                  _recapRow(
                    context,
                    Icons.delete_outline,
                    l10n.settingsResetRecapTatoeba,
                  ),
                if (_relaunchOnboarding)
                  _recapRow(
                    context,
                    Icons.school,
                    l10n.settingsResetRecapOnboarding,
                  ),
                const SizedBox(height: 12),
                AdaptiveText.body(
                  l10n.settingsResetIrreversible,
                  minFontSize: 11.0,
                  maxFontSize: 15.0,
                  style: t.bodySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.pastelRed,
                  ),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdaptiveText.body(
                  l10n.settingsResetIntro,
                  minFontSize: 11.0,
                  maxFontSize: 15.0,
                  style: t.bodySmall?.copyWith(height: 1.4, color: b.slate),
                ),
                const SizedBox(height: 8),
                checkboxTile(
                  l10n.settingsResetProgressTitle,
                  l10n.settingsResetProgressSubtitle,
                  _resetProgress,
                  (v) => setState(() => _resetProgress = v ?? false),
                ),
                checkboxTile(
                  l10n.settingsResetTatoebaTitle,
                  l10n.settingsResetTatoebaSubtitle,
                  _deleteTatoebaWords,
                  (v) => setState(() => _deleteTatoebaWords = v ?? false),
                ),
                checkboxTile(
                  l10n.settingsResetOnboardingTitle,
                  l10n.settingsResetOnboardingSubtitle,
                  _relaunchOnboarding,
                  (v) => setState(() => _relaunchOnboarding = v ?? false),
                ),
              ],
            ),
    );

    final titleWidget = _showFinalConfirmation
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 20,
                  color: b.pastelYellow,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AdaptiveText.title(
                  l10n.settingsResetFinalTitle,
                  style: t.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
              ),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.restart_alt, size: 20, color: b.slate),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AdaptiveText.title(
                  l10n.settingsResetDialogTitle,
                  style: t.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: b.slate,
                  ),
                ),
              ),
            ],
          );

    return AdaptiveBauhausDialog(
      maxWidth: 460.0,
      title: titleWidget,
      content: content,
      actions: _running
          ? [
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            ]
          : [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: AdaptiveText.label(
                  l10n.commonCancel,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                ),
              ),
              if (_showFinalConfirmation)
                TextButton(
                  onPressed: () =>
                      setState(() => _showFinalConfirmation = false),
                  child: AdaptiveText.label(
                    l10n.commonBack,
                    maxLines: 2,
                    softWrap: true,
                    textAlign: TextAlign.center,
                  ),
                ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: b.slate,
                  foregroundColor: b.cardSurface,
                ),
                onPressed: !_hasSelection
                    ? null
                    : _showFinalConfirmation
                        ? _runReset
                        : () =>
                            setState(() => _showFinalConfirmation = true),
                child: AdaptiveText.label(
                  _showFinalConfirmation
                      ? l10n.settingsResetConfirm
                      : l10n.settingsResetContinue,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: b.cardSurface),
                ),
              ),
            ],
    );
  }

  Widget _recapRow(BuildContext context, IconData icon, String text) {
    final b = context.bauhaus;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: b.slate),
          const SizedBox(width: 8),
          Expanded(
            child: AdaptiveText.body(
              text,
              minFontSize: 11.0,
              maxFontSize: 15.0,
              style: TextStyle(height: 1.35, color: b.slate),
            ),
          ),
        ],
      ),
    );
  }
}
