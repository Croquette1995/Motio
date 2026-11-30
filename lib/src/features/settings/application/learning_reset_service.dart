import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../vocabulary/data/initial_words_seed.dart';
import 'level_unlock_controller.dart';

/// Options choisies dans le dialogue « Recommencer » (étape 1).
class LearningResetOptions {
  final bool resetProgress;
  final bool deleteTatoebaWords;
  final bool relaunchOnboarding;

  const LearningResetOptions({
    this.resetProgress = true,
    this.deleteTatoebaWords = false,
    this.relaunchOnboarding = true,
  });

  bool get hasAnyAction => resetProgress || deleteTatoebaWords || relaunchOnboarding;
}

/// Résumé de l'opération, affiché à l'utilisateur après l'étape finale.
class LearningResetSummary {
  final int wordProgressRowsDeleted;
  final int lessonProgressRowsDeleted;
  final int wordsDeleted;

  const LearningResetSummary({
    this.wordProgressRowsDeleted = 0,
    this.lessonProgressRowsDeleted = 0,
    this.wordsDeleted = 0,
  });

}

/// Réinitialisation des données utilisateur, scopée par langue apprise
/// (Issue 74) : seules la progression et les mots ajoutés de la langue
/// concernée sont supprimés ; les autres langues conservent leur état.
///
/// Le référentiel embarqué (vocabulaire intégré, grammaire, conjugaisons,
/// déclinaisons, UniMorph) n'est jamais modifié : seules les données issues de
/// l'apprentissage (progression SRS, leçons) et les mots ajoutés par
/// l'utilisateur depuis l'explorateur Tatoeba sont supprimés.
class LearningResetService {
  final AppDatabase db;

  const LearningResetService(this.db);

  Set<String> _embeddedSeedTerms(String language) =>
      seedWordsFor(language).map((s) => s.term.toLowerCase()).toSet();

  Future<LearningResetSummary> reset({
    required LearningResetOptions options,
    String language = 'en',
  }) {
    return db.transaction(() async {
      var progressRows = 0;
      var lessonRows = 0;
      var wordsDeleted = 0;

      if (options.resetProgress) {
        lessonRows = await _deleteLessonProgress(language);
        progressRows = await _deleteWordProgress(language);
      }

      if (options.deleteTatoebaWords) {
        wordsDeleted = await _deleteUserAddedWords(language);
      }

      if (options.resetProgress) {
        // Les mots restants repartent en état « new » : le scheduler ne sert
        // que des mots dotés d'une ligne de progression. Placé après les
        // suppressions pour ne pas recréer d'état pour un mot supprimé.
        await db.ensureProgressRows();
      }

      return LearningResetSummary(
        wordProgressRowsDeleted: progressRows,
        lessonProgressRowsDeleted: lessonRows,
        wordsDeleted: wordsDeleted,
      );
    });
  }

  /// États de progression SRS des mots de la langue apprise uniquement.
  Future<int> _deleteWordProgress(String language) async {
    final wordIdsQuery = db.selectOnly(db.wordsTable)
      ..addColumns([db.wordsTable.id])
      ..where(db.wordsTable.language.equals(language));
    return (db.delete(db.wordProgressTable)
          ..where((tbl) => tbl.wordId.isInQuery(wordIdsQuery)))
        .go();
  }

  /// Progression des leçons de grammaire de la langue apprise uniquement
  /// (via `GrammarLessonsTable.langId` → `LanguagesTable.code`).
  Future<int> _deleteLessonProgress(String language) async {
    final languages = await (db.select(db.languagesTable)
          ..where((tbl) => tbl.code.equals(language)))
        .get();
    if (languages.isEmpty) return 0;
    final langIds = languages.map((l) => l.id).toSet();
    final lessonIds = (await db.select(db.grammarLessonsTable).get())
        .where((l) => langIds.contains(l.langId))
        .map((l) => l.id)
        .toSet();
    if (lessonIds.isEmpty) return 0;

    return (db.delete(db.lessonProgressTable)
          ..where((tbl) => tbl.lessonId.isIn(lessonIds)))
        .go();
  }

  Future<int> _deleteUserAddedWords(String language) async {
    final embeddedTerms = _embeddedSeedTerms(language);
    final entries = await (db.select(db.wordsTable)
          ..where((tbl) => tbl.language.equals(language)))
        .get();
    final userTerms = entries
        .map((e) => e.term.toLowerCase())
        .where((term) => !embeddedTerms.contains(term))
        .toSet();
    if (userTerms.isEmpty) return 0;

    return (db.delete(db.wordsTable)
          ..where((tbl) =>
              tbl.term.lower().isIn(userTerms) &
              tbl.language.equals(language)))
        .go();
  }

  /// Efface les préférences dérivées de l'apprentissage (déblocages) pour la
  /// langue apprise donnée.
  Future<void> clearUnlocks({String language = 'en'}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(LevelUnlockService.prefsKeyFor(language));
    if (language == 'en') await prefs.remove(LevelUnlockService.prefsKey);
  }
}

final learningResetServiceProvider = Provider<LearningResetService>((ref) {
  return LearningResetService(ref.watch(appDatabaseProvider));
});
