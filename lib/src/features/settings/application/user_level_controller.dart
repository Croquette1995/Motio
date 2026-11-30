import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/cefr_level.dart';
import 'voice_settings_controller.dart';

/// Niveau CECRL actif, scopé par langue apprise (Issue 74) : chaque langue
/// possède son propre niveau de départ, son drapeau d'onboarding et sa
/// progression. Les clés historiques (`user_cefr_level`,
/// `user_level_onboarded`) restent lues puis écrites pour l'anglais afin de
/// conserver la progression des utilisateurs antérieurs à la v1.3.
class UserLevelNotifier extends Notifier<CefrLevel> {
  static const userLevelKey = 'user_cefr_level';
  static const levelOnboardedKey = 'user_level_onboarded';

  static String levelKeyFor(String language) => 'user_cefr_level_$language';
  static String onboardedKeyFor(String language) =>
      'user_level_onboarded_$language';

  /// Garde anti-race : une lecture asynchrone des préférences déclenchée
  /// avant un setLevel/reset ne doit pas écraser l'état plus récent.
  int _generation = 0;

  String get _language => ref.read(learnedLanguageCodeProvider);

  @override
  CefrLevel build() {
    ref.watch(learnedLanguageCodeProvider);
    _load(_language);
    return CefrLevel.a1;
  }

  Future<void> _load(String language) async {
    final generation = ++_generation;
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString(levelKeyFor(language)) ??
        (language == 'en' ? prefs.getString(userLevelKey) : null);
    if (savedCode != null && generation == _generation) {
      state = CefrLevel.fromCode(savedCode);
    }
  }

  Future<void> setLevel(CefrLevel level) async {
    _generation++;
    final language = _language;
    state = level;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(levelKeyFor(language), level.code);
    await prefs.setBool(onboardedKeyFor(language), true);
    if (language == 'en') {
      await prefs.setString(userLevelKey, level.code);
      await prefs.setBool(levelOnboardedKey, true);
    }
  }

  /// Re-choix de la langue/depuis l'onboarding sans toucher à la progression.
  Future<void> restartOnboarding() async {
    final language = _language;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(onboardedKeyFor(language), false);
    if (language == 'en') await prefs.setBool(levelOnboardedKey, false);
    ref.invalidate(isLevelOnboardedProvider);
  }

  /// Retour au niveau de départ A1 et à l'état non-onboardé, pour la langue
  /// apprise courante uniquement (la progression des autres langues est
  /// conservée, Issue 74).
  Future<void> reset() async {
    _generation++;
    final language = _language;
    state = CefrLevel.a1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(levelKeyFor(language));
    await prefs.setBool(onboardedKeyFor(language), false);
    if (language == 'en') {
      await prefs.remove(userLevelKey);
      await prefs.setBool(levelOnboardedKey, false);
    }
    ref.invalidate(isLevelOnboardedProvider);
  }
}

final userLevelProvider =
    NotifierProvider<UserLevelNotifier, CefrLevel>(UserLevelNotifier.new);

final isLevelOnboardedProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  final language = ref.watch(learnedLanguageCodeProvider);
  final scoped = prefs.getBool(UserLevelNotifier.onboardedKeyFor(language));
  if (scoped != null) return scoped;
  if (language == 'en') {
    return prefs.getBool(UserLevelNotifier.levelOnboardedKey) ?? false;
  }
  return false;
});
