import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../vocabulary/application/category_progress_service.dart';
import '../domain/cefr_level.dart';
import 'voice_settings_controller.dart';
import 'level_unlock_controller.dart';
import 'user_level_controller.dart';

/// Suggestion de montée en niveau : les critères de maîtrise du niveau actif
/// (Issue 21) sont atteints et un niveau suivant existe.
class LevelUpSuggestion {
  final CefrLevel currentLevel;
  final int totalWords;
  final int masteredWords;
  final int requiredWords;

  const LevelUpSuggestion({
    required this.currentLevel,
    required this.totalWords,
    required this.masteredWords,
    required this.requiredWords,
  });

  CefrLevel get targetLevel => CefrLevel.values[currentLevel.index + 1];
}

class LevelUpSuggestionService {
  static const String coveredPrefsKey = 'covered_cefr_levels';
  static const String declinedPrefsKey = 'declined_level_up_targets';

  /// Clés scopées par langue apprise (Issue 74) ; les clés historiques
  /// restent utilisées pour l'anglais (fallback compat v1.3).
  static String coveredPrefsKeyFor(String language) =>
      'covered_cefr_levels_$language';
  static String declinedPrefsKeyFor(String language) =>
      'declined_level_up_targets_$language';

  /// Retourne la suggestion si le corpus du niveau actif est maîtrisé à
  /// [LevelUnlockService.requiredMasteryRate], sinon null.
  static LevelUpSuggestion? evaluate({
    required CefrLevel userLevel,
    required int masteredWords,
    required int totalWords,
  }) {
    if (userLevel.index >= CefrLevel.values.length - 1) return null;
    if (totalWords <= 0) return null;
    final requiredWords =
        (LevelUnlockService.requiredMasteryRate * totalWords).ceil();
    if (masteredWords < requiredWords) return null;
    return LevelUpSuggestion(
      currentLevel: userLevel,
      totalWords: totalWords,
      masteredWords: masteredWords,
      requiredWords: requiredWords,
    );
  }

  /// Historique des niveaux couverts : trace persistée + tous les niveaux
  /// inférieurs au niveau actif, consultables en mode « révision ».
  static Set<CefrLevel> levelsCoveredBy(
    CefrLevel userLevel,
    Set<CefrLevel> persisted,
  ) =>
      {
        ...persisted,
        for (final level in CefrLevel.values)
          if (level.index < userLevel.index) level,
      };
}

class LevelUpSuggestionState {
  final LevelUpSuggestion? suggestion;
  final Set<CefrLevel> coveredLevels;
  final Set<CefrLevel> declinedTargets;

  const LevelUpSuggestionState({
    this.suggestion,
    this.coveredLevels = const {},
    this.declinedTargets = const {},
  });

  bool get isBannerVisible =>
      suggestion != null && !declinedTargets.contains(suggestion!.targetLevel);
}

class LevelUpSuggestionNotifier
    extends AsyncNotifier<LevelUpSuggestionState> {
  @override
  Future<LevelUpSuggestionState> build() async {
    final userLevel = ref.watch(userLevelProvider);
    // Scopé par langue apprise : chaque langue suit sa propre progression.
    final language = ref.watch(learnedLanguageCodeProvider);
    final progress =
        await ref.watch(levelCategoryProgressProvider(userLevel).future);
    final suggestion = LevelUpSuggestionService.evaluate(
      userLevel: userLevel,
      masteredWords: progress.totalMastered,
      totalWords: progress.totalWords,
    );
    return LevelUpSuggestionState(
      suggestion: suggestion,
      coveredLevels: LevelUpSuggestionService.levelsCoveredBy(
        userLevel,
        await _readPrefs(
            LevelUpSuggestionService.coveredPrefsKeyFor(language),
            legacyKey: language == 'en'
                ? LevelUpSuggestionService.coveredPrefsKey
                : null),
      ),
      declinedTargets: await _readPrefs(
        LevelUpSuggestionService.declinedPrefsKeyFor(language),
        legacyKey: language == 'en'
            ? LevelUpSuggestionService.declinedPrefsKey
            : null,
      ),
    );
  }

  /// Accepter : trace du niveau couvert, déblocage persisté du niveau
  /// suivant, puis changement de niveau. Les niveaux précédents restent
  /// consultables (mode révision).
  Future<void> accept() async {
    final suggestion = state.valueOrNull?.suggestion;
    if (suggestion == null) return;
    final target = suggestion.targetLevel;
    final covered = {
      ...?state.valueOrNull?.coveredLevels,
      suggestion.currentLevel,
    };
    final declined = {...?state.valueOrNull?.declinedTargets}..remove(target);

    final language = ref.read(learnedLanguageCodeProvider);
    await _persistPrefs(
        LevelUpSuggestionService.coveredPrefsKeyFor(language), covered);
    await _persistPrefs(
        LevelUpSuggestionService.declinedPrefsKeyFor(language), declined);
    await _persistUnlock(target, language);
    await ref.read(userLevelProvider.notifier).setLevel(target);
  }

  /// Refuser : la bannière du dashboard se replie (persisté) mais peut être
  /// rouverte manuellement depuis les Paramètres.
  Future<void> decline() async {
    final suggestion = state.valueOrNull?.suggestion;
    if (suggestion == null) return;
    final target = suggestion.targetLevel;
    final declined = {...?state.valueOrNull?.declinedTargets, target};
    await _persistPrefs(
      LevelUpSuggestionService.declinedPrefsKeyFor(
          ref.read(learnedLanguageCodeProvider)),
      declined,
    );
    final current = state.valueOrNull;
    state = AsyncData(LevelUpSuggestionState(
      suggestion: current?.suggestion,
      coveredLevels: current?.coveredLevels ?? const {},
      declinedTargets: declined,
    ));
  }

  Future<void> _persistUnlock(CefrLevel target, String language) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = LevelUnlockService.prefsKeyFor(language);
      final codes = prefs.getStringList(key) ?? const [];
      if (codes.contains(target.code)) return;
      await prefs.setStringList(
        key,
        [...codes, target.code]..sort(),
      );
    } catch (_) {
      // Tests sans mock SharedPreferences : le déblocage reste implicite
      // (le niveau actif est toujours déverrouillé).
    }
  }

  Future<Set<CefrLevel>> _readPrefs(String key, {String? legacyKey}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final codes = {
        ...?prefs.getStringList(key),
        ...?legacyKey == null ? null : prefs.getStringList(legacyKey),
      };
      return codes.map((c) => CefrLevel.fromCode(c)).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> _persistPrefs(String key, Set<CefrLevel> levels) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        key,
        levels.map((l) => l.code).toList()..sort(),
      );
    } catch (_) {
      // Tests sans mock SharedPreferences : l'état reste uniquement applicatif.
    }
  }
}

final levelUpSuggestionStateProvider =
    AsyncNotifierProvider<LevelUpSuggestionNotifier, LevelUpSuggestionState>(
  LevelUpSuggestionNotifier.new,
);

/// Vue synchrone pour les widgets : état vide pendant le chargement.
final levelUpSuggestionDisplayProvider =
    Provider<LevelUpSuggestionState>((ref) {
  return ref.watch(levelUpSuggestionStateProvider).valueOrNull ??
      const LevelUpSuggestionState();
});
