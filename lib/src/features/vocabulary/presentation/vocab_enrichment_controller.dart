import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../settings/application/interface_language_controller.dart';
import '../../settings/application/learned_language_controller.dart';
import '../../settings/application/user_level_controller.dart';
import '../../settings/domain/cefr_level.dart';
import '../application/category_progress_service.dart';
import '../application/level_coverage_controller.dart';
import '../application/vocab_enrichment_service.dart';
import '../data/tatoeba_service.dart';
import '../data/wiktionary_provider.dart';
import 'vocabulary_controller.dart';

final vocabEnrichmentServiceProvider = Provider<VocabEnrichmentService>((ref) {
  return VocabEnrichmentService(
    wordRepository: ref.watch(wordRepositoryProvider),
    tatoebaService: ref.watch(tatoebaServiceProvider),
    wiktionaryService: ref.watch(wiktionaryServiceProvider),
  );
});

/// Nombre de mots en base pour le niveau [level] dans la langue apprise courante.
final levelWordCountProvider =
    FutureProvider.family<int, CefrLevel>((ref, level) async {
  final repo = ref.watch(wordRepositoryProvider);
  final language = ref.watch(learnedLanguageProvider).code;
  final words = await repo.getWordsByLevel(level.code, language: language);
  return words.length;
});

enum VocabEnrichmentPhase { idle, running, done, cancelled, failed }

class VocabEnrichmentState {
  final VocabEnrichmentPhase phase;
  final CefrLevel? level;
  final int baseWords;
  final int addedWords;
  final int targetWords;
  final int sentencesAnalyzed;
  final String? errorMessage;

  const VocabEnrichmentState({
    this.phase = VocabEnrichmentPhase.idle,
    this.level,
    this.baseWords = 0,
    this.addedWords = 0,
    this.targetWords = 0,
    this.sentencesAnalyzed = 0,
    this.errorMessage,
  });

  bool get isRunning => phase == VocabEnrichmentPhase.running;

  VocabEnrichmentState copyWith({
    VocabEnrichmentPhase? phase,
    CefrLevel? level,
    int? baseWords,
    int? addedWords,
    int? targetWords,
    int? sentencesAnalyzed,
    String? errorMessage,
  }) {
    return VocabEnrichmentState(
      phase: phase ?? this.phase,
      level: level ?? this.level,
      baseWords: baseWords ?? this.baseWords,
      addedWords: addedWords ?? this.addedWords,
      targetWords: targetWords ?? this.targetWords,
      sentencesAnalyzed: sentencesAnalyzed ?? this.sentencesAnalyzed,
      errorMessage: errorMessage,
    );
  }
}

/// Enrichissement « en 1 clic » du niveau actif : un seul geste utilisateur,
/// aucun choix manuel de phrases ou de mots candidats.
class VocabEnrichmentNotifier extends Notifier<VocabEnrichmentState> {
  bool _cancelRequested = false;
  bool _starting = false;
  bool _disposed = false;
  int _runId = 0;
  String? _activeLanguage;
  CefrLevel? _activeLevel;

  @override
  VocabEnrichmentState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _cancelRequested = true;
      _runId++;
    });

    ref.listen(learnedLanguageProvider, (previous, next) {
      if (previous != null && previous.code != next.code) {
        _cancelForContextChange(language: next.code);
      }
    });
    ref.listen(userLevelProvider, (previous, next) {
      if (previous != null && previous != next) {
        _cancelForContextChange(level: next);
      }
    });

    return const VocabEnrichmentState();
  }

  void _cancelForContextChange({String? language, CefrLevel? level}) {
    final languageChanged =
        language != null && _activeLanguage != null && _activeLanguage != language;
    final levelChanged =
        level != null && _activeLevel != null && _activeLevel != level;
    if (!languageChanged && !levelChanged) return;

    _cancelRequested = true;
    _runId++;
    _starting = false;
    _activeLanguage = null;
    _activeLevel = null;
    if (!_disposed && state.phase != VocabEnrichmentPhase.idle) {
      state = const VocabEnrichmentState();
    }
  }

  /// Lancement automatique (fin d'onboarding, changement de niveau :
  /// Paramètres, suggestion de montée) ou reprise après interruption.
  /// Le pipeline est idempotent : rien n'est re-traité inutilement.
  void startAutoEnrichment() {
    unawaited(_start());
  }

  /// Lancement depuis le geste utilisateur « Enrichir mon niveau ».
  Future<void> startEnrichment() => _start();

  void cancel() {
    if (state.isRunning) _cancelRequested = true;
  }

  bool isCancelledNow() => _disposed || _cancelRequested;

  Future<void> _start() async {
    if (_disposed) return;
    final level = ref.read(userLevelProvider);
    final language = ref.read(learnedLanguageProvider).code;

    if ((_starting || state.phase == VocabEnrichmentPhase.running) &&
        _activeLevel == level &&
        _activeLanguage == language) {
      return;
    }

    _cancelRequested = true;
    final runId = ++_runId;
    _activeLevel = level;
    _activeLanguage = language;
    _starting = true;
    try {
      await _runPipeline(runId: runId, level: level, language: language);
    } finally {
      if (runId == _runId) {
        _starting = false;
      }
    }
  }

  Future<void> _runPipeline({
    required int runId,
    required CefrLevel level,
    required String language,
  }) async {
    final onboarded = await ref.read(isLevelOnboardedProvider.future);
    if (_disposed || runId != _runId) return;
    if (!onboarded) {
      if (_activeLevel == level && _activeLanguage == language) {
        _activeLevel = null;
        _activeLanguage = null;
      }
      return;
    }

    _cancelRequested = false;

    final wordRepository = ref.read(wordRepositoryProvider);
    final baseWords =
        (await wordRepository.getWordsByLevel(level.code, language: language))
            .length;
    if (_disposed || runId != _runId) return;

    state = VocabEnrichmentState(
      phase: VocabEnrichmentPhase.running,
      level: level,
      baseWords: baseWords,
      targetWords: VocabEnrichmentService.levelQuota(level),
    );

    final service = ref.read(vocabEnrichmentServiceProvider);

    try {
      final result = await service.runToQuota(
        level: level,
        onProgress: (progress) {
          if (_disposed || runId != _runId) return;
          state = state.copyWith(
            addedWords: progress.addedWords,
            targetWords: progress.targetWords,
            sentencesAnalyzed: progress.sentencesAnalyzed,
          );
        },
        isCancelled: () => _disposed || _cancelRequested || runId != _runId,
        language: language,
        interfaceLanguage: ref.read(interfaceLanguageProvider).languageCode,
      );

      if (_disposed) return;
      _refreshVocabularyProviders();
      if (runId != _runId) return;

      switch (result.status) {
        case EnrichmentRunStatus.quotaAlreadyReached:
        case EnrichmentRunStatus.completed:
          state = state.copyWith(phase: VocabEnrichmentPhase.done);
          break;
        case EnrichmentRunStatus.cancelled:
          state = state.copyWith(phase: VocabEnrichmentPhase.cancelled);
          break;
        case EnrichmentRunStatus.networkError:
        case EnrichmentRunStatus.sourceExhausted:
          state = state.copyWith(
            phase: VocabEnrichmentPhase.failed,
            errorMessage: result.errorMessage,
          );
          break;
      }
    } catch (e) {
      if (_disposed) return;
      _refreshVocabularyProviders();
      if (runId != _runId) return;
      state = state.copyWith(
        phase: VocabEnrichmentPhase.failed,
        errorMessage: e.toString(),
      );
    } finally {
      if (runId == _runId) {
        _activeLevel = null;
        _activeLanguage = null;
      }
    }
  }

  void _refreshVocabularyProviders() {
    if (_disposed) return;
    ref.invalidate(allWordsProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(wordProgressMapProvider);
    ref.invalidate(levelCategoryProgressProvider);
    ref.invalidate(levelCoverageProvider);
    ref.invalidate(levelWordCountProvider);
  }
}

final vocabEnrichmentProvider =
    NotifierProvider<VocabEnrichmentNotifier, VocabEnrichmentState>(
  VocabEnrichmentNotifier.new,
);

/// Déclencheur automatique du pré-remplissage, initialisé au démarrage de
/// l'application : tout changement du niveau actif (onboarding, Paramètres,
/// montée en niveau suggérée) relance le pipeline pour ce niveau.
/// Les tests qui n'initialisent pas ce provider ne lancent jamais le pipeline.
final vocabEnrichmentAutoTriggerProvider = Provider<void>((ref) {
  ref.listen(userLevelProvider, (previous, next) {
    ref.read(vocabEnrichmentProvider.notifier).startAutoEnrichment();
  });
});
