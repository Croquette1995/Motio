import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/bauhaus_theme.dart';
import '../application/interface_language_controller.dart';
import '../application/learned_language_controller.dart';
import '../application/level_unlock_controller.dart';
import '../application/level_up_suggestion_controller.dart';
import '../application/user_level_controller.dart';
import '../domain/cefr_level.dart';
import '../application/voice_settings_controller.dart';
import '../domain/voice_settings.dart';
import '../../../../l10n/generated/app_localizations.dart';
import 'cefr_l10n.dart';
import 'learning_reset_dialog.dart';
import 'level_unlock_dialog.dart';
import 'settings_l10n.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const _sample = 'The quick brown fox jumps over the lazy dog.';
  static const _appVersion = '1.0.0';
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

    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(
            title,
            style: t.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: b.slate,
            ),
          ),
        );

    Widget slider(String label, double value, double min, double max,
        ValueChanged<double> onChanged) {
      return Row(
        children: [
          SizedBox(width: 90, child: Text(label)),
          Expanded(
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: 18,
              label: value.toStringAsFixed(2),
              onChanged: onChanged,
            ),
          ),
          SizedBox(width: 40, child: Text(value.toStringAsFixed(2))),
        ],
      );
    }

    Future<void> confirmRestartOnboarding() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: b.slate, width: 1.5),
          ),
          title: Text(l10n.settingsRestartOnboardingTitle),
          content: Text(
            l10n.settingsRestartOnboardingContent,
            style: const TextStyle(height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: b.slate,
                foregroundColor: b.cardSurface,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.settingsRestartOnboardingConfirm),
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
          builder: (dialogContext, setDialogState) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: b.slate, width: 1.5),
            ),
            title: Text(l10n.settingsLearnedLanguage),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.settingsChangeLanguageWarning,
                  style: const TextStyle(height: 1.4),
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
                          title: Text(learningLanguageName(l10n, lang.code)),
                          value: lang,
                        ),
                      RadioListTile<LearningLanguage>(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.onboardingLanguageComingSoon(
                            l10n.onboardingOtherLanguage)),
                        value: const LearningLanguage('xx', '', ''),
                        onChanged: null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: b.slate,
                  foregroundColor: b.cardSurface,
                ),
                onPressed: selected.code == s.language.code
                    ? null
                    : () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.settingsChangeLanguageConfirm),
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
          builder: (dialogContext) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: b.slate, width: 1.5),
            ),
            title: Text(l10n.settingsSwitchLevelTitle(val.code)),
            content: Text(
              l10n.settingsSwitchLevelContent(val.code),
              style: const TextStyle(height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: b.slate,
                  foregroundColor: b.cardSurface,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.settingsSwitchLevelConfirm(val.code)),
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
            Text(
              line,
              style: TextStyle(
                fontSize: 12,
                color: b.slate.withValues(alpha: 0.7),
                fontWeight:
                    locked && requirement != null ? FontWeight.w700 : null,
              ),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.settingsTitle,
          style: const TextStyle(
              fontWeight: FontWeight.w800, letterSpacing: 0.5),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
              section(l10n.settingsSectionLearning),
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
                      leading:
                          Icon(Icons.language, size: 22, color: b.pastelBlue),
                      title: Text(
                        l10n.settingsLearnedLanguage,
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      subtitle: Text(
                        l10n.settingsLearnedLanguageSubtitle(
                            learningLanguageName(l10n, s.language.code)),
                        style: TextStyle(
                            fontSize: 12,
                            color: b.slate.withValues(alpha: 0.7)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: confirmRestartOnboarding,
                          icon: const Icon(Icons.school, size: 18),
                          label: Text(
                            l10n.settingsRechooseOnboarding,
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.settingsActiveCecrLevel(currentLevel.code),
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
                        title: Text(cefrLevelLabel(l10n, lvl),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14)),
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
                        Text(
                          levelUpSuggestionMessage(
                              l10n, levelUpSuggestion.suggestion!),
                          style: t.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: b.slate,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: () => ref
                                    .read(levelUpSuggestionStateProvider.notifier)
                                    .accept(),
                                child: Text(l10n.settingsLevelUpAccept(
                                    levelUpSuggestion
                                        .suggestion!.targetLevel.code)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => ref
                                    .read(levelUpSuggestionStateProvider.notifier)
                                    .decline(),
                                child: Text(l10n.settingsLevelUpLater),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              section(l10n.settingsSectionTts),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.settingsAutoPlayTitle),
                subtitle: Text(l10n.settingsAutoPlaySubtitle),
                value: s.autoPlay,
                onChanged: n.setAutoPlay,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.settingsAvailableVoices,
                style: t.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: b.slate.withValues(alpha: 0.8),
                ),
              ),
              voicesAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => Text(l10n.settingsVoicesLoadError),
                data: (voices) {
                  if (voices.isEmpty) {
                    return Text(l10n.settingsNoVoices);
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
                          title: Text(l10n.settingsDefaultVoice),
                          value: '',
                        ),
                        for (final v in voices)
                          RadioListTile<String>(
                            contentPadding: EdgeInsets.zero,
                            title: Text(v.name),
                            subtitle: Text(
                              '${v.locale} · ${switch (v.gender) {
                                VoiceGender.female => l10n.settingsVoiceFemale,
                                VoiceGender.male => l10n.settingsVoiceMale,
                                VoiceGender.unknown =>
                                  l10n.settingsVoiceUnknownGender,
                              }}',
                            ),
                            value: v.name,
                            secondary: IconButton(
                              icon: const Icon(Icons.play_circle_outline),
                              tooltip: l10n.settingsListenToVoice,
                              onPressed: () => n.speak(
                                _sample,
                                override: s.copyWith(
                                    voiceName: v.name, voiceLocale: v.locale),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              slider(l10n.settingsSpeed, s.rate, 0.1, 1.0, n.setRate),
              slider(l10n.settingsPitch, s.pitch, 0.5, 2.0, n.setPitch),
              slider(l10n.settingsVolume, s.volume, 0.0, 1.0, n.setVolume),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: b.slate,
                  foregroundColor: b.cardSurface,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => n.speak(_sample),
                icon: const Icon(Icons.volume_up),
                label: Text(l10n.settingsListenExample),
              ),
              section(l10n.settingsSectionInterfaceLanguage),
              Card(
                elevation: 0,
                color: b.cardSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: b.lineGrey),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'fr',
                        label: Text(l10n.settingsInterfaceLanguageFr),
                      ),
                      ButtonSegment(
                        value: 'en',
                        label: Text(l10n.settingsInterfaceLanguageEn),
                      ),
                    ],
                    selected: {
                      locale.languageCode == 'en' ? 'en' : 'fr',
                    },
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
                  title: Text(
                    l10n.settingsResetEntryTitle,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text(
                    l10n.settingsResetEntrySubtitle,
                    style: TextStyle(
                        fontSize: 12, color: b.slate.withValues(alpha: 0.7)),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => LearningResetDialog.show(context),
                ),
              ),
              section(l10n.settingsSectionAbout),
              Text(
                l10n.settingsVersion(_appVersion),
                style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                _repoUrl,
                style: t.bodySmall?.copyWith(
                  color: b.slate.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.settingsContentSources,
                style: t.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: b.slate.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.settingsCredits,
                style: t.bodySmall?.copyWith(
                  height: 1.5,
                  color: b.slate.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
