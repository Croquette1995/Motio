import '../../../../l10n/generated/app_localizations.dart';
import '../application/learning_reset_service.dart';
import '../application/level_unlock_controller.dart';
import '../application/level_up_suggestion_controller.dart';
import '../domain/cefr_level.dart';

String levelUnlockMessage(
  AppLocalizations l10n,
  UnlockRequirement requirement, {
  required CefrLevel target,
}) {
  final percent = (LevelUnlockService.requiredMasteryRate * 100).round();
  return l10n.levelUnlockRequirement(
    percent,
    requirement.prerequisite.code,
    requirement.masteredWords,
    requirement.requiredWords,
    target.code,
  );
}

String levelUpSuggestionMessage(
  AppLocalizations l10n,
  LevelUpSuggestion suggestion,
) {
  final percent = suggestion.totalWords == 0
      ? 0
      : ((suggestion.masteredWords / suggestion.totalWords) * 100).round();
  return l10n.levelUpSuggestionMessage(
    percent,
    suggestion.currentLevel.code,
    suggestion.targetLevel.code,
  );
}

String learningResetSummaryMessage(
  AppLocalizations l10n,
  LearningResetSummary summary,
) {
  final parts = <String>[
    if (summary.wordProgressRowsDeleted > 0)
      l10n.learningResetProgressPart(summary.wordProgressRowsDeleted),
    if (summary.lessonProgressRowsDeleted > 0)
      l10n.learningResetLessonsPart(summary.lessonProgressRowsDeleted),
    if (summary.wordsDeleted > 0)
      l10n.learningResetWordsPart(summary.wordsDeleted),
  ];
  if (parts.isEmpty) return l10n.learningResetDone;
  return l10n.learningResetDoneDetails(parts.join(' · '));
}
