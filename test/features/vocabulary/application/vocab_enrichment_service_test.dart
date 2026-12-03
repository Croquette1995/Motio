import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/features/settings/domain/cefr_level.dart';
import 'package:lexiflow/src/features/vocabulary/application/vocab_enrichment_service.dart';
import 'package:lexiflow/src/features/vocabulary/data/drift_word_repository.dart';
import 'package:lexiflow/src/features/vocabulary/data/tatoeba_service.dart';
import 'package:lexiflow/src/features/vocabulary/data/wiktionary_service.dart';
import 'package:lexiflow/src/features/vocabulary/domain/i_word_repository.dart';
import 'package:lexiflow/src/features/vocabulary/domain/tatoeba_sentence.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word_details.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word_frequency_service.dart';

/// Fake Tatoeba pour la boucle query-first (Issue 33) : chaque requête ciblée
/// renvoie une phrase contenant le mot demandé ; le tirage aléatoire est
/// tracé séparément et renvoie un lot fixe (vide par défaut).
class _QueryFirstTatoebaService extends TatoebaService {
  final Map<String, int> wordFetches = {};
  final List<String> parkedWords = [];
  int randomFetches = 0;
  int emptyEvery = 0;

  @override
  Future<List<TatoebaSentence>> searchSentences({
    String from = 'eng',
    String to = 'fra',
    String query = '',
    bool random = true,
    int pageSize = 5,
    int wordCountMin = 3,
    int wordCountMax = 12,
  }) async {
    final clean = query.trim();
    if (clean.isEmpty) {
      randomFetches++;
      return const [];
    }
    final words = clean
        .split('|')
        .map((w) => w.replaceAll('"', '').trim())
        .where((w) => w.isNotEmpty);
    final results = <TatoebaSentence>[];
    for (final word in words) {
      results.addAll(
        await getExamplesForWord(
          word: word,
          from: from,
          to: to,
          limit: pageSize,
          random: random,
        ),
      );
    }
    return results;
  }

  @override
  Future<List<TatoebaSentence>> getExamplesForWord({
    required String word,
    String from = 'eng',
    String to = 'fra',
    int limit = 10,
    bool random = false,
  }) async {
    wordFetches[word] = (wordFetches[word] ?? 0) + 1;
    if (emptyEvery > 0 && wordFetches.length % emptyEvery == 0) {
      parkedWords.add(word);
      return [];
    }
    return [sentenceOf('the $word wandered station feedback')];
  }

  TatoebaSentence sentenceOf(String textSource) => TatoebaSentence(
        id: textSource.hashCode,
        textSource: textSource,
        textTarget: 'traduction $textSource',
      );
}

class _PagedTatoebaService extends TatoebaService {
  _PagedTatoebaService(this.pages, {this.throwWhenExhausted = false});

  final List<List<TatoebaSentence>> pages;
  final bool throwWhenExhausted;
  int _page = 0;
  int fetchCalls = 0;

  @override
  Future<List<TatoebaSentence>> searchSentences({
    String from = 'eng',
    String to = 'fra',
    String query = '',
    bool random = true,
    int pageSize = 5,
    int wordCountMin = 3,
    int wordCountMax = 12,
  }) async {
    fetchCalls++;
    if (_page >= pages.length) {
      if (throwWhenExhausted) {
        throw const TatoebaFetchException('Network unreachable');
      }
      return [];
    }
    final page = pages[_page];
    _page++;
    return page;
  }
}

/// Wiktionary factice (Issue 34) : seule la page du lemme « make » porte une
/// traduction française ; « obsoleteword » n'a qu'une définition anglaise.
class _FakeWiktionaryService extends WiktionaryService {
  int batchCalls = 0;

  @override
  Future<WordDetails> fetchWordDetails(String rawTerm) async {
    final word = rawTerm.trim().toLowerCase();
    if (word == 'make') {
      return const WordDetails(
        term: 'make',
        translations: [
          WordTranslation(language: 'Français', term: 'faire'),
        ],
      );
    }
    if (word == 'obsoleteword') {
      return const WordDetails(
        term: 'obsoleteword',
        definitions: [
          WordDefinition(partOfSpeech: 'Noun', text: 'A grub or maggot.'),
        ],
      );
    }
    return WordDetails(term: word);
  }

  @override
  Future<Map<String, List<WordTranslation>>> fetchTranslationsBatch(
    List<String> terms, {
    int batchSize = WiktionaryService.maxBatchTitles,
  }) async {
    batchCalls++;
    final map = <String, List<WordTranslation>>{};
    for (final term in terms) {
      final clean = term.trim().toLowerCase();
      if (clean.isEmpty) continue;
      map[clean] = (await fetchWordDetails(clean)).translations;
    }
    return map;
  }
}

class _SpyWordRepository implements IWordRepository {
  final DriftWordRepository inner;
  int wordExistsCalls = 0;
  int addWordCalls = 0;
  int addWordsBatchCalls = 0;

  _SpyWordRepository(this.inner);

  @override
  Future<List<Word>> getAllWords({String? language}) =>
      inner.getAllWords(language: language);

  @override
  Future<Word?> getWordById(int id) => inner.getWordById(id);

  @override
  Future<List<Word>> getWordsByCategory(String category, {String? language}) =>
      inner.getWordsByCategory(category, language: language);

  @override
  Future<List<Word>> getWordsByLevel(String level, {String? language}) =>
      inner.getWordsByLevel(level, language: language);

  @override
  Future<List<String>> getCategories({String? language}) =>
      inner.getCategories(language: language);

  @override
  Future<bool> wordExists(String term, {String language = 'en'}) {
    wordExistsCalls++;
    return inner.wordExists(term, language: language);
  }

  @override
  Future<Word> addWord({
    required String term,
    required String translation,
    required String contextSentence,
    required String category,
    required String level,
    String pos = 'noun',
    String language = 'en',
    String targetLanguage = 'fr',
    double frequencyScore = 4.0,
    String? lemma,
  }) {
    addWordCalls++;
    return inner.addWord(
      term: term,
      translation: translation,
      contextSentence: contextSentence,
      category: category,
      level: level,
      pos: pos,
      language: language,
      targetLanguage: targetLanguage,
      frequencyScore: frequencyScore,
      lemma: lemma,
    );
  }

  @override
  Future<List<Word>> addWordsBatch(List<WordBatchEntry> entries) {
    addWordsBatchCalls++;
    return inner.addWordsBatch(entries);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase testDb;
  late DriftWordRepository repo;

  setUpAll(() async {
    await WordFrequencyService.preloadLanguage('en');
  });

  setUp(() async {
    testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();
    repo = DriftWordRepository(testDb);
  });

  tearDown(() async {
    await testDb.close();
  });

  Future<String> quickTranslation(String term) async => 'trad-$term';

  // 'dog', 'money', 'works' : Zipf wordfreq >= 5.1 (A1) hors seeds.
  // 'station' : A2 (5.01) et 'feedback' : B1 (4.32), hors niveau actif.
  // Les phrases font au moins 4 mots : seuil du filtre qualité A1 (Issue 28).
  TatoebaSentence sentenceOf(String textSource) => TatoebaSentence(
        id: textSource.hashCode,
        textSource: textSource,
        textTarget: 'traduction $textSource',
      );

  group('VocabEnrichmentService.levelQuota', () {
    test('follows the incremental CECRL scale', () {
      expect(VocabEnrichmentService.levelQuota(CefrLevel.a1), 500);
      expect(VocabEnrichmentService.levelQuota(CefrLevel.a2), 700);
      expect(VocabEnrichmentService.levelQuota(CefrLevel.b1), 1000);
      expect(VocabEnrichmentService.levelQuota(CefrLevel.b2), 1300);
    });
  });

  group('VocabEnrichmentService.runToQuota', () {
    test('stops immediately (idempotent) when the quota is already reached',
        () async {
      final service = VocabEnrichmentService(
        wordRepository: repo,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 20,
      );

      expect(result.status, EnrichmentRunStatus.quotaAlreadyReached);
      expect(result.addedWords, 0);
      expect(result.targetWords, 20);
    });

    test('fills the quota with active-level words only, without duplicates',
        () async {
      final tatoeba = _PagedTatoebaService([
        [sentenceOf('the dog wandered station feedback')],
        [sentenceOf('the money wandered station feedback')],
        [sentenceOf('she works wandering station feedback')],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final progressUpdates = <int>[];
      final result = await service.runToQuota(
        level: CefrLevel.a1,
        onProgress: (p) => progressUpdates.add(p.addedWords),
        quotaOverride: 23, // 20 seeds A1 + 3 mots attendus
      );

      final words = await repo.getWordsByLevel('A1');
      final addedTerms = words
          .map((w) => w.term)
          .where((t) => ['dog', 'money', 'work'].contains(t))
          .toList();

      expect(result.status, EnrichmentRunStatus.completed);
      expect(result.addedWords, 3);
      expect(addedTerms.toSet(), {'dog', 'money', 'work'},
          reason: 'seuls les mots du niveau actif sont ajoutés, sur le lemme '
              '« works » → « work » (Issue 34), sans doublon ni réemploi de phrase');
      expect(result.sentencesAnalyzed, 3,
          reason: 'un mot maximum par phrase unique ; arrêt dès quota atteint');
      expect(progressUpdates, isNotEmpty);
      expect(progressUpdates.first, 0);
      expect(progressUpdates.last, 3);
    });

    test('ignores words outside the active level', () async {
      final a2Seeds = await repo.getWordsByLevel('A2');
      final tatoeba = _PagedTatoebaService([
        [sentenceOf('the station feedback was clear')],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a2,
        quotaOverride: 11, // 10 seeds A2 : aucun nouveau mot ne doit sortir
      );

      expect(result.addedWords, 0,
          reason: 'station (seed) ignoré, feedback (B1) hors niveau');
      final words = await repo.getWordsByLevel('A2');
      expect(words, hasLength(a2Seeds.length),
          reason: 'station (seed) ignoré, feedback (B1) hors niveau : aucun '
              'nouveau mot A2 ajouté');
    });

    test('stops cleanly after consecutive network errors (TatoebaFetchException)',
        () async {
      final tatoeba = _PagedTatoebaService([], throwWhenExhausted: true);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        isCancelled: () => false,
        maxConsecutiveNetworkErrors: 2,
        quotaOverride: 500,
      );

      expect(result.status, EnrichmentRunStatus.networkError);
      expect(result.errorMessage, isNotNull);
      expect(tatoeba.fetchCalls, 2);
      expect(result.sentencesAnalyzed, 0);
    });

    test('reports cancellation and keeps incremental additions', () async {
      final tatoeba = _PagedTatoebaService([
        [sentenceOf('the dog wandered station feedback')],
        [sentenceOf('the money wandered station feedback')],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      var cancelled = true;
      final result = await service.runToQuota(
        level: CefrLevel.a1,
        isCancelled: () => cancelled,
        maxBatches: 2,
        quotaOverride: 22, // 20 seeds + 2 ajoutés attendus
      );

      expect(result.status, EnrichmentRunStatus.cancelled);
      expect(result.addedWords, 0);

      cancelled = false;
      final secondRun = await service.runToQuota(
        level: CefrLevel.a1,
        maxBatches: 2,
        quotaOverride: 22, // 20 seeds + 2 expectés
      );

      expect(secondRun.status, EnrichmentRunStatus.completed);
      expect(secondRun.addedWords, 2);
      final added = await repo.getWordsByLevel('A1');
      expect(added.map((w) => w.term), containsAll(['dog', 'money']));
    });

    test('resumes after interruption without duplicated words', () async {
      final tatoeba = _PagedTatoebaService([
        [sentenceOf('the dog wandered station feedback')],
        [
          sentenceOf('the dog wandered station feedback'),
          sentenceOf('the money wandered station feedback'),
        ],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final firstRun = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 22,
        maxBatches: 1,
      );
      expect(firstRun.status, EnrichmentRunStatus.sourceExhausted);
      expect(firstRun.addedWords, 1);

      final secondRun = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 22,
        maxBatches: 1,
      );
      expect(secondRun.status, EnrichmentRunStatus.completed);
      expect(secondRun.addedWords, 1);

      final words = await repo.getWordsByLevel('A1');
      expect(words.where((w) => w.term == 'dog'), hasLength(1));
      expect(words.where((w) => w.term == 'money'), hasLength(1));
    });

    test('stores translation, sentence context and level code', () async {
      final tatoeba = _PagedTatoebaService([
        [sentenceOf('the money vanished into station feedback')],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 21,
        maxBatches: 1,
      );

      final money =
          (await repo.getWordsByLevel('A1')).firstWhere((w) => w.term == 'money');
      expect(money.translation, 'trad-money');
      expect(money.contextSentence, 'the money vanished into station feedback');
      expect(money.level, 'A1');
      expect(money.category, isNotEmpty, reason: 'catégorie sémantique déduite');
    });
  });

  group('VocabEnrichmentService sentence quality filter (Issue 28)', () {
    test('drops parasitic sentences before analyzing words', () async {
      final tatoeba = _PagedTatoebaService([
        [
          sentenceOf('visit https://spam.example.com today'),
          sentenceOf('the cat drinks warm milk'),
        ],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 21,
        maxBatches: 1,
      );

      expect(result.sentencesAnalyzed, 1,
          reason: 'la phrase parasite (URL) est rejetée avant analyse');
      final words = await repo.getWordsByLevel('A1');
      final terms = words.map((w) => w.term).toList();
      expect(terms.any((t) => t.contains('example') || t.contains('spam')), isFalse);
    });

    test('never processes the same sentence twice in a run', () async {
      final tatoeba = _PagedTatoebaService([
        [
          sentenceOf('the dogs wandered station feedback'),
          sentenceOf('The dogs wandered station feedback!'),
        ],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 22,
        maxBatches: 1,
      );

      expect(result.sentencesAnalyzed, 1, reason: 'anti-doublon de phrases');
      expect(result.addedWords, 1);
    });

    test('processes the most level-relevant sentence first', () async {
      final tatoeba = _PagedTatoebaService([
        [
          sentenceOf('station feedback things matter'),
          sentenceOf('the dogs wandered station feedback'),
        ],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 21, // un seul mot manquant : le meilleur lot gagne
        maxBatches: 1,
      );

      final words = await repo.getWordsByLevel('A1');
      expect(words.map((w) => w.term), contains('thing'),
          reason: 'la phrase la plus riche en mots A1 est traitée en premier');
      expect(result.addedWords, 1);
    });
  });

  group('VocabEnrichmentService query-first loop (Issue 33)', () {
    test('completes the full A1 quota of 500 without sourceExhausted', () async {
      final tatoeba = _QueryFirstTatoebaService();
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(level: CefrLevel.a1);

      expect(result.status, EnrichmentRunStatus.completed,
          reason: 'le pool A1 de la wordlist couvre tout le quota sans épuisement');
      expect(result.addedWords, 480, reason: '500 - 20 seeds A1');
      expect(result.targetWords, 500);
      expect(tatoeba.randomFetches, greaterThan(0),
          reason: 'la part de tirage aléatoire est conservée');
      expect(tatoeba.wordFetches.values.every((c) => c == 1), isTrue,
          reason: 'chaque mot-cible est interrogé au plus une fois par run');
    });

    test('completes the full B2 quota of 1300 without sourceExhausted (Issue 51)',
        () async {
      final existingB2 = await repo.getWordsByLevel('B2', language: 'en');
      final tatoeba = _QueryFirstTatoebaService();
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.b2,
        maxBatches: 3000,
      );

      expect(result.status, EnrichmentRunStatus.completed,
          reason: 'le pool B2 étendu couvre tout le quota sans épuisement');
      expect(result.addedWords, 1300 - existingB2.length,
          reason: '1300 - ${existingB2.length} seeds B2');
      expect(result.targetWords, 1300);
      expect(tatoeba.wordFetches.values.every((c) => c == 1), isTrue,
          reason: 'chaque mot-cible B2 est interrogé au plus une fois par run');
    });

    test('parks target words without an acceptable sentence and moves on',
        () async {
      final tatoeba = _QueryFirstTatoebaService()..emptyEvery = 7;
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 40, // 20 seeds + 20 ajoutés attendus
      );

      expect(result.status, EnrichmentRunStatus.completed);
      expect(result.addedWords, 20);
      expect(tatoeba.parkedWords, isNotEmpty,
          reason: 'des mots-cibles tombent sur une requête vide');
      for (final parked in tatoeba.parkedWords) {
        expect(tatoeba.wordFetches[parked], 1,
            reason: 'un mot garé est essayé une seule fois puis passé');
        final inDb = await repo.wordExists(parked);
        expect(inDb, isFalse,
            reason: 'un mot garé sans phrase acceptable n\'est jamais ajouté');
      }
    });

    test('never adds a card without a sentence and a translation', () async {
      final tatoeba = _QueryFirstTatoebaService()..emptyEvery = 5;
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 40,
      );

      expect(result.status, EnrichmentRunStatus.completed);
      final added = await repo.getWordsByLevel('A1');
      final fresh = added.where((w) => !tatoeba.parkedWords.contains(w.term));
      expect(fresh, isNotEmpty);
      for (final word in fresh) {
        expect(word.contextSentence, isNotEmpty,
            reason: 'règle #58 : toute carte a une phrase source');
        expect(word.translation, isNotEmpty,
            reason: 'règle #58 : toute carte a une traduction');
      }
    });
  });

  group('VocabEnrichmentService card quality (Issue 34)', () {
    test('stores the lemma as the card term, not the inflected form', () async {
      final tatoeba = _PagedTatoebaService([
        [sentenceOf('she made a cake yesterday')],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 21,
        maxBatches: 1,
      );

      expect(result.addedWords, 1);
      final terms =
          (await repo.getWordsByLevel('A1')).map((w) => w.term).toList();
      expect(terms, contains('make'),
          reason: 'la fiche est créée sur le verbe, pas sur la forme conjuguée');
      expect(terms, isNot(contains('made')));
      final make = (await repo.getWordsByLevel('A1'))
          .firstWhere((w) => w.term == 'make');
      expect(make.translation, 'trad-make',
          reason: 'la traduction est résolue sur le lemme');
      expect(make.contextSentence, 'she made a cake yesterday',
          reason: 'la forme fléchie reste visible dans la phrase source');
    });

    test('adds only one card per lemma within a run', () async {
      final tatoeba = _PagedTatoebaService([
        [
          sentenceOf('she made happy station feedback'),
          sentenceOf('he makes happy station feedback'),
        ],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 21,
        maxBatches: 1,
      );

      expect(result.addedWords, 1);
      final words = await repo.getWordsByLevel('A1');
      expect(words.where((w) => w.term == 'make'), hasLength(1));
      expect(words.map((w) => w.term), isNot(contains('makes')));
    });

    test('resolves the translation from the lemma of an inflected form',
        () async {
      final service = VocabEnrichmentService(
        wordRepository: repo,
        wiktionaryService: _FakeWiktionaryService(),
      );

      expect(await service.resolveTranslation('made'), 'faire',
          reason: '« made » n\'a pas de traduction propre : le lemme « make » '
              'la fournit');
    });

    test('never stores an English definition as the translation', () async {
      final service = VocabEnrichmentService(
        wordRepository: repo,
        wiktionaryService: _FakeWiktionaryService(),
      );

      expect(await service.resolveTranslation('obsoleteword'), isNull,
          reason: 'sans traduction française, la définition anglaise '
              '(« a grub or maggot ») n\'est jamais enregistrée');
    });

    test('skips candidates without resolved translation during runToQuota',
        () async {
      final tatoeba = _PagedTatoebaService([
        [sentenceOf('the dog made warm bread')],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        wiktionaryService: _FakeWiktionaryService(),
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 21, // 20 seeds + 1 ('make' seul traduit ; 'dog' et 'warm' rejetés)
        maxBatches: 1,
      );

      expect(result.status, EnrichmentRunStatus.completed);
      expect(result.addedWords, 1);
      final words = await repo.getWordsByLevel('A1');
      final addedTerms = words.map((w) => w.term).toSet();
      expect(addedTerms, contains('make'));
      expect(addedTerms, isNot(contains('dog')),
          reason: 'un candidat sans traduction résolue est rejeté');
      expect(addedTerms, isNot(contains('warm')));
      expect(
        words.any((w) => w.translation.contains('Traduction à préciser')),
        isFalse,
      );
    });

    test('persists dynamic language and targetLanguage (interfaceLanguage)',
        () async {
      await WordFrequencyService.preloadLanguage('fr');
      final existingFrA1 = await repo.getWordsByLevel('A1', language: 'fr');
      final tatoeba = _PagedTatoebaService([
        [sentenceOf('le temps reste doux aujourd hui')],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: (term) async => 'en-$term',
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: existingFrA1.length + 1,
        maxBatches: 1,
        language: 'fr',
        interfaceLanguage: 'en',
      );

      expect(result.status, EnrichmentRunStatus.completed);
      expect(result.addedWords, 1);
      final frWords = await repo.getWordsByLevel('A1', language: 'fr');
      final added = frWords.where((w) => w.targetLanguage == 'en').toList();
      expect(added, hasLength(1),
          reason: 'WordsTable.targetLanguage doit refléter interfaceLanguage');
      expect(added.single.language, 'fr');
      expect(added.single.translation, startsWith('en-'));
    });
  });

  group('VocabEnrichmentService source exhaustion', () {
    test('reports sourceExhausted when batches are used up', () async {
      final tatoeba = _PagedTatoebaService([
        [sentenceOf('the moon shines very bright')],
        [sentenceOf('the big sun shines today')],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 500,
        maxBatches: 2,
      );

      expect(result.status, EnrichmentRunStatus.sourceExhausted);
      expect(result.addedWords, lessThan(500));
      expect(result.sentencesAnalyzed, 2);
    });
  });

  group('VocabEnrichmentService verified lemmatization & filtering (Issue 48)',
      () {
    test('stores nothing intact (never noth) and restores valid lemmas',
        () async {
      final tatoeba = _PagedTatoebaService([
        [
          sentenceOf('nothing stays station feedback'),
          sentenceOf('in the morning station feedback'),
        ],
        [
          sentenceOf('she was making station feedback'),
        ],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 23, // 20 seeds + 3 (nothing, morning, make)
        maxBatches: 2,
      );

      expect(result.status, EnrichmentRunStatus.completed);
      final terms =
          (await repo.getWordsByLevel('A1')).map((w) => w.term).toSet();
      expect(terms, contains('nothing'));
      expect(terms, contains('morning'));
      expect(terms, contains('make'));
      expect(terms, isNot(contains('noth')));
      expect(terms, isNot(contains('morn')));
      expect(terms, isNot(contains('mak')));
    });

    test('never adds unknown heuristic-promoted words, proper nouns or fragments',
        () async {
      final tatoeba = _PagedTatoebaService([
        [sentenceOf("Sami won't see 10th foo_bar or xyzzy today")],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      await service.runToQuota(
        level: CefrLevel.a2,
        quotaOverride: 50,
        maxBatches: 1,
      );

      final allTerms = (await repo.getAllWords()).map((w) => w.term).toSet();
      expect(allTerms, isNot(contains('sami')));
      expect(allTerms, isNot(contains('won')));
      expect(allTerms, isNot(contains('10th')));
      expect(allTerms, isNot(contains('foo_bar')));
      expect(allTerms, isNot(contains('xyzzy')));
    });
  });

  group('VocabEnrichmentService acceleration & reliability (Issue 50 / #96)',
      () {
    test('parks 3+ consecutive empty target responses without triggering networkError',
        () async {
      final tatoeba = _PagedTatoebaService([
        const [],
        const [],
        const [],
        const [],
        const [],
        [sentenceOf('the dog likes warm bread')],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 21, // 20 seeds + 1
        maxConsecutiveNetworkErrors: 3,
      );

      expect(result.status, EnrichmentRunStatus.completed);
      expect(result.addedWords, 1);
      expect(tatoeba.fetchCalls, greaterThanOrEqualTo(6));
    });

    test('performs zero SQLite wordExists queries and uses addWordsBatch + fetchTranslationsBatch',
        () async {
      final spyRepo = _SpyWordRepository(repo);
      final wiktionary = _FakeWiktionaryService();
      final tatoeba = _PagedTatoebaService([
        [sentenceOf('she made a cake yesterday')],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: spyRepo,
        tatoebaService: tatoeba,
        wiktionaryService: wiktionary,
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 21,
        maxBatches: 1,
      );

      expect(result.status, EnrichmentRunStatus.completed);
      expect(result.addedWords, 1);
      expect(spyRepo.wordExistsCalls, 0,
          reason: 'knownForms en mémoire supprime tout appel wordExists');
      expect(spyRepo.addWordCalls, 0);
      expect(spyRepo.addWordsBatchCalls, 1);
      expect(wiktionary.batchCalls, 1);
    });

    test('runs bounded concurrent Tatoeba target fetches and respects cancellation',
        () async {
      final gates = <Completer<List<TatoebaSentence>>>[];
      final started = <String>[];
      var callCount = 0;

      final concurrentTatoeba = _ConcurrentStubTatoeba((query) {
        started.add(query);
        callCount++;
        final completer = Completer<List<TatoebaSentence>>();
        gates.add(completer);
        if (callCount == 1) {
          completer.complete([sentenceOf('the dog is very happy')]);
        }
        return completer.future;
      });

      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: concurrentTatoeba,
        translationResolver: quickTranslation,
      );

      var cancelled = false;
      final runFuture = service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 30,
        tatoebaConcurrency: 3,
        isCancelled: () => cancelled,
      );

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(started.length, greaterThanOrEqualTo(3),
          reason: 'la concurrence bornée lance le pool Tatoeba en parallèle');

      cancelled = true;
      for (final gate in gates) {
        if (!gate.isCompleted) {
          gate.complete(const []);
        }
      }

      final result = await runFuture;
      expect(result.status, EnrichmentRunStatus.cancelled);
      expect(result.addedWords, 0);
    });

    test('pipelined OR-batching overlaps Tatoeba prefetch with Wiktionary and cancels immediately',
        () async {
      final startedQueries = <String>[];
      final prefetchGate = Completer<List<TatoebaSentence>>();
      var call = 0;

      final tatoeba = _ConcurrentStubTatoeba((query) {
        startedQueries.add(query);
        call++;
        if (call == 1) {
          return Future.value([sentenceOf('the dog is very happy')]);
        }
        return prefetchGate.future;
      });

      var cancelled = false;
      final wiktionaryGate = Completer<String?>();
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: (term) async {
          if (term == 'dog') {
            return wiktionaryGate.future;
          }
          return 'trad-$term';
        },
      );

      final runFuture = service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 30,
        isCancelled: () => cancelled,
      );

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(startedQueries, hasLength(2),
          reason: 'le 2e lot OR Tatoeba démarre en parallèle de Wiktionary');
      expect(startedQueries.first, contains('|'),
          reason: 'les cibles sont groupées en requête OR ManticoreSearch');

      cancelled = true;
      wiktionaryGate.complete('chien');

      // Annulation immédiate sans attendre prefetchGate !
      final result = await runFuture;
      expect(result.status, EnrichmentRunStatus.cancelled);
    });

    test('clean B2 target queue skips lemma-promoted A1/A2/B1 forms like actresses/authored',
        () async {
      final existingB2 = await repo.getWordsByLevel('B2');
      final capturedQueries = <String>[];
      final tatoeba = _ConcurrentStubTatoeba((query) async {
        capturedQueries.add(query);
        return [
          sentenceOf('my ancestor wore botanical attire for the autograph'),
        ];
      });

      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      await service.runToQuota(
        level: CefrLevel.b2,
        quotaOverride: existingB2.length + 10,
        maxBatches: 1,
      );

      expect(capturedQueries, isNotEmpty);
      final firstBatchTargets = capturedQueries.first.split('|').toSet();
      expect(firstBatchTargets, isNot(contains('actresses')));
      expect(firstBatchTargets, isNot(contains('authored')));
      expect(firstBatchTargets, isNot(contains('ae')));
    });

    test('DriftWordRepository.addWordsBatch persists words and WordProgress rows',
        () async {
      final inserted = await repo.addWordsBatch(const [
        WordBatchEntry(
          term: 'alpha',
          translation: 'alpha-fr',
          contextSentence: 'alpha is first',
          category: 'Daily Life & Home',
          level: 'A1',
          lemma: 'alpha',
        ),
        WordBatchEntry(
          term: 'beta',
          translation: 'beta-fr',
          contextSentence: 'beta is second',
          category: 'Daily Life & Home',
          level: 'A1',
          lemma: 'beta',
        ),
      ]);

      expect(inserted, hasLength(2));
      expect(await repo.wordExists('alpha'), isTrue);
      expect(await repo.wordExists('beta'), isTrue);

      final progressRows = await testDb.select(testDb.wordProgressTable).get();
      final wordIdsWithProgress = progressRows.map((p) => p.wordId).toSet();
      expect(wordIdsWithProgress, containsAll(inserted.map((w) => w.id)));
    });

    test('never reuses the same context sentence for two different words across batches or runs',
        () async {
      final initialWords = await repo.getWordsByLevel('A1');
      final initialIds = initialWords.map((w) => w.id).toSet();
      final tatoeba = _PagedTatoebaService([
        [
          sentenceOf('the dog wandered station feedback'),
          sentenceOf('the money wandered station feedback'),
        ],
        [
          sentenceOf('the dog wandered station feedback'), // déjà utilisée au lot 1 !
          sentenceOf('in the morning station feedback'),
        ],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        translationResolver: quickTranslation,
      );

      final firstRun = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 22,
        maxBatches: 1,
      );
      expect(firstRun.addedWords, 2);

      final secondRun = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 23,
        maxBatches: 1,
      );
      expect(secondRun.addedWords, 1);

      final allA1 = await repo.getWordsByLevel('A1');
      final nonSeed =
          allA1.where((w) => !initialIds.contains(w.id)).toList();
      expect(nonSeed, hasLength(3));
      final uniqueSentences =
          nonSeed.map((w) => w.contextSentence.trim().toLowerCase()).toSet();
      expect(uniqueSentences, hasLength(3),
          reason: 'chaque mot enrichi doit avoir sa propre phrase unique');
    });

    test('selects verb translation and pos=verb when sentence uses a verb (e.g. watch = regarder, not montre)',
        () async {
      final tatoeba = _PagedTatoebaService([
        [
          const TatoebaSentence(
            id: 9901,
            textSource: 'I watch television at night.',
            textTarget: 'Je regarde la télévision le soir.',
          ),
        ],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        wiktionaryService: _PosAwareWiktionaryService({
          'watch': const [
            WordTranslation(language: 'Français', term: 'montre', pos: 'noun'),
            WordTranslation(language: 'Français', term: 'regarder', pos: 'verb'),
          ],
        }),
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 21,
        maxBatches: 1,
      );

      expect(result.addedWords, 1);
      final watch = (await repo.getWordsByLevel('A1'))
          .firstWhere((w) => w.term == 'watch');
      expect(watch.pos, 'verb');
      expect(watch.translation, 'regarder');
    });

    test('rejects mismatched POS translation when Wiktionary only returns the opposite POS',
        () async {
      final tatoeba = _PagedTatoebaService([
        [
          const TatoebaSentence(
            id: 9902,
            textSource: 'You must watch carefully!',
            textTarget: 'Tu dois regarder attentivement !',
          ),
        ],
      ]);
      final service = VocabEnrichmentService(
        wordRepository: repo,
        tatoebaService: tatoeba,
        wiktionaryService: _PosAwareWiktionaryService({
          // Seule la traduction nominale est fournie alors que « must watch » est un verbe.
          'watch': const [
            WordTranslation(language: 'Français', term: 'montre', pos: 'noun'),
          ],
        }),
      );

      final result = await service.runToQuota(
        level: CefrLevel.a1,
        quotaOverride: 21,
        maxBatches: 1,
      );

      expect(result.addedWords, 0);
      expect(await repo.wordExists('watch'), isFalse,
          reason: 'ne jamais enregistrer un nom pour un verbe en contexte');
    });
  });
}

class _PosAwareWiktionaryService extends WiktionaryService {
  final Map<String, List<WordTranslation>> catalog;

  _PosAwareWiktionaryService(this.catalog);

  @override
  Future<Map<String, List<WordTranslation>>> fetchTranslationsBatch(
    List<String> terms, {
    int batchSize = WiktionaryService.maxBatchTitles,
  }) async {
    return {
      for (final term in terms)
        term.trim().toLowerCase():
            catalog[term.trim().toLowerCase()] ?? const <WordTranslation>[],
    };
  }
}

class _ConcurrentStubTatoeba extends TatoebaService {
  final Future<List<TatoebaSentence>> Function(String query) onFetch;

  _ConcurrentStubTatoeba(this.onFetch);

  @override
  Future<List<TatoebaSentence>> getExamplesForWord({
    required String word,
    String from = 'eng',
    String to = 'fra',
    int limit = 10,
    bool random = false,
  }) =>
      onFetch(word);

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
      onFetch(query);
}
