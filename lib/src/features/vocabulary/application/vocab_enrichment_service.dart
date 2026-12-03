import 'dart:async';

import '../../settings/domain/cefr_level.dart';
import '../data/tatoeba_service.dart';
import '../domain/word_frequency_service.dart';
import '../data/wiktionary_service.dart';
import '../domain/contextual_pos_tagger.dart';
import '../domain/i_word_repository.dart';
import '../domain/lemmatizer.dart';
import '../domain/sentence_quality_filter.dart';
import '../domain/tatoeba_sentence.dart';
import '../domain/word_categorizer_service.dart';
import '../domain/word_details.dart';

typedef TranslationResolver = Future<String?> Function(String term);

class EnrichmentProgress {
  final int addedWords;
  final int targetWords;
  final int sentencesAnalyzed;

  const EnrichmentProgress({
    required this.addedWords,
    required this.targetWords,
    required this.sentencesAnalyzed,
  });
}

enum EnrichmentRunStatus {
  quotaAlreadyReached,
  completed,
  cancelled,
  networkError,
  sourceExhausted,
}

class EnrichmentRunResult {
  final EnrichmentRunStatus status;
  final int addedWords;
  final int targetWords;
  final int sentencesAnalyzed;
  final String? errorMessage;

  const EnrichmentRunResult({
    required this.status,
    required this.addedWords,
    required this.targetWords,
    required this.sentencesAnalyzed,
    this.errorMessage,
  });
}

class VocabEnrichmentService {
  final IWordRepository wordRepository;
  final TatoebaService tatoebaService;
  final WiktionaryService wiktionaryService;
  final SentenceQualityFilter qualityFilter;
  final TranslationResolver? _externalTranslationResolver;

  VocabEnrichmentService({
    required this.wordRepository,
    TatoebaService? tatoebaService,
    WiktionaryService? wiktionaryService,
    SentenceQualityFilter? qualityFilter,
    TranslationResolver? translationResolver,
  })  : tatoebaService = tatoebaService ?? TatoebaService(),
        wiktionaryService = wiktionaryService ?? WiktionaryService(),
        qualityFilter = qualityFilter ?? const SentenceQualityFilter(),
        _externalTranslationResolver = translationResolver;

  bool Function(String)? _knownWordChecker(String language) {
    return WordFrequencyService.wordlistSize(language) > 0
        ? (w) => WordFrequencyService.isKnownWord(w, language: language)
        : null;
  }

  /// Quota de mots propre au niveau (barème CECRL incrémental) :
  /// A1 = 500, A2 = +700, B1 = +1000, B2 = +1300 (deltas des cibles cumulées).
  static int levelQuota(CefrLevel level) {
    if (level.index == 0) return level.targetWordCount;
    return level.targetWordCount - CefrLevel.values[level.index - 1].targetWordCount;
  }

  /// Traduction dans la langue d'interface d'un terme, résolue sur le
  /// Wiktionnaire : forme de surface puis lemme (« made » → « make »). Sans
  /// traduction disponible, renvoie `null` afin de rejeter le candidat plutôt
  /// que d'enregistrer une carte sans traduction valide.
  Future<String?> resolveTranslation(
    String term, {
    String language = 'en',
  }) async {
    final resolved = await resolveTranslationsBatch(
      [term],
      language: language,
    );
    return resolved[term.trim().toLowerCase()];
  }

  /// Résolution batch des traductions pour une liste de termes : en une passe
  /// via [WiktionaryService.fetchTranslationsBatch] (ou via le resolver externe
  /// injecté en test), avec repli sur le lemme vérifié.
  Future<Map<String, String?>> resolveTranslationsBatch(
    List<String> terms, {
    String language = 'en',
  }) async {
    final detailed = await resolveTranslationsDetailedBatch(
      terms,
      language: language,
    );
    final result = <String, String?>{};
    for (final entry in detailed.entries) {
      String? first;
      for (final item in entry.value) {
        final cleaned = item.term.trim();
        if (cleaned.isNotEmpty) {
          first = cleaned;
          break;
        }
      }
      result[entry.key] = first;
    }
    return result;
  }

  /// Résolution batch détaillée conservant la catégorie grammaticale (`pos`)
  /// de chaque traduction Wiktionnaire pour désambiguïser noms et verbes.
  Future<Map<String, List<WordTranslation>>> resolveTranslationsDetailedBatch(
    List<String> terms, {
    String language = 'en',
  }) async {
    final normalizedTerms = <String>[];
    final seen = <String>{};
    for (final raw in terms) {
      final clean = raw.trim().toLowerCase();
      if (clean.isNotEmpty && seen.add(clean)) {
        normalizedTerms.add(clean);
      }
    }
    if (normalizedTerms.isEmpty) return const {};

    final external = _externalTranslationResolver;
    if (external != null) {
      final result = <String, List<WordTranslation>>{};
      for (final clean in normalizedTerms) {
        final resolved = (await external(clean))?.trim();
        result[clean] = (resolved != null && resolved.isNotEmpty)
            ? [WordTranslation(language: language, term: resolved)]
            : const [];
      }
      return result;
    }

    final knownCheck = _knownWordChecker(language);
    final lemmaByTerm = <String, String>{};
    final allLookups = <String>{};
    for (final clean in normalizedTerms) {
      allLookups.add(clean);
      final lemma = lemmatizeVerified(
        clean,
        language: language,
        isKnownWord: knownCheck,
      );
      if (lemma.isNotEmpty && lemma != clean) {
        lemmaByTerm[clean] = lemma;
        allLookups.add(lemma);
      }
    }

    Map<String, List<WordTranslation>> batchTranslations;
    try {
      batchTranslations = await wiktionaryService.fetchTranslationsBatch(
        allLookups.toList(growable: false),
      );
    } catch (_) {
      batchTranslations = const {};
    }

    List<WordTranslation> nonEmptyOnly(List<WordTranslation>? list) {
      if (list == null || list.isEmpty) return const [];
      return list
          .where((t) => t.term.trim().isNotEmpty)
          .toList(growable: false);
    }

    final result = <String, List<WordTranslation>>{};
    for (final clean in normalizedTerms) {
      var options = nonEmptyOnly(batchTranslations[clean]);
      if (options.isEmpty) {
        final lemma = lemmaByTerm[clean];
        if (lemma != null) {
          options = nonEmptyOnly(batchTranslations[lemma]);
        }
      }
      result[clean] = options;
    }
    return result;
  }

  static ({String translation, String pos})? selectTranslationAndPos({
    required List<WordTranslation> options,
    required String? expectedPos,
    required String targetSentence,
  }) {
    final valid = options
        .where((t) => t.term.trim().isNotEmpty)
        .toList(growable: false);
    if (valid.isEmpty) return null;

    final List<WordTranslation> pool;
    if (expectedPos != null) {
      final exact = valid
          .where((t) => t.pos == expectedPos)
          .toList(growable: false);
      if (exact.isNotEmpty) {
        pool = exact;
      } else {
        final untagged = valid
            .where((t) => t.pos == null)
            .toList(growable: false);
        if (untagged.isNotEmpty) {
          pool = untagged;
        } else {
          // Wiktionary a explicitement renvoyé une autre catégorie
          // grammaticale (ex. nom uniquement alors que la phrase est un verbe)
          // : on rejette plutôt que d'enregistrer un faux sens.
          return null;
        }
      }
    } else {
      pool = valid;
    }

    var chosen = pool.first;
    if (pool.length > 1 && targetSentence.trim().isNotEmpty) {
      var bestScore = 0;
      for (final candidate in pool) {
        final score = ContextualPosTagger.translationContextOverlapScore(
          candidateTranslation: candidate.term,
          translatedSentence: targetSentence,
        );
        if (score > bestScore) {
          bestScore = score;
          chosen = candidate;
        }
      }
    }

    final resolvedPos = expectedPos ?? chosen.pos ?? 'noun';
    return (translation: chosen.term.trim(), pos: resolvedPos);
  }

  /// Pipeline automatique d'enrichissement sur Tatoeba API v1 :
  /// - cible les mots manquants du niveau actif (wordlist embarquée Issue 31,
  ///   filtrée pour exclure les formes dont le lemme appartient à un autre
  ///   niveau CECRL) par paquets OR ManticoreSearch ([orBatchSize], `limit=50`) ;
  /// - extrait opportunément tous les candidats du niveau présents dans les
  ///   50 phrases reçues, puis recouvre le reste via tirage aléatoire paginé ;
  /// - recouvre les appels Wiktionary batch avec le fetch Tatoeba suivant dès
  ///   que la vague courante ne couvre pas encore tout le reliquat.
  ///
  /// Concurrence : Tatoeba limitant chaque client à ~1 requête / 3 s,
  /// [tatoebaConcurrency] vaut `1` par défaut afin d'éviter l'accumulation de
  /// latence et les timeouts en cascade.
  Future<EnrichmentRunResult> runToQuota({
    required CefrLevel level,
    void Function(EnrichmentProgress progress)? onProgress,
    bool Function()? isCancelled,
    int batchSize = TatoebaService.maxPageSize,
    int orBatchSize = 40,
    int maxConsecutiveNetworkErrors = 3,
    @Deprecated('Use maxConsecutiveNetworkErrors instead')
    int? maxConsecutiveEmptyFetches,
    int maxBatches = 800,
    int randomBatchEvery = 8,
    int tatoebaConcurrency = 1,
    int? quotaOverride,
    String language = 'en',
    String interfaceLanguage = 'fr',
  }) async {
    final quota = quotaOverride ?? levelQuota(level);
    final maxNetworkErrors =
        (maxConsecutiveEmptyFetches ?? maxConsecutiveNetworkErrors).clamp(1, 100);
    final concurrencyLimit = tatoebaConcurrency.clamp(1, 8);
    final effectiveBatchSize = batchSize.clamp(1, TatoebaService.maxPageSize);
    final effectiveOrSize = orBatchSize.clamp(1, 60);

    // Paire Tatoeba dérivée des réglages (Issue 73) : langue apprise (contenu)
    // → langue d'interface (traduction).
    final tatoebaFrom = TatoebaService.tatoebaCodeFor(language);
    final tatoebaTo = TatoebaService.tatoebaCodeFor(interfaceLanguage);

    await WordFrequencyService.preloadLanguage(language);
    final existing =
        await wordRepository.getWordsByLevel(level.code, language: language);
    final remaining = quota - existing.length;

    void report(int addedWords, int sentencesAnalyzed) {
      onProgress?.call(EnrichmentProgress(
        addedWords: addedWords,
        targetWords: quota,
        sentencesAnalyzed: sentencesAnalyzed,
      ));
    }

    if (remaining <= 0) {
      return EnrichmentRunResult(
        status: EnrichmentRunStatus.quotaAlreadyReached,
        addedWords: 0,
        targetWords: quota,
        sentencesAnalyzed: 0,
      );
    }

    var added = 0;
    var sentencesAnalyzed = 0;
    var consecutiveNetworkErrors = 0;
    var consecutiveEmptyRandomFetches = 0;
    const maxConsecutiveEmptyRandomFetches = 3;
    var batches = 0;
    var batchesSinceRandom = 0;
    final addedTerms = <String>{};
    final storedTerms = <String>{};
    final targetAttempts = <String, int>{};

    report(added, sentencesAnalyzed);

    final targetState = await _buildTargetState(level, language: language);
    final knownForms = targetState.knownForms;
    final targetQueue = targetState.targetQueue;
    final usedSentences = targetState.usedSentences;

    final hasWordlist = WordFrequencyService.wordlistSize(language) > 0;
    final knownCheck = _knownWordChecker(language);
    final minWords = qualityFilter.minWordsFor(level);
    final maxWords = qualityFilter.maxWordsFor(level);
    String? nextRandomPageUrl;

    Future<({
      bool isRandom,
      List<String> queriedBatch,
      List<TatoebaSentence> sentences,
      TatoebaFetchException? error,
    })> executeFetch() async {
      final useRandomBatch =
          (randomBatchEvery > 0 && batchesSinceRandom >= randomBatchEvery) ||
              targetQueue.isEmpty;

      final targets = <String>[];
      if (!useRandomBatch) {
        while (targets.length < effectiveOrSize && targetQueue.isNotEmpty) {
          final candidate = targetQueue.removeAt(0);
          if (!knownForms.contains(candidate)) {
            targets.add(candidate);
          }
        }
      }
      final isRandom = targets.isEmpty;
      if (isRandom) {
        batchesSinceRandom = 0;
      } else {
        batchesSinceRandom++;
      }
      batches++;

      try {
        if (isRandom) {
          if (nextRandomPageUrl != null) {
            final page = await tatoebaService.searchSentencesPage(
              from: tatoebaFrom,
              to: tatoebaTo,
              random: true,
              pageSize: effectiveBatchSize,
              wordCountMin: minWords,
              wordCountMax: maxWords,
              nextPageUrl: nextRandomPageUrl,
            );
            nextRandomPageUrl = page.nextUrl;
            return (
              isRandom: true,
              queriedBatch: const <String>[],
              sentences: page.sentences,
              error: null,
            );
          }
          final sentences = await tatoebaService.searchSentences(
            from: tatoebaFrom,
            to: tatoebaTo,
            random: true,
            pageSize: effectiveBatchSize,
            wordCountMin: minWords,
            wordCountMax: maxWords,
          );
          return (
            isRandom: true,
            queriedBatch: const <String>[],
            sentences: sentences,
            error: null,
          );
        }

        final sentences = targets.length == 1
            ? await tatoebaService.getExamplesForWord(
                word: targets.single,
                from: tatoebaFrom,
                to: tatoebaTo,
                limit: effectiveBatchSize,
              )
            : await tatoebaService.searchSentencesForWords(
                words: targets,
                from: tatoebaFrom,
                to: tatoebaTo,
                limit: effectiveBatchSize,
                random: true,
                wordCountMin: minWords,
                wordCountMax: maxWords,
              );
        return (
          isRandom: false,
          queriedBatch: targets,
          sentences: sentences,
          error: null,
        );
      } on TatoebaFetchException catch (e) {
        return (
          isRandom: isRandom,
          queriedBatch: targets,
          sentences: const <TatoebaSentence>[],
          error: e,
        );
      } catch (e) {
        return (
          isRandom: isRandom,
          queriedBatch: targets,
          sentences: const <TatoebaSentence>[],
          error: TatoebaFetchException('Tatoeba fetch failed: $e', cause: e),
        );
      }
    }

    Future<List<({
      bool isRandom,
      List<String> queriedBatch,
      List<TatoebaSentence> sentences,
      TatoebaFetchException? error,
    })>> fetchWave(int count) async {
      if (count <= 1) {
        return [await executeFetch()];
      }
      final futures = <Future<({
        bool isRandom,
        List<String> queriedBatch,
        List<TatoebaSentence> sentences,
        TatoebaFetchException? error,
      })>>[];
      for (var i = 0; i < count && batches < maxBatches; i++) {
        futures.add(executeFetch());
      }
      return Future.wait(futures);
    }

    Future<List<({
      bool isRandom,
      List<String> queriedBatch,
      List<TatoebaSentence> sentences,
      TatoebaFetchException? error,
    })>>? prefetchedWave;

    while (added < remaining) {
      if (isCancelled?.call() ?? false) {
        return EnrichmentRunResult(
          status: EnrichmentRunStatus.cancelled,
          addedWords: added,
          targetWords: quota,
          sentencesAnalyzed: sentencesAnalyzed,
        );
      }

      final List<({
        bool isRandom,
        List<String> queriedBatch,
        List<TatoebaSentence> sentences,
        TatoebaFetchException? error,
      })> readyBatch;

      if (prefetchedWave != null) {
        readyBatch = await prefetchedWave;
        prefetchedWave = null;
      } else {
        if (batches >= maxBatches) {
          return EnrichmentRunResult(
            status: EnrichmentRunStatus.sourceExhausted,
            addedWords: added,
            targetWords: quota,
            sentencesAnalyzed: sentencesAnalyzed,
            errorMessage:
                'Le volume de phrases disponibles a été atteint sans couvrir tout le '
                'quota. Les ajouts sont conservés : relance plus tard pour compléter.',
          );
        }
        final remainingNeeded = remaining - added;
        final errorBudget = maxNetworkErrors - consecutiveNetworkErrors;
        var waveSize = consecutiveNetworkErrors > 0
            ? 1
            : (concurrencyLimit < errorBudget ? concurrencyLimit : errorBudget);
        if (remainingNeeded < waveSize) waveSize = remainingNeeded;
        if (waveSize < 1) waveSize = 1;
        readyBatch = await fetchWave(waveSize);
      }

      if (isCancelled?.call() ?? false) {
        return EnrichmentRunResult(
          status: EnrichmentRunStatus.cancelled,
          addedWords: added,
          targetWords: quota,
          sentencesAnalyzed: sentencesAnalyzed,
        );
      }

      var hadAnySuccess = false;
      var hadAnyError = false;
      final selectedWaveSentences = <TatoebaSentence>[];
      final requeueCandidates = <String>[];
      final waveQueriedTargets = <String>{};

      for (final item in readyBatch) {
        if (item.error != null) {
          hadAnyError = true;
          continue;
        }
        hadAnySuccess = true;
        waveQueriedTargets.addAll(item.queriedBatch);
        if (item.sentences.isEmpty) {
          if (item.isRandom && targetQueue.isEmpty) {
            consecutiveEmptyRandomFetches++;
          }
        } else {
          consecutiveEmptyRandomFetches = 0;
          selectedWaveSentences.addAll(
            qualityFilter.selectDiverseBatch(
              item.sentences,
              level: level,
              maxSentences: effectiveBatchSize,
              language: language,
            ),
          );
          // Si Tatoeba a plafonné la réponse à 50 phrases, certains mots du lot
          // OR ont pu être éclipsés : on pourra les remettre une fois en queue.
          if (item.queriedBatch.length > 1 &&
              item.sentences.length >= (effectiveBatchSize - 5).clamp(1, 50)) {
            requeueCandidates.addAll(item.queriedBatch);
          }
        }
      }

      if (hadAnySuccess) {
        consecutiveNetworkErrors = 0;
      } else if (hadAnyError) {
        consecutiveNetworkErrors++;
        if (consecutiveNetworkErrors >= maxNetworkErrors) {
          return EnrichmentRunResult(
            status: EnrichmentRunStatus.networkError,
            addedWords: added,
            targetWords: quota,
            sentencesAnalyzed: sentencesAnalyzed,
            errorMessage:
                'Impossible de joindre Tatoeba. Ta progression est sauvegardée : '
                'relance « Enrichir mon niveau » pour reprendre.',
          );
        }
      }

      if (targetQueue.isEmpty &&
          consecutiveEmptyRandomFetches >= maxConsecutiveEmptyRandomFetches) {
        return EnrichmentRunResult(
          status: EnrichmentRunStatus.sourceExhausted,
          addedWords: added,
          targetWords: quota,
          sentencesAnalyzed: sentencesAnalyzed,
          errorMessage:
              'Le volume de phrases disponibles a été atteint sans couvrir tout le '
              'quota. Les ajouts sont conservés : relance plus tard pour compléter.',
        );
      }

      if (selectedWaveSentences.isEmpty) continue;

      final sentences = qualityFilter.deduplicate(selectedWaveSentences);
      if (sentences.isEmpty) continue;

      final needed = remaining - added;
      final pendingGroups = <List<({
        ExtractedCandidateWord candidate,
        TatoebaSentence sentence,
        String cardTerm,
        String lemma,
        String sentenceKey,
      })>>[];
      final seenInWave = <String>{};
      final waveSentenceKeys = <String>{};

      for (final sentence in sentences) {
        if (isCancelled?.call() ?? false) break;
        if (pendingGroups.length >= needed && requeueCandidates.isEmpty) break;

        final sentenceKey = _normalizeSentenceKey(sentence.textSource);
        if (sentenceKey.isEmpty ||
            usedSentences.contains(sentenceKey) ||
            !waveSentenceKeys.add(sentenceKey)) {
          continue;
        }

        sentencesAnalyzed++;
        report(added, sentencesAnalyzed);

        final candidates = await tatoebaService.analyzeSentenceWords(
          sentence: sentence.textSource,
          wordRepository: wordRepository,
          language: language,
          knownForms: knownForms,
        );

        final sentenceCandidates = <({
          ExtractedCandidateWord candidate,
          TatoebaSentence sentence,
          String cardTerm,
          String lemma,
          String sentenceKey,
          bool isQueried,
          int order,
        })>[];
        final seenCardInSentence = <String>{};

        for (var idx = 0; idx < candidates.length; idx++) {
          final candidate = candidates[idx];
          final term = candidate.term.trim().toLowerCase();
          seenInWave.add(term);
          if (candidate.estimatedLevel != level) continue;
          if (candidate.isAlreadyInDb) continue;
          if (addedTerms.contains(candidate.term)) continue;

          final lemma = lemmatizeVerified(
            term,
            language: language,
            isKnownWord: knownCheck,
          );
          seenInWave.add(lemma);
          final termKnown =
              WordFrequencyService.isKnownWord(term, language: language);
          final lemmaKnown = lemma != term &&
              WordFrequencyService.isKnownWord(lemma, language: language);
          if (hasWordlist && !termKnown && !lemmaKnown) continue;

          final cardTerm =
              (lemma != term && (!hasWordlist || lemmaKnown)) ? lemma : term;
          if (storedTerms.contains(cardTerm)) continue;
          if (!seenCardInSentence.add(cardTerm)) continue;

          final isQueried = waveQueriedTargets.contains(cardTerm) ||
              waveQueriedTargets.contains(term) ||
              waveQueriedTargets.contains(lemma);
          sentenceCandidates.add((
            candidate: candidate,
            sentence: sentence,
            cardTerm: cardTerm,
            lemma: lemma,
            sentenceKey: sentenceKey,
            isQueried: isQueried,
            order: idx,
          ));
        }

        if (sentenceCandidates.isNotEmpty) {
          sentenceCandidates.sort((a, b) {
            if (a.isQueried != b.isQueried) return a.isQueried ? -1 : 1;
            return a.order.compareTo(b.order);
          });
          pendingGroups.add([
            for (final c in sentenceCandidates.take(3))
              (
                candidate: c.candidate,
                sentence: c.sentence,
                cardTerm: c.cardTerm,
                lemma: c.lemma,
                sentenceKey: c.sentenceKey,
              ),
          ]);
        }
      }

      if (requeueCandidates.isNotEmpty) {
        for (final target in requeueCandidates) {
          if (!seenInWave.contains(target) && !knownForms.contains(target)) {
            final tries = (targetAttempts[target] ?? 0) + 1;
            targetAttempts[target] = tries;
            if (tries < 2) {
              targetQueue.add(target);
            }
          }
        }
      }

      if (isCancelled?.call() ?? false) {
        return EnrichmentRunResult(
          status: EnrichmentRunStatus.cancelled,
          addedWords: added,
          targetWords: quota,
          sentencesAnalyzed: sentencesAnalyzed,
        );
      }

      if (pendingGroups.isEmpty) continue;

      // Recouvrement producteur/consommateur : tant que cette vague ne couvre
      // pas tout le reliquat, on lance la requête Tatoeba suivante en parallèle
      // de la résolution Wiktionary + écriture SQLite.
      if (concurrencyLimit == 1 &&
          added + pendingGroups.length < remaining &&
          batches < maxBatches &&
          !(isCancelled?.call() ?? false)) {
        prefetchedWave = fetchWave(1);
      }

      final termsToResolve = <String>[];
      final seenResolve = <String>{};
      for (final group in pendingGroups) {
        for (final item in group) {
          final preTranslated = item.candidate.translation?.trim() ?? '';
          if (preTranslated.isEmpty && seenResolve.add(item.cardTerm)) {
            termsToResolve.add(item.cardTerm);
          }
        }
      }

      final detailedTranslations = termsToResolve.isNotEmpty
          ? await resolveTranslationsDetailedBatch(
              termsToResolve,
              language: language,
            )
          : const <String, List<WordTranslation>>{};

      if (isCancelled?.call() ?? false) {
        return EnrichmentRunResult(
          status: EnrichmentRunStatus.cancelled,
          addedWords: added,
          targetWords: quota,
          sentencesAnalyzed: sentencesAnalyzed,
        );
      }

      final toInsert = <WordBatchEntry>[];
      final insertedMeta = <({
        String cardTerm,
        String lemma,
        String surface,
        String rawSurface,
        String sentenceKey,
      })>[];
      final insertedCardsInWave = <String>{};
      final insertedSurfaceInWave = <String>{};

      for (final group in pendingGroups) {
        if (toInsert.length >= remaining - added) break;

        for (final item in group) {
          if (insertedCardsInWave.contains(item.cardTerm) ||
              insertedSurfaceInWave.contains(item.candidate.term)) {
            continue;
          }

          final preTranslated = item.candidate.translation?.trim() ?? '';
          final String translation;
          final String resolvedPos;
          if (preTranslated.isNotEmpty) {
            translation = preTranslated;
            resolvedPos = item.candidate.pos ?? 'noun';
          } else {
            final options =
                detailedTranslations[item.cardTerm] ?? const <WordTranslation>[];
            final picked = selectTranslationAndPos(
              options: options,
              expectedPos: item.candidate.pos,
              targetSentence: item.sentence.textTarget,
            );
            if (picked == null) continue;
            translation = picked.translation;
            resolvedPos = picked.pos;
          }

          insertedCardsInWave.add(item.cardTerm);
          insertedSurfaceInWave.add(item.candidate.term);
          toInsert.add(
            WordBatchEntry(
              term: item.cardTerm,
              translation: translation,
              contextSentence: item.sentence.textSource,
              category: item.candidate.suggestedCategory ?? 'Daily Life & Home',
              level: level.code,
              language: language,
              targetLanguage: interfaceLanguage,
              pos: resolvedPos,
              frequencyScore: item.candidate.frequencyScore,
              lemma: item.lemma,
            ),
          );
          insertedMeta.add((
            cardTerm: item.cardTerm,
            lemma: item.lemma,
            surface: item.candidate.term.trim().toLowerCase(),
            rawSurface: item.candidate.term,
            sentenceKey: item.sentenceKey,
          ));
          // Au plus un mot retenu par phrase unique.
          break;
        }
      }

      if (toInsert.isNotEmpty) {
        final persisted = await wordRepository.addWordsBatch(toInsert);
        for (final meta in insertedMeta) {
          knownForms.add(meta.cardTerm);
          knownForms.add(meta.lemma);
          knownForms.add(meta.surface);
          storedTerms.add(meta.cardTerm);
          addedTerms.add(meta.rawSurface);
          usedSentences.add(meta.sentenceKey);
        }
        added += persisted.length;
        report(added, sentencesAnalyzed);
      }
    }

    return EnrichmentRunResult(
      status: EnrichmentRunStatus.completed,
      addedWords: added,
      targetWords: quota,
      sentencesAnalyzed: sentencesAnalyzed,
    );
  }

  static String _normalizeSentenceKey(String text) =>
      text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Construit simultanément l'ensemble en mémoire [knownForms] des termes et
  /// lemmes déjà en base, la liste des phrases d'exemple déjà utilisées et la
  /// file de mots-cibles query-first (Issue 33).
  Future<({
    Set<String> knownForms,
    List<String> targetQueue,
    Set<String> usedSentences,
  })> _buildTargetState(
    CefrLevel level, {
    required String language,
  }) async {
    final knownCheck = _knownWordChecker(language);
    final knownForms = <String>{};
    final usedSentences = <String>{};
    for (final word in await wordRepository.getAllWords(language: language)) {
      final sentenceKey = _normalizeSentenceKey(word.contextSentence);
      if (sentenceKey.isNotEmpty) usedSentences.add(sentenceKey);

      final term = word.term.trim().toLowerCase();
      if (term.isEmpty) continue;
      knownForms.add(term);
      knownForms.add(
        lemmatizeVerified(term, language: language, isKnownWord: knownCheck),
      );
      final lemma = word.lemma?.trim().toLowerCase();
      if (lemma != null && lemma.isNotEmpty) knownForms.add(lemma);
    }

    const frequencyService = WordFrequencyService();
    final hasWordlist = WordFrequencyService.wordlistSize(language) > 0;
    // Les contractions (it's, don't…) sont exclues : l'extraction de candidats
    // sépare l'apostrophe, elles ne seraient jamais retrouvées dans une phrase.
    final seenLemmas = <String>{};
    final candidates = frequencyService.wordsAtLevel(level, language: language)
        .where((word) => level != CefrLevel.b2 || word.length >= 3)
        .where((word) => !SentenceQualityFilter.stopwordsFor(language).contains(word))
        .where((word) => !word.contains("'") && !word.contains("’"))
        .where((word) {
          final lemma = lemmatizeVerified(
            word,
            language: language,
            isKnownWord: knownCheck,
          );
          if (knownForms.contains(word) || knownForms.contains(lemma)) {
            return false;
          }
          // Exclut les formes dont le lemme est promu à un autre niveau
          // (ex. « actresses » B2 -> « actress » A2) pour éviter des requêtes à vide.
          if (hasWordlist &&
              frequencyService.determineLevel(word, language: language) != level) {
            return false;
          }
          return seenLemmas.add(lemma);
        })
        .toList();

    final byDomain = <String, List<String>>{};
    const categorizer = WordCategorizerService();
    for (final word in candidates) {
      byDomain.putIfAbsent(categorizer.categorizeWord(word), () => []).add(word);
    }

    final domainQueues = byDomain.values.toList(growable: false);
    final ordered = <String>[];
    for (var rank = 0; ordered.length < candidates.length; rank++) {
      for (final queue in domainQueues) {
        if (rank < queue.length) ordered.add(queue[rank]);
      }
    }
    return (
      knownForms: knownForms,
      targetQueue: ordered,
      usedSentences: usedSentences,
    );
  }
}
