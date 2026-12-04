import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../../../core/widgets/adaptive_bauhaus_dialog.dart';
import '../application/interface_language_controller.dart';
import '../application/learned_language_controller.dart';
import '../application/level_unlock_controller.dart';
import '../application/level_up_suggestion_controller.dart';
import '../application/user_level_controller.dart';
import '../application/voice_settings_controller.dart';
import '../domain/cefr_level.dart';
import '../domain/voice_settings.dart';
import 'cefr_l10n.dart';
import 'learning_reset_dialog.dart';
import 'level_unlock_dialog.dart';
import 'settings_l10n.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _sample = 'The quick brown fox jumps over the lazy dog.';
  static const _appVersion = '1.2.2';
  static const _repoUrl = 'github.com/Croquette1995/Motio';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(voiceSettingsProvider);
    final n = ref.read(voiceSettingsProvider.notifier);
    final currentLevel = ref.watch(userLevelProvider);
    final levelNotifier = ref.read(userLevelProvider.notifier);
    final unlockState = ref.watch(levelUnlockDisplayProvider);
    final levelUpSuggestion = ref.watch(levelUpSuggestionDisplayProvider);
    final voicesAsync = ref.watch(availableVoicesProvider(s.languageCode));
    final locale = ref.watch(interfaceLanguageProvider);
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final layout = context.layout;
    final isMultiColumn = layout.isExpandedOrLarger;

    Widget section(String title, {bool withTopPadding = true}) => Padding(
      padding: EdgeInsets.only(top: withTopPadding ? 20 : 0, bottom: 8),
      child: AdaptiveText.label(
        title,
        maxLines: 2,
        softWrap: true,
        style: t.labelLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: b.slate,
        ),
      ),
    );

    Future<void> confirmRestartOnboarding() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AdaptiveBauhausDialog(
          title: AdaptiveText.title(
            l10n.settingsRestartOnboardingTitle,
            style: t.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: b.slate,
            ),
          ),
          content: ReadableMeasureBox(
            alignment: Alignment.centerLeft,
            child: AdaptiveText.body(
              l10n.settingsRestartOnboardingContent,
              style: t.bodyMedium?.copyWith(height: 1.4, color: b.slate),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: AdaptiveText.label(
                l10n.commonCancel,
                maxLines: 2,
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(color: b.slate),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: b.slate,
                foregroundColor: b.cardSurface,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: AdaptiveText.label(
                l10n.settingsRestartOnboardingConfirm,
                maxLines: 2,
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(color: b.cardSurface),
              ),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await levelNotifier.restartOnboarding();
    }

    Future<void> confirmChangeLearnedLanguage() async {
      LearningLanguage selected = s.language;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AdaptiveBauhausDialog(
            title: AdaptiveText.title(
              l10n.settingsLearnedLanguage,
              style: t.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
            content: ReadableMeasureBox(
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdaptiveText.body(
                    l10n.settingsChangeLanguageWarning,
                    style: t.bodyMedium?.copyWith(height: 1.4, color: b.slate),
                  ),
                  const SizedBox(height: 12),
                  RadioGroup<LearningLanguage>(
                    groupValue: selected,
                    onChanged: (val) {
                      if (val == null) return;
                      setDialogState(() => selected = val);
                    },
                    child: Column(
                      children: [
                        for (final lang in LearningLanguage.all)
                          RadioListTile<LearningLanguage>(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            title: AdaptiveText.body(
                              learningLanguageName(l10n, lang.code),
                              style: t.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: b.slate,
                              ),
                            ),
                            value: lang,
                          ),
                        RadioListTile<LearningLanguage>(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          title: AdaptiveText.body(
                            l10n.onboardingLanguageComingSoon(
                              l10n.onboardingOtherLanguage,
                            ),
                            style: t.bodyMedium?.copyWith(
                              color: b.slate.withValues(alpha: 0.6),
                            ),
                          ),
                          value: const LearningLanguage('xx', '', ''),
                          onChanged: null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: AdaptiveText.label(
                  l10n.commonCancel,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: b.slate),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: b.slate,
                  foregroundColor: b.cardSurface,
                ),
                onPressed: selected.code == s.language.code
                    ? null
                    : () => Navigator.of(dialogContext).pop(true),
                child: AdaptiveText.label(
                  l10n.settingsChangeLanguageConfirm,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected.code == s.language.code
                        ? b.slate.withValues(alpha: 0.45)
                        : b.cardSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true) return;
      changeLearnedLanguage(ref, selected.code);
    }

    Future<void> onLevelSelected(CefrLevel val) async {
      if (val == currentLevel) return;
      if (!unlockState.isUnlocked(val)) {
        LevelUnlockDialog.show(context, val);
        return;
      }
      if (val.index > currentLevel.index) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AdaptiveBauhausDialog(
            title: AdaptiveText.title(
              l10n.settingsSwitchLevelTitle(val.code),
              style: t.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: b.slate,
              ),
            ),
            content: ReadableMeasureBox(
              alignment: Alignment.centerLeft,
              child: AdaptiveText.body(
                l10n.settingsSwitchLevelContent(val.code),
                style: t.bodyMedium?.copyWith(height: 1.4, color: b.slate),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: AdaptiveText.label(
                  l10n.commonCancel,
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: b.slate),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: b.slate,
                  foregroundColor: b.cardSurface,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: AdaptiveText.label(
                  l10n.settingsSwitchLevelConfirm(val.code),
                  maxLines: 2,
                  softWrap: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: b.cardSurface),
                ),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
      }
      await levelNotifier.setLevel(val);
    }

    Widget levelSubtitle(CefrLevel lvl) {
      final requirement = unlockState.requirementFor(lvl);
      final locked = !unlockState.isUnlocked(lvl);
      final lines = <String>[
        cefrLevelDescription(l10n, lvl),
        if (locked && requirement != null)
          levelUnlockMessage(l10n, requirement, target: lvl),
        if (lvl.index < currentLevel.index) l10n.settingsReviewableView,
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            AdaptiveText.body(
              line,
              minFontSize: 11.0,
              maxFontSize: 13.0,
              style: t.bodySmall?.copyWith(
                color: b.slate.withValues(alpha: 0.7),
                fontWeight: locked && requirement != null
                    ? FontWeight.w700
                    : null,
              ),
            ),
        ],
      );
    }

    final learningGroup = Column(
      key: const ValueKey('settings-group-learning'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section(
          l10n.settingsSectionLearning,
          withTopPadding: !isMultiColumn,
        ),
        Card(
          elevation: 0,
          color: b.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: b.lineGrey),
          ),
          child: Column(
            children: [
              ListTile(
                onTap: confirmChangeLearnedLanguage,
                leading: Icon(Icons.language, size: 22, color: b.pastelBlue),
                title: AdaptiveText.body(
                  l10n.settingsLearnedLanguage,
                  minFontSize: 13.0,
                  maxFontSize: 16.0,
                  style: t.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: b.slate,
                  ),
                ),
                subtitle: AdaptiveText.body(
                  l10n.settingsLearnedLanguageSubtitle(
                    learningLanguageName(l10n, s.language.code),
                  ),
                  minFontSize: 11.0,
                  maxFontSize: 13.0,
                  style: t.bodySmall?.copyWith(
                    color: b.slate.withValues(alpha: 0.7),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: confirmRestartOnboarding,
                    icon: const Icon(Icons.school, size: 18),
                    label: AdaptiveText.label(
                      l10n.settingsRechooseOnboarding,
                      maxLines: 2,
                      softWrap: true,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: b.slate,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AdaptiveText.label(
          l10n.settingsActiveCecrLevel(currentLevel.code),
          maxLines: 2,
          softWrap: true,
          style: t.labelMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: b.slate.withValues(alpha: 0.8),
          ),
        ),
        RadioGroup<CefrLevel>(
          groupValue: currentLevel,
          onChanged: (val) {
            if (val == null) return;
            onLevelSelected(val);
          },
          child: Column(
            children: [
              for (final lvl in CefrLevel.values)
                RadioListTile<CefrLevel>(
                  contentPadding: EdgeInsets.zero,
                  title: AdaptiveText.body(
                    cefrLevelLabel(l10n, lvl),
                    minFontSize: 12.0,
                    maxFontSize: 16.0,
                    style: t.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: b.slate,
                    ),
                  ),
                  subtitle: levelSubtitle(lvl),
                  value: lvl,
                  secondary: Icon(
                    !unlockState.isUnlocked(lvl)
                        ? Icons.lock
                        : lvl.index < currentLevel.index
                        ? Icons.history_edu
                        : Icons.check_circle,
                    size: 20,
                    color: !unlockState.isUnlocked(lvl)
                        ? b.slate.withValues(alpha: 0.5)
                        : lvl.index < currentLevel.index
                        ? b.pastelYellow
                        : b.pastelMint,
                  ),
                ),
            ],
          ),
        ),
        if (levelUpSuggestion.suggestion != null) ...[
          section(l10n.settingsSectionLevelUp),
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            elevation: 0,
            color: b.pastelMint.withValues(alpha: 0.18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: b.lineGrey),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdaptiveText.body(
                    levelUpSuggestionMessage(
                      l10n,
                      levelUpSuggestion.suggestion!,
                    ),
                    style: t.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: b.slate,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AdaptiveActionButtons(
                    stretchOnWide: true,
                    minWideWidth: 260.0,
                    children: [
                      OutlinedButton(
                        onPressed: () => ref
                            .read(levelUpSuggestionStateProvider.notifier)
                            .decline(),
                        child: AdaptiveText.label(
                          l10n.settingsLevelUpLater,
                          maxLines: 2,
                          softWrap: true,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: b.slate),
                        ),
                      ),
                      FilledButton(
                        onPressed: () => ref
                            .read(levelUpSuggestionStateProvider.notifier)
                            .accept(),
                        child: AdaptiveText.label(
                          l10n.settingsLevelUpAccept(
                            levelUpSuggestion.suggestion!.targetLevel.code,
                          ),
                          maxLines: 2,
                          softWrap: true,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: b.cardSurface),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );

    final ttsGroup = Column(
      key: const ValueKey('settings-group-tts'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section(
          l10n.settingsSectionTts,
          withTopPadding: !isMultiColumn,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: AdaptiveText.body(
            l10n.settingsAutoPlayTitle,
            minFontSize: 13.0,
            maxFontSize: 16.0,
            style: t.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: b.slate,
            ),
          ),
          subtitle: AdaptiveText.body(
            l10n.settingsAutoPlaySubtitle,
            minFontSize: 11.0,
            maxFontSize: 14.0,
            style: t.bodySmall?.copyWith(
              color: b.slate.withValues(alpha: 0.7),
            ),
          ),
          value: s.autoPlay,
          onChanged: n.setAutoPlay,
        ),
        const SizedBox(height: 8),
        AdaptiveText.label(
          l10n.settingsAvailableVoices,
          maxLines: 2,
          softWrap: true,
          style: t.labelMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: b.slate.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 4),
        voicesAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => AdaptiveText.body(
            l10n.settingsVoicesLoadError,
            style: t.bodyMedium?.copyWith(color: b.pastelRed),
          ),
          data: (voices) {
            if (voices.isEmpty) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AdaptiveText.body(
                  l10n.settingsNoVoices,
                  style: t.bodyMedium?.copyWith(
                    color: b.slate.withValues(alpha: 0.8),
                  ),
                ),
              );
            }
            return RadioGroup<String>(
              groupValue: s.voiceName ?? '',
              onChanged: (selectedVal) {
                if (selectedVal == null || selectedVal.isEmpty) {
                  n.setVoice(null);
                } else {
                  final v = voices.firstWhere((x) => x.name == selectedVal);
                  n.setVoice(v);
                }
              },
              child: Column(
                children: [
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    title: AdaptiveText.body(
                      l10n.settingsDefaultVoice,
                      style: t.bodyMedium?.copyWith(color: b.slate),
                    ),
                    value: '',
                  ),
                  for (final v in voices)
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      title: AdaptiveText.body(
                        v.name,
                        style: t.bodyMedium?.copyWith(color: b.slate),
                      ),
                      subtitle: AdaptiveText.body(
                        '${v.locale} · ${switch (v.gender) {
                          VoiceGender.female => l10n.settingsVoiceFemale,
                          VoiceGender.male => l10n.settingsVoiceMale,
                          VoiceGender.unknown => l10n.settingsVoiceUnknownGender,
                        }}',
                        minFontSize: 11.0,
                        maxFontSize: 13.0,
                        style: t.bodySmall?.copyWith(
                          color: b.slate.withValues(alpha: 0.7),
                        ),
                      ),
                      value: v.name,
                      secondary: IconButton(
                        icon: const Icon(Icons.play_circle_outline),
                        tooltip: l10n.settingsListenToVoice,
                        onPressed: () => n.speak(
                          _sample,
                          override: s.copyWith(
                            voiceName: v.name,
                            voiceLocale: v.locale,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        _AdaptiveTtsSlider(
          label: l10n.settingsSpeed,
          value: s.rate,
          min: 0.1,
          max: 1.0,
          onChanged: n.setRate,
        ),
        _AdaptiveTtsSlider(
          label: l10n.settingsPitch,
          value: s.pitch,
          min: 0.5,
          max: 2.0,
          onChanged: n.setPitch,
        ),
        _AdaptiveTtsSlider(
          label: l10n.settingsVolume,
          value: s.volume,
          min: 0.0,
          max: 1.0,
          onChanged: n.setVolume,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: b.slate,
            foregroundColor: b.cardSurface,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          ),
          onPressed: () => n.speak(_sample),
          icon: const Icon(Icons.volume_up),
          label: AdaptiveText.label(
            l10n.settingsListenExample,
            maxLines: 2,
            softWrap: true,
            textAlign: TextAlign.center,
            style: TextStyle(color: b.cardSurface),
          ),
        ),
      ],
    );

    final systemAndAboutGroup = Column(
      key: const ValueKey('settings-group-system'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section(
          l10n.settingsSectionInterfaceLanguage,
          withTopPadding: !isMultiColumn,
        ),
        Card(
          elevation: 0,
          color: b.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: b.lineGrey),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'fr',
                  label: Text(
                    l10n.settingsInterfaceLanguageFr,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ButtonSegment(
                  value: 'en',
                  label: Text(
                    l10n.settingsInterfaceLanguageEn,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              selected: {locale.languageCode == 'en' ? 'en' : 'fr'},
              onSelectionChanged: (selection) => ref
                  .read(interfaceLanguageProvider.notifier)
                  .setLanguage(selection.first),
            ),
          ),
        ),
        section(l10n.settingsSectionData),
        Card(
          elevation: 0,
          color: b.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: b.lineGrey),
          ),
          child: ListTile(
            leading: Icon(Icons.restart_alt, size: 22, color: b.pastelRed),
            title: AdaptiveText.body(
              l10n.settingsResetEntryTitle,
              minFontSize: 13.0,
              maxFontSize: 16.0,
              style: t.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: b.slate,
              ),
            ),
            subtitle: AdaptiveText.body(
              l10n.settingsResetEntrySubtitle,
              minFontSize: 11.0,
              maxFontSize: 13.0,
              style: t.bodySmall?.copyWith(
                color: b.slate.withValues(alpha: 0.7),
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => LearningResetDialog.show(context),
          ),
        ),
        section(l10n.settingsSectionAbout),
        ReadableMeasureBox(
          alignment: Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdaptiveText.body(
                l10n.settingsVersion(_appVersion),
                style: t.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: b.slate,
                ),
              ),
              const SizedBox(height: 8),
              AdaptiveText.body(
                _repoUrl,
                minFontSize: 11.0,
                maxFontSize: 14.0,
                style: t.bodySmall?.copyWith(
                  color: b.slate.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 8),
              AdaptiveText.body(
                l10n.settingsContentSources,
                minFontSize: 11.0,
                maxFontSize: 14.0,
                style: t.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: b.slate.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 4),
              AdaptiveText.body(
                l10n.settingsCredits,
                minFontSize: 11.0,
                maxFontSize: 14.0,
                style: t.bodySmall?.copyWith(
                  height: 1.5,
                  color: b.slate.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: AdaptiveText.title(
          l10n.settingsTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: b.slate,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          top: isMultiColumn ? layout.gutter : 8.0,
          bottom: 24.0,
        ),
        child: AdaptivePageContainer(
          maxWidth: isMultiColumn ? null : 680.0,
          child: isMultiColumn
              ? AdaptiveResponsiveGrid(
                  minItemWidth: 320.0,
                  maxColumns: 3,
                  children: [
                    _SettingsGroupCard(child: learningGroup),
                    _SettingsGroupCard(child: ttsGroup),
                    _SettingsGroupCard(child: systemAndAboutGroup),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    learningGroup,
                    ttsGroup,
                    systemAndAboutGroup,
                  ],
                ),
        ),
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  const _SettingsGroupCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        shadows: [
          BoxShadow(
            color: b.slate,
            offset: const Offset(3, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: b.cardSurface,
        shape: bauhausBorder(radius: 12, color: b.slate, width: 1.5),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }
}

class _AdaptiveTtsSlider extends StatelessWidget {
  const _AdaptiveTtsSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final b = context.bauhaus;
    final t = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.5);
    final formattedValue = value.toStringAsFixed(2);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow =
            constraints.hasBoundedWidth &&
            constraints.maxWidth < 320.0 * textScale;

        final slider = Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: 18,
          label: formattedValue,
          onChanged: onChanged,
        );

        if (isNarrow) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: AdaptiveText.body(
                        label,
                        minFontSize: 12.0,
                        maxFontSize: 16.0,
                        style: t.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: b.slate,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AdaptiveText.label(
                      formattedValue,
                      style: t.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: b.slate,
                      ),
                    ),
                  ],
                ),
                slider,
              ],
            ),
          );
        }

        return Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minWidth: 76.0 * textScale),
              child: AdaptiveText.body(
                label,
                minFontSize: 12.0,
                maxFontSize: 16.0,
                style: t.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: b.slate,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: slider),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(minWidth: 40.0 * textScale),
              child: AdaptiveText.label(
                formattedValue,
                textAlign: TextAlign.end,
                style: t.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: b.slate,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
