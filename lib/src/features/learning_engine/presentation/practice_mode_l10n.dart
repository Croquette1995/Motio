import '../../../../l10n/generated/app_localizations.dart';
import 'session_controller.dart';

String practiceModeLabel(AppLocalizations l10n, PracticeMode mode) {
  return switch (mode) {
    PracticeMode.adaptive => l10n.practiceModeAdaptive,
    PracticeMode.canvas => l10n.practiceModeCanvas,
    PracticeMode.cloze => l10n.practiceModeCloze,
    PracticeMode.matching => l10n.practiceModeMatching,
  };
}
