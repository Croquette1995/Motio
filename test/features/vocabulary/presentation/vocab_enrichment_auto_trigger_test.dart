import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/features/settings/application/user_level_controller.dart';
import 'package:lexiflow/src/features/settings/application/voice_settings_controller.dart';
import 'package:lexiflow/src/features/settings/domain/cefr_level.dart';
import 'package:lexiflow/src/features/vocabulary/application/level_coverage_controller.dart';
import 'package:lexiflow/src/features/vocabulary/application/vocab_enrichment_service.dart';
import 'package:lexiflow/src/features/vocabulary/data/tatoeba_service.dart';
import 'package:lexiflow/src/features/vocabulary/domain/tatoeba_sentence.dart';
import 'package:lexiflow/src/features/vocabulary/presentation/vocab_enrichment_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _HangingTatoebaService extends TatoebaService {
  final Completer<List<TatoebaSentence>> gate = Completer();

  @override
  Future<List<TatoebaSentence>> searchSentences({
    required String from,
    required String to,
    String query = '',
    bool random = true,
    int pageSize = 5,
    int wordCountMin = 3,
    int wordCountMax = 12,
  }) =>
      gate.future;
}

class _OneSentenceTatoebaService extends TatoebaService {
  @override
  Future<List<TatoebaSentence>> searchSentences({
    required String from,
    required String to,
    String query = '',
    bool random = true,
    int pageSize = 5,
    int wordCountMin = 3,
    int wordCountMax = 12,
  }) async =>
      const [
        TatoebaSentence(
          id: 1,
          textSource: 'the dog likes warm milk',
          textTarget: 'le chien aime le lait chaud',
        ),
      ];
}

void main() {
  late AppDatabase testDb;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'user_level_onboarded': false});
    testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();
  });

  tearDown(() async {
    await testDb.close();
  });

  ProviderContainer makeContainer(TatoebaService tatoeba) {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(testDb),
        tatoebaServiceProvider.overrideWithValue(tatoeba),
        vocabEnrichmentServiceProvider.overrideWith((ref) {
          return VocabEnrichmentService(
            wordRepository: ref.watch(wordRepositoryProvider),
            tatoebaService: tatoeba,
            translationResolver: (term) async => 'trad-$term',
          );
        }),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('returns silently before onboarding is completed', () async {
    final tatoeba = _HangingTatoebaService();
    final container = makeContainer(tatoeba);

    await container.read(isLevelOnboardedProvider.future);
    container.read(vocabEnrichmentAutoTriggerProvider);

    container.read(userLevelProvider.notifier).setLevel(CefrLevel.a2);

    final state = container.read(vocabEnrichmentProvider);
    expect(state.phase, VocabEnrichmentPhase.idle);
  });

  test('restarts automatically when the active level changes once onboarded',
      () async {
    final tatoeba = _HangingTatoebaService();
    final container = makeContainer(tatoeba);

    await container.read(isLevelOnboardedProvider.future);
    container.read(vocabEnrichmentAutoTriggerProvider);

    await container.read(userLevelProvider.notifier).setLevel(CefrLevel.a2);
    container.invalidate(isLevelOnboardedProvider);
    await container.read(isLevelOnboardedProvider.future);

    await container.read(userLevelProvider.notifier).setLevel(CefrLevel.b1);

    final state = container.read(vocabEnrichmentProvider);
    expect(state.phase, VocabEnrichmentPhase.running);
    expect(state.level, CefrLevel.b1);
  });

  test('cancels in-flight enrichment when learned language changes', () async {
    SharedPreferences.setMockInitialValues({'user_level_onboarded': true});
    final tatoeba = _HangingTatoebaService();
    final container = makeContainer(tatoeba);

    await container.read(isLevelOnboardedProvider.future);
    unawaited(container.read(vocabEnrichmentProvider.notifier).startEnrichment());
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(container.read(vocabEnrichmentProvider).phase,
        VocabEnrichmentPhase.running);

    container.read(voiceSettingsProvider.notifier).setLanguage('fr');
    expect(container.read(vocabEnrichmentProvider).phase,
        VocabEnrichmentPhase.idle);
  });

  test('invalidates levelCoverageProvider and levelWordCountProvider after a run',
      () async {
    SharedPreferences.setMockInitialValues({'user_level_onboarded': true});
    final container = makeContainer(_OneSentenceTatoebaService());

    await container.read(isLevelOnboardedProvider.future);
    final initialCount =
        await container.read(levelWordCountProvider(CefrLevel.a1).future);
    final initialCoverage =
        await container.read(levelCoverageProvider(CefrLevel.a1).future);

    // Remplir artificiellement presque tout le niveau A1 pour terminer en 1 mot.
    for (var i = 0; i < 479; i++) {
      await testDb.into(testDb.wordsTable).insert(WordsTableCompanion.insert(
            term: 'zzcov$i',
            translation: '$i',
            contextSentence: 'filler $i',
            category: 'Daily Life & Home',
            level: 'A1',
          ));
    }

    await container.read(vocabEnrichmentProvider.notifier).startEnrichment();

    final updatedCount =
        await container.read(levelWordCountProvider(CefrLevel.a1).future);
    final updatedCoverage =
        await container.read(levelCoverageProvider(CefrLevel.a1).future);

    expect(updatedCount, greaterThan(initialCount));
    expect(updatedCoverage.wordCount, greaterThan(initialCoverage.wordCount));
  });
}
