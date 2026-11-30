import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_providers.dart';
import '../../settings/application/learned_language_controller.dart';
import '../../settings/domain/cefr_level.dart';
import '../domain/level_coverage_service.dart';
import '../presentation/vocabulary_controller.dart';

final levelCoverageServiceProvider = Provider<LevelCoverageService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return LevelCoverageService(db);
});

/// Couverture du quota CECRL par niveau, pour la langue apprise courante.
///
/// Recalculée (et snapshot persisté en base) à chaque changement du vocabulaire
/// ou de la langue apprise.
final levelCoverageProvider = FutureProvider.family<LevelCoverage, CefrLevel>(
  (ref, level) async {
    final language = ref.watch(learnedLanguageProvider).code;
    await ref.watch(allWordsProvider.future);

    final service = ref.watch(levelCoverageServiceProvider);
    return service.refreshCoverage(level, language: language);
  },
);
