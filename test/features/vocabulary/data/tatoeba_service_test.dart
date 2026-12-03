import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/features/settings/domain/cefr_level.dart';
import 'package:lexiflow/src/features/vocabulary/data/tatoeba_service.dart';
import 'package:lexiflow/src/features/vocabulary/domain/i_word_repository.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';

class FakeWordRepository implements IWordRepository {
  final Set<String> knownTerms = {'cat', 'house', 'water'};
  int wordExistsCalls = 0;

  @override
  Future<List<Word>> getAllWords({String? language}) async => [];

  @override
  Future<Word?> getWordById(int id) async => null;

  @override
  Future<List<Word>> getWordsByCategory(String category, {String? language}) async => [];

  @override
  Future<List<Word>> getWordsByLevel(String level, {String? language}) async => [];

  @override
  Future<List<String>> getCategories({String? language}) async => [];

  @override
  Future<bool> wordExists(String term, {String language = 'en'}) async {
    wordExistsCalls++;
    return knownTerms.contains(term.toLowerCase());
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
  }) async {
    knownTerms.add(term.toLowerCase());
    return Word(
      id: 999,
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
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<List<Word>> addWordsBatch(List<WordBatchEntry> entries) async {
    final added = <Word>[];
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      knownTerms.add(entry.term.toLowerCase());
      added.add(
        Word(
          id: 1000 + i,
          term: entry.term,
          translation: entry.translation,
          contextSentence: entry.contextSentence,
          category: entry.category,
          level: entry.level,
          pos: entry.pos,
          language: entry.language,
          targetLanguage: entry.targetLanguage,
          frequencyScore: entry.frequencyScore,
          lemma: entry.lemma,
          createdAt: DateTime.now(),
        ),
      );
    }
    return added;
  }
}

void main() {
  late TatoebaService service;
  late FakeWordRepository repo;

  setUp(() {
    service = TatoebaService();
    repo = FakeWordRepository();
  });

  group('Paires Tatoeba dérivées (Issue 73)', () {
    test('tatoebaCodeFor mappe les langues apprenables vers ISO 639-3', () {
      expect(TatoebaService.tatoebaCodeFor('en'), 'eng');
      expect(TatoebaService.tatoebaCodeFor('fr'), 'fra');
      expect(TatoebaService.tatoebaCodeFor('de'), 'deu');
      expect(TatoebaService.tatoebaCodeFor('ES'), 'spa');
      expect(TatoebaService.tatoebaCodeFor('it'), 'ita');
      expect(TatoebaService.tatoebaCodeFor('pt'), 'por');
      expect(TatoebaService.tatoebaCodeFor('nl'), 'nld');
      expect(TatoebaService.tatoebaCodeFor('sv'), 'swe');
      expect(TatoebaService.tatoebaCodeFor('ro'), 'ron');
      expect(TatoebaService.tatoebaCodeFor('pl'), 'pol');
    });

    test('tatoebaCodeFor conserve les codes déjà conformes ou inconnus', () {
      expect(TatoebaService.tatoebaCodeFor('eng'), 'eng');
      expect(TatoebaService.tatoebaCodeFor('xx'), 'xx');
    });

    test('extractCandidateTokens filtre avec les stopwords de la langue apprise', () {
      const sentence = 'Le chat dort sur le canapé pendant que je lis un livre.';
      final tokens = service.extractCandidateTokens(sentence, language: 'fr');

      expect(tokens, contains('chat'));
      expect(tokens, contains('dort'));
      expect(tokens, contains('canapé'));
      expect(tokens, contains('lis'));
      expect(tokens, contains('livre'));

      expect(tokens, isNot(contains('le')));
      expect(tokens, isNot(contains('que')));
      expect(tokens, isNot(contains('je')));
      expect(tokens, isNot(contains('un')));
    });
  });

  group('TatoebaService Unit Tests', () {
    test('extractCandidateTokens strips punctuation and filters English stopwords', () {
      const sentence = 'The cat sleeps on the warm sofa, while it is raining!';
      final tokens = service.extractCandidateTokens(sentence);

      // 'the', 'on', 'while', 'it', 'is' must be filtered out
      expect(tokens, contains('cat'));
      expect(tokens, contains('sleeps'));
      expect(tokens, contains('warm'));
      expect(tokens, contains('sofa'));
      expect(tokens, contains('raining'));

      expect(tokens, isNot(contains('the')));
      expect(tokens, isNot(contains('on')));
      expect(tokens, isNot(contains('it')));
      expect(tokens, isNot(contains('is')));
    });

    test('analyzeSentenceWords detects existing words in local DB and assigns CEFR level', () async {
      const sentence = 'A cat drinks water in the big house and sees an apple.';
      final candidates = await service.analyzeSentenceWords(
        sentence: sentence,
        wordRepository: repo,
      );

      // 'cat', 'water', 'house' are known in FakeWordRepository
      final catCandidate = candidates.firstWhere((c) => c.term == 'cat');
      expect(catCandidate.isAlreadyInDb, isTrue);
      expect(catCandidate.estimatedLevel, equals(CefrLevel.a1));

      final waterCandidate = candidates.firstWhere((c) => c.term == 'water');
      expect(waterCandidate.isAlreadyInDb, isTrue);
      expect(waterCandidate.estimatedLevel, equals(CefrLevel.a1));

      // 'apple' is NOT in DB -> must be flagged as new
      final appleCandidate = candidates.firstWhere((c) => c.term == 'apple');
      expect(appleCandidate.isAlreadyInDb, isFalse);
      expect(appleCandidate.estimatedLevel, equals(CefrLevel.a1));
    });
  });

  group('Tokenisation saine Tatoeba (Issue 48)', () {
    test("gère élisions françaises/italiennes et contractions anglaises sans fragments",
        () {
      final frTokens = service.extractCandidateTokens(
        "Aujourd'hui quelqu'un m'a dit qu'il n'est pas jusqu'à l'homme d'eau.",
        language: 'fr',
      );
      expect(frTokens, contains("aujourd'hui"));
      expect(frTokens, contains('homme'));
      expect(frTokens, contains('eau'));
      for (final fragment in ['aujourd', 'hui', 'quelqu', 'qu', 'jusqu']) {
        expect(frTokens, isNot(contains(fragment)),
            reason: 'aucun fragment ne doit être produit pour $fragment');
      }

      final itTokens = service.extractCandidateTokens(
        "La casa dell'uomo è nell'aria.",
        language: 'it',
      );
      expect(itTokens, contains('uomo'));
      expect(itTokens, contains('aria'));
      expect(itTokens, isNot(contains('dell')));
      expect(itTokens, isNot(contains('nell')));

      final enTokens = service.extractCandidateTokens(
        "I won't go, they're here and it's the dog's bone.",
      );
      expect(enTokens, contains('bone'));
      expect(enTokens, contains('dog'));
      expect(enTokens, isNot(contains('won')));
      expect(enTokens, isNot(contains('re')));
    });

    test('rejette tout token contenant des chiffres ou des underscores', () {
      final tokens = service.extractCandidateTokens(
        'The 10th floor has foo_bar and a_b on 2024-01.',
      );
      expect(tokens, contains('floor'));
      expect(tokens, isNot(contains('10th')));
      expect(tokens, isNot(contains('th')));
      expect(tokens, isNot(contains('foo_bar')));
      expect(tokens, isNot(contains('a_b')));
      expect(tokens, isNot(contains('2024-01')));
    });

    test('écarte les noms propres hors wordlist en milieu de phrase sauf en allemand',
        () {
      final enTokens = service.extractCandidateTokens(
        'Yesterday Sami and Layla visited Boston.',
      );
      expect(enTokens, contains('yesterday'));
      expect(enTokens, contains('visited'));
      expect(enTokens, isNot(contains('sami')));
      expect(enTokens, isNot(contains('layla')));
      expect(enTokens, isNot(contains('boston')));

      final deTokens = service.extractCandidateTokens(
        'Ich sehe einen Hund und eine Katze.',
        language: 'de',
      );
      expect(deTokens, contains('hund'));
      expect(deTokens, contains('katze'));
    });
  });

  group('TatoebaService resilience & knownForms (Issue 50 / #96)', () {
    test('returns empty list without exception on 200 OK with empty results',
        () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'results': []},
            ),
          ),
        ),
      );
      final httpService = TatoebaService(
        dio: dio,
        retryBaseDelay: Duration.zero,
      );

      final result = await httpService.getExamplesForWord(
        word: 'rareword',
        from: 'eng',
        to: 'fra',
      );

      expect(result, isEmpty);
    });

    test('retries transient 429/timeout and throws TatoebaFetchException on failure',
        () async {
      final dio = Dio();
      var attempts = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            attempts++;
            if (attempts <= 2) {
              return handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 429),
                  type: DioExceptionType.badResponse,
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'results': [
                    {
                      'id': 42,
                      'text': 'The cat sleeps well.',
                      'translations': [
                        [
                          {'text': 'Le chat dort bien.'}
                        ]
                      ],
                    }
                  ],
                },
              ),
            );
          },
        ),
      );
      final retryingService = TatoebaService(
        dio: dio,
        retryBaseDelay: Duration.zero,
      );

      final ok = await retryingService.getExamplesForWord(
        word: 'cat',
        from: 'eng',
        to: 'fra',
      );
      expect(attempts, 3);
      expect(ok, hasLength(1));

      final failingDio = Dio();
      failingDio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.connectionTimeout,
            ),
          ),
        ),
      );
      final failingService = TatoebaService(
        dio: failingDio,
        retryBaseDelay: Duration.zero,
      );

      await expectLater(
        () => failingService.getExamplesForWord(
          word: 'cat',
          from: 'eng',
          to: 'fra',
        ),
        throwsA(isA<TatoebaFetchException>()),
      );
    });

    test('parses API v1 payload, prefers direct translation, handles audios and paging cursor',
        () async {
      final requestedUrls = <String>[];
      final requestedParams = <Map<String, dynamic>>[];
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requestedUrls.add(options.path);
            requestedParams.add(Map<String, dynamic>.from(options.queryParameters));
            if (options.path.contains('after=')) {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'data': [
                      {
                        'id': 200,
                        'text': 'Page two sentence.',
                        'lang': 'eng',
                        'translations': [
                          {'id': 201, 'text': 'Phrase page deux.', 'lang': 'fra', 'is_direct': true},
                        ],
                      },
                    ],
                    'paging': {'has_next': false, 'next': null},
                  },
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'data': [
                    {
                      'id': 42,
                      'text': 'The cat sleeps well.',
                      'lang': 'eng',
                      'license': 'CC BY 2.0 FR',
                      'translations': [
                        {'id': 1, 'text': 'Traduction indirecte.', 'lang': 'fra', 'is_direct': false},
                        {'id': 2, 'text': 'Le chat dort bien.', 'lang': 'fra', 'is_direct': true},
                      ],
                      'audios': [
                        {'id': 99, 'download_url': 'https://api.tatoeba.org/v1/audios/99/file'},
                      ],
                    },
                  ],
                  'paging': {
                    'has_next': true,
                    'next': 'https://api.tatoeba.org/v1/sentences?after=cursor123',
                  },
                },
              ),
            );
          },
        ),
      );

      final v1Service = TatoebaService(dio: dio, retryBaseDelay: Duration.zero);
      final page1 = await v1Service.searchSentencesPage(
        from: 'eng',
        to: 'fra',
        random: true,
        pageSize: 50,
        wordCountMin: 4,
        wordCountMax: 12,
      );

      expect(requestedUrls.first, '/sentences');
      expect(requestedParams.first['lang'], 'eng');
      expect(requestedParams.first['trans:lang'], 'fra');
      expect(requestedParams.first['showtrans:lang'], 'fra');
      expect(requestedParams.first['word_count'], '4-12');
      expect(requestedParams.first['limit'], 50);
      expect(requestedParams.first.containsKey('include'), isFalse);
      expect(page1.sentences, hasLength(1));
      expect(page1.sentences.first.textTarget, 'Le chat dort bien.');
      expect(page1.sentences.first.hasAudio, isTrue);
      expect(page1.sentences.first.audioUrl, 'https://api.tatoeba.org/v1/audios/99/file');
      expect(page1.nextUrl, 'https://api.tatoeba.org/v1/sentences?after=cursor123');

      final page2 = await v1Service.searchSentencesPage(
        from: 'eng',
        to: 'fra',
        nextPageUrl: page1.nextUrl,
      );
      expect(requestedUrls.last, 'https://api.tatoeba.org/v1/sentences?after=cursor123');
      expect(page2.sentences.single.textSource, 'Page two sentence.');
      expect(page2.nextUrl, isNull);

      await v1Service.searchSentencesForWords(
        words: ['ancestor', 'well-known', 'barley'],
        from: 'eng',
        to: 'fra',
      );
      expect(requestedParams.last['q'], 'ancestor|"well-known"|barley');

      await v1Service.searchSentencesPage(
        from: 'eng',
        to: 'fra',
        query: 'cat',
        includeAudios: true,
      );
      expect(requestedParams.last['include'], 'audios');
    });

    test('analyzeSentenceWords skips wordRepository.wordExists when knownForms is passed',
        () async {
      final candidates = await service.analyzeSentenceWords(
        sentence: 'A cat drinks water in the big house and sees an apple.',
        wordRepository: repo,
        knownForms: {'cat', 'water', 'house'},
      );

      expect(repo.wordExistsCalls, 0,
          reason: 'zéro requête SQLite wordExists quand knownForms est fourni');
      expect(candidates.firstWhere((c) => c.term == 'cat').isAlreadyInDb, isTrue);
      expect(candidates.firstWhere((c) => c.term == 'apple').isAlreadyInDb, isFalse);
    });
  });
}
