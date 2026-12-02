import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../referentiel/application/referentiel_controllers.dart';
import '../../vocabulary/application/level_coverage_controller.dart';
import '../../vocabulary/presentation/vocab_enrichment_controller.dart';
import '../../vocabulary/presentation/vocabulary_controller.dart';
import '../domain/voice_settings.dart';
import 'voice_settings_controller.dart';

/// Langue apprise : source de vérité unique du contenu (vocabulaire, SRS,
/// référentiel). Persistée à l'onboarding (clé `tts_lang`) et modifiable
/// dans les Paramètres après confirmation.
final learnedLanguageProvider = Provider<LearningLanguage>((ref) {
  final settings = ref.watch(voiceSettingsProvider);
  return settings.language;
});

/// Applique une nouvelle langue apprise (après confirmation côté UI) puis
/// invalide les providers de contenu dérivés.
void changeLearnedLanguage(WidgetRef ref, String code) {
  ref.read(voiceSettingsProvider.notifier).setLanguage(code);
  ref.invalidate(activeLanguageRecordProvider);
  ref.invalidate(allWordsProvider);
  ref.invalidate(categoriesProvider);
  ref.invalidate(wordProgressMapProvider);
  ref.invalidate(levelCoverageProvider);
  ref.invalidate(levelWordCountProvider);
}
