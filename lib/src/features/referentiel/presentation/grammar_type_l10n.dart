import '../../../../l10n/generated/app_localizations.dart';
import '../domain/declension.dart';
import '../domain/grammar_lesson.dart';

String lessonBlockTypeLabel(AppLocalizations l10n, LessonBlockType type) {
  return switch (type) {
    LessonBlockType.rule => l10n.lessonBlockTypeRule,
    LessonBlockType.exception => l10n.lessonBlockTypeException,
    LessonBlockType.tip => l10n.lessonBlockTypeTip,
    LessonBlockType.table => l10n.lessonBlockTypeTable,
  };
}

String lessonExerciseTypeLabel(AppLocalizations l10n, LessonExerciseType type) {
  return switch (type) {
    LessonExerciseType.cloze => l10n.exerciseTypeCloze,
    LessonExerciseType.qcm => l10n.exerciseTypeQcm,
    LessonExerciseType.transformation => l10n.exerciseTypeTransformation,
    LessonExerciseType.transcription => l10n.exerciseTypeTranscription,
  };
}

String declensionPosLabel(AppLocalizations l10n, DeclensionPos pos) {
  return switch (pos) {
    DeclensionPos.noun => l10n.declensionPosNoun,
    DeclensionPos.adj => l10n.declensionPosAdj,
    DeclensionPos.det => l10n.declensionPosDet,
  };
}
