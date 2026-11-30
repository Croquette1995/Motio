import 'grammar_lesson.dart';
import 'grammar_profile.dart';

/// Politique des types d'exercices adaptés à chaque langue cible.
///
/// Le contenu pédagogique doit refléter les spécificités de la langue :
/// - une langue à déclinaisons privilégie le cloze d'accord ;
/// - une langue à groupes verbaux supporte la transformation ;
/// - une langue non latine (`isNonLatin`) exclut les exercices à saisie
///   latine (cloze / transformation) au profit de la transcription et du
///   choix (qcm), la saisie au clavier latin n'y a pas de sens.
class ExerciseTypePolicy {
  ExerciseTypePolicy._();

  static const Set<LessonExerciseType> _nonLatinTypes = {
    LessonExerciseType.qcm,
    LessonExerciseType.transcription,
  };

  /// Types d'exercices autorisés pour la langue donnée (tous si la langue
  /// est inconnue).
  static Set<LessonExerciseType> allowedTypes(LanguageRecord? language) {
    if (language == null) return LessonExerciseType.values.toSet();
    if (language.isNonLatin) return _nonLatinTypes;
    return LessonExerciseType.values.toSet();
  }

  static bool isTypeAllowed(LessonExerciseType type, LanguageRecord language) =>
      allowedTypes(language).contains(type);

  /// Types recommandés, du plus adapté au moins adapté, selon le profil
  /// grammatical de la langue.
  static List<LessonExerciseType> recommendedTypes(LanguageRecord language) {
    if (language.isNonLatin) {
      return const [LessonExerciseType.transcription, LessonExerciseType.qcm];
    }
    final profile = language.grammarProfile;
    return [
      if (profile.hasDeclensions) LessonExerciseType.cloze,
      if (profile.hasVerbGroups) LessonExerciseType.transformation,
      LessonExerciseType.qcm,
      if (!profile.hasDeclensions && !profile.hasVerbGroups)
        LessonExerciseType.cloze,
    ];
  }
}
