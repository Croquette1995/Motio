import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/application/interface_language_controller.dart';
import '../../settings/application/learned_language_controller.dart';
import '../domain/word_details.dart';
import 'wiktionary_service.dart';

/// Wiktionary de l'édition de la langue apprise, avec traductions et ponts
/// rédigés dans la langue d'interface (Issue 73). Recréé (et cache vidé) à
/// chaque changement de langue.
final wiktionaryServiceProvider = Provider<WiktionaryService>((ref) {
  final learned = ref.watch(learnedLanguageProvider);
  final interface = ref.watch(interfaceLanguageProvider);
  return WiktionaryService(
    language: learned.code,
    interfaceLanguage: interface.languageCode,
  );
});

final wordDetailsProvider = FutureProvider.family<WordDetails, String>((ref, term) async {
  final service = ref.watch(wiktionaryServiceProvider);
  return service.fetchWordDetails(term);
});
