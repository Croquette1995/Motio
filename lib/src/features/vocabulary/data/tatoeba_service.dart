import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/contextual_pos_tagger.dart';
import '../domain/i_word_repository.dart';
import '../domain/sentence_quality_filter.dart';
import '../domain/tatoeba_sentence.dart';
import '../domain/word_categorizer_service.dart';
import '../domain/lemmatizer.dart';
import '../domain/word_frequency_service.dart';

final tatoebaServiceProvider = Provider<TatoebaService>((ref) {
  return TatoebaService();
});

class TatoebaFetchException implements Exception {
  final String message;
  final int? statusCode;
  final Object? cause;

  const TatoebaFetchException(
    this.message, {
    this.statusCode,
    this.cause,
  });

  @override
  String toString() =>
      'TatoebaFetchException($message, statusCode: $statusCode)';
}

class TatoebaSearchPage {
  final List<TatoebaSentence> sentences;
  final String? nextUrl;

  const TatoebaSearchPage({
    required this.sentences,
    this.nextUrl,
  });
}

class TatoebaService {
  final Dio _dio;
  final WordFrequencyService _frequencyService;
  final WordCategorizerService _categorizerService;
  final Duration retryBaseDelay;

  static const String baseUrl = 'https://api.tatoeba.org/v1';
  static const String userAgent = 'Motio/1.2 (https://github.com/Croquette1995/Motio)';
  static const int maxPageSize = 50;
  static const int _maxRetries = 2;

  /// Stopwords anglais canoniques (définis dans le filtre qualité, Issue 28).
  static const Set<String> englishStopwords = SentenceQualityFilter.englishStopwords;

  /// Codes ISO 639-3 Tatoeba des langues apprenables (Issue 73). Toute autre
  /// langue est passée telle quelle si son code Tatoeba est déjà fourni.
  static const Map<String, String> languageCodes = {
    'en': 'eng',
    'fr': 'fra',
    'es': 'spa',
    'de': 'deu',
    'it': 'ita',
    'pt': 'por',
    'nl': 'nld',
    'sv': 'swe',
    'ro': 'ron',
    'pl': 'pol',
  };

  /// Code Tatoeba d'une langue (ISO 639-1 → 639-3) ; fallback : le code brut.
  static String tatoebaCodeFor(String language) {
    final code = language.trim().toLowerCase();
    return languageCodes[code] ?? code;
  }

  TatoebaService({
    Dio? dio,
    WordFrequencyService frequencyService = const WordFrequencyService(),
    WordCategorizerService categorizerService = const WordCategorizerService(),
    this.retryBaseDelay = const Duration(milliseconds: 400),
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 20),
                headers: {'User-Agent': userAgent},
              ),
            ),
        _frequencyService = frequencyService,
        _categorizerService = categorizerService;

  static bool _isTransientStatus(int statusCode) =>
      statusCode == 429 || (statusCode >= 500 && statusCode < 600);

  static bool _isTransientDioError(DioException error, int? statusCode) {
    if (statusCode != null) return _isTransientStatus(statusCode);
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.connectionError;
  }

  Future<void> _sleepRetry(int attempt, String? retryAfterHeader) async {
    if (retryBaseDelay <= Duration.zero) return;
    var delay = retryBaseDelay * (1 << attempt);
    final seconds = int.tryParse(retryAfterHeader?.trim() ?? '');
    if (seconds != null && seconds > 0) {
      delay = Duration(milliseconds: (seconds * 1000).clamp(0, 5000));
    }
    await Future<void>.delayed(delay);
  }

  /// Recherche paginée sur l'API Tatoeba v1 (`/v1/sentences`, sans clé API).
  ///
  /// Retourne [TatoebaSearchPage] contenant jusqu'à 50 phrases et le curseur
  /// `nextUrl` éventuel pour enchaîner les pages sans doublon. Lève
  /// [TatoebaFetchException] sur toute erreur HTTP/réseau après retries bornés.
  Future<TatoebaSearchPage> searchSentencesPage({
    required String from,
    required String to,
    String query = '',
    bool random = true,
    int pageSize = maxPageSize,
    int wordCountMin = 3,
    int wordCountMax = 15,
    bool includeAudios = false,
    String? nextPageUrl,
  }) async {
    final limit = pageSize.clamp(1, maxPageSize);
    final cleanQuery = query.trim();
    final hasCursor = nextPageUrl != null && nextPageUrl.trim().isNotEmpty;

    final params = <String, dynamic>{
      'lang': from,
      'trans:lang': to,
      'showtrans:lang': to,
      if (cleanQuery.isNotEmpty) 'q': cleanQuery,
      'sort': random ? 'random' : 'relevance',
      'limit': limit,
      'word_count': '$wordCountMin-$wordCountMax',
      'is_orphan': 'no',
      'is_unapproved': 'no',
      if (includeAudios) 'include': 'audios',
    };

    Response<dynamic>? response;
    for (var attempt = 0; attempt <= _maxRetries; attempt++) {
      try {
        final candidate = hasCursor
            ? await _dio.get(nextPageUrl.trim())
            : await _dio.get('/sentences', queryParameters: params);
        final status = candidate.statusCode ?? 200;
        if (_isTransientStatus(status)) {
          if (attempt < _maxRetries) {
            await _sleepRetry(attempt, candidate.headers.value('retry-after'));
            continue;
          }
          throw TatoebaFetchException(
            'Tatoeba transient HTTP error $status',
            statusCode: status,
          );
        }
        response = candidate;
        break;
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        final transient = _isTransientDioError(e, status);
        if (transient && attempt < _maxRetries) {
          await _sleepRetry(attempt, e.response?.headers.value('retry-after'));
          continue;
        }
        throw TatoebaFetchException(
          'Tatoeba request failed: ${e.type.name}',
          statusCode: status,
          cause: e,
        );
      } on TatoebaFetchException {
        rethrow;
      } catch (e) {
        throw TatoebaFetchException('Tatoeba unexpected error: $e', cause: e);
      }
    }

    if (response == null) {
      throw const TatoebaFetchException('Tatoeba returned no response');
    }

    if (response.statusCode != 200 || response.data is! Map<String, dynamic>) {
      throw TatoebaFetchException(
        'Tatoeba unexpected HTTP status or payload',
        statusCode: response.statusCode,
      );
    }

    final payload = response.data as Map<String, dynamic>;
    final rawItems = payload['data'] ?? payload['results'];
    if (rawItems is! List) {
      return const TatoebaSearchPage(sentences: []);
    }

    final sentences = <TatoebaSentence>[];
    for (final item in rawItems) {
      if (item is! Map<String, dynamic>) continue;
      final id = item['id'] as int? ?? 0;
      final sourceText = item['text'] as String? ?? '';
      final license = item['license'] as String? ?? 'CC BY 2.0 FR';
      final targetText = _parseTranslation(item['translations'], to: to);
      final audio = _parseAudio(item);

      if (sourceText.isNotEmpty && targetText.isNotEmpty) {
        sentences.add(
          TatoebaSentence(
            id: id,
            textSource: sourceText,
            textTarget: targetText,
            audioUrl: audio.$1,
            hasAudio: audio.$2,
            license: license,
          ),
        );
      }
    }

    String? nextUrl;
    final paging = payload['paging'];
    if (paging is Map<String, dynamic>) {
      final hasNext = paging['has_next'] as bool? ?? false;
      final candidateNext = paging['next'] as String?;
      if (hasNext && candidateNext != null && candidateNext.trim().isNotEmpty) {
        nextUrl = candidateNext.trim();
      }
    }

    return TatoebaSearchPage(sentences: sentences, nextUrl: nextUrl);
  }

  /// Recherche des phrases bilingues sur Tatoeba v1 (sans clé API). La paire
  /// [from]/[to] est dérivée des réglages par les appelants : langue apprise
  /// (contenu) → langue d'interface (traduction, Issue 73).
  Future<List<TatoebaSentence>> searchSentences({
    required String from,
    required String to,
    String query = '',
    bool random = true,
    int pageSize = 20,
    int wordCountMin = 3,
    int wordCountMax = 15,
  }) async {
    final page = await searchSentencesPage(
      from: from,
      to: to,
      query: query,
      random: random,
      pageSize: pageSize,
      wordCountMin: wordCountMin,
      wordCountMax: wordCountMax,
    );
    return page.sentences;
  }

  /// Recherche multi-mots en syntaxe OR ManticoreSearch (`mot1|mot2|...`) sur
  /// l'API v1 : permet de ramener jusqu'à 50 phrases couvrant un lot de mots
  /// cibles en une seule requête HTTP.
  Future<List<TatoebaSentence>> searchSentencesForWords({
    required List<String> words,
    required String from,
    required String to,
    int limit = maxPageSize,
    bool random = true,
    int wordCountMin = 4,
    int wordCountMax = 15,
  }) async {
    final formatted = <String>[];
    for (final raw in words) {
      final clean = raw.trim();
      if (clean.isEmpty) continue;
      if (clean.contains('-') || clean.contains(' ')) {
        formatted.add('"$clean"');
      } else {
        formatted.add(clean);
      }
    }
    if (formatted.isEmpty) return const [];

    return searchSentences(
      from: from,
      to: to,
      query: formatted.join('|'),
      random: random,
      pageSize: limit,
      wordCountMin: wordCountMin,
      wordCountMax: wordCountMax,
    );
  }

  String _parseTranslation(dynamic translations, {required String to}) {
    if (translations is! List || translations.isEmpty) return '';

    String? fallback;
    for (final entry in translations) {
      if (entry is Map<String, dynamic>) {
        final text = (entry['text'] as String? ?? '').trim();
        if (text.isEmpty) continue;
        final lang = (entry['lang'] as String?)?.trim().toLowerCase();
        if (lang != null && lang.isNotEmpty && lang != to.toLowerCase()) {
          continue;
        }
        if (entry['is_direct'] == true) {
          return text;
        }
        fallback ??= text;
      } else if (entry is List && entry.isNotEmpty) {
        // Compatibilité descendante si un mock utilise encore le format v0.
        final firstTrans = entry.first;
        if (firstTrans is Map<String, dynamic>) {
          final text = (firstTrans['text'] as String? ?? '').trim();
          if (text.isNotEmpty) {
            fallback ??= text;
          }
        }
      }
    }
    return fallback ?? '';
  }

  /// Extrait la présence d'audio et son URL de téléchargement depuis la
  /// réponse de l'API Tatoeba (champ `audios`).
  (String?, bool) _parseAudio(Map<String, dynamic> item) {
    final audios = item['audios'];
    if (audios is! List || audios.isEmpty) return (null, false);

    for (final audio in audios) {
      if (audio is! Map<String, dynamic>) continue;
      final download = audio['download_url'] as String?;
      if (download == null || download.isEmpty) continue;
      final url =
          download.startsWith('http') ? download : 'https://api.tatoeba.org$download';
      return (url, true);
    }
    return (null, false);
  }

  /// Recherche des phrases d'exemples spécifiques pour un mot donné sur Tatoeba (Zero Clé API)
  Future<List<TatoebaSentence>> getExamplesForWord({
    required String word,
    required String from,
    required String to,
    int limit = 10,
    bool random = false,
  }) async {
    final clean = word.trim();
    if (clean.isEmpty) return const [];

    return searchSentences(
      from: from,
      to: to,
      query: clean,
      random: random,
      pageSize: limit,
      wordCountMin: 3,
      wordCountMax: 20,
    );
  }

  static final RegExp _sentenceScanRegex = RegExp(
    r'[.!?…]+|[^\s.,;:!?…()\[\]{}«»"“”„—–/\\]+',
  );
  static final RegExp _digitOrUnderscoreRegex = RegExp(r'[\d_]');
  static final RegExp _edgePunctRegex = RegExp(r"^[-']+|[-']+$");
  static final RegExp _negativeContractionRegex = RegExp(
    r"^(?:won't|can't|shan't|ain't|[a-z]+n't)$",
  );
  static final RegExp _elisionPrefixRegex = RegExp(
    r"^(?:quelqu|jusqu|lorsqu|puisqu|quoiqu|presqu|dell|nell|all|sull|dall|coll|quell|quest|bell|sant|un|qu|l|d|n|s|j|m|t|c)'",
    caseSensitive: false,
  );
  static final RegExp _englishSuffixContractionRegex = RegExp(
    r"'(?:re|ve|ll|d|m|s)$",
    caseSensitive: false,
  );
  static final RegExp _alphabeticTokenRegex = RegExp(
    r'^[a-zA-Z\u00c0-\u024f]+(?:-[a-zA-Z\u00c0-\u024f]+)*$',
  );
  static const Set<String> _whitelistedApostropheWords = {
    "aujourd'hui",
  };

  /// Découpe une phrase en mots candidats uniques en ignorant les stopwords ;
  /// gère élisions et contractions sans produire de fragments, rejette les
  /// tokens non alphabétiques (chiffres, `_`) et les noms propres hors wordlist
  /// en milieu de phrase (hors allemand `de`), puis dédoublonne par lemme
  /// vérifié (Issue 32 / Issue 48) : la première forme de surface gagne.
  List<String> extractCandidateTokens(String sentence, {String language = 'en'}) {
    if (sentence.isEmpty) return [];

    final lang = language.trim().toLowerCase();
    final normalized = sentence.replaceAll(RegExp(r"[’‘ʼ]"), "'");
    final stopwords = SentenceQualityFilter.stopwordsFor(lang);
    final knownCheck = WordFrequencyService.wordlistSize(lang) > 0
        ? (String w) => WordFrequencyService.isKnownWord(w, language: lang)
        : null;

    final List<String> candidates = [];
    final seenLemmas = <String>{};
    var atSentenceStart = true;

    for (final match in _sentenceScanRegex.allMatches(normalized)) {
      final raw = match.group(0)!;
      if (RegExp(r'^[.!?…]+$').hasMatch(raw)) {
        atSentenceStart = true;
        continue;
      }

      final wasSentenceStart = atSentenceStart;
      atSentenceStart = false;

      if (_digitOrUnderscoreRegex.hasMatch(raw)) continue;

      var token = raw.replaceAll(_edgePunctRegex, '');
      if (token.isEmpty) continue;

      var lower = token.toLowerCase();
      var isWhitelisted = _whitelistedApostropheWords.contains(lower);

      if (!isWhitelisted) {
        if (_negativeContractionRegex.hasMatch(lower)) continue;

        token = token.replaceFirst(_elisionPrefixRegex, '');
        token = token.replaceFirst(_englishSuffixContractionRegex, '');
        token = token.replaceAll(_edgePunctRegex, '');
        if (token.isEmpty) continue;

        lower = token.toLowerCase();
        isWhitelisted = _whitelistedApostropheWords.contains(lower);
        if (!isWhitelisted && !_alphabeticTokenRegex.hasMatch(token)) {
          continue;
        }
      }

      if (token.length < 2) continue;

      final firstChar = token[0];
      final startsUpper =
          firstChar != firstChar.toLowerCase() &&
          firstChar == firstChar.toUpperCase();
      if (!wasSentenceStart &&
          lang != 'de' &&
          startsUpper &&
          !WordFrequencyService.isKnownWord(lower, language: lang)) {
        continue;
      }

      if (stopwords.contains(lower)) continue;

      // Dédoublonnage par lemme (« dog » et « dogs » ne comptent qu'une fois) ;
      // la forme de surface est conservée pour l'affichage.
      final lemma = lemmatizeVerified(
        lower,
        language: lang,
        isKnownWord: knownCheck,
      );
      if (seenLemmas.add(lemma)) {
        candidates.add(lower);
      }
    }

    return candidates;
  }

  /// Analyse les mots de la phrase, vérifie l'existence dans la base Drift
  /// (ou en mémoire via [knownForms]), estime leur niveau CECRL par fréquence
  /// Zipf et infère la catégorie sémantique.
  Future<List<ExtractedCandidateWord>> analyzeSentenceWords({
    required String sentence,
    required IWordRepository wordRepository,
    String language = 'en',
    Set<String>? knownForms,
  }) async {
    // Amorce le chargement de la wordlist embarquée de la langue apprise
    // (Issue 31) ; no-op si déjà en cache. Non bloquant (voir runToQuota).
    unawaited(WordFrequencyService.preloadLanguage(language));
    final tokens = extractCandidateTokens(sentence, language: language);
    final List<ExtractedCandidateWord> candidates = [];
    final lang = language.trim().toLowerCase();
    final knownCheck = WordFrequencyService.wordlistSize(lang) > 0
        ? (String w) => WordFrequencyService.isKnownWord(w, language: lang)
        : null;

    for (final token in tokens) {
      final lower = token.trim().toLowerCase();
      final lemma = lemmatizeVerified(
        lower,
        language: lang,
        isKnownWord: knownCheck,
      );
      final bool inDb;
      if (knownForms != null) {
        inDb = knownForms.contains(lower) ||
            (lemma != lower && knownForms.contains(lemma));
      } else {
        inDb = await wordRepository.wordExists(token, language: language);
      }
      final score = _frequencyService.getFrequencyScore(token, language: language);
      final level = WordFrequencyService.levelForScore(score);
      final category = _categorizerService.categorizeWord(token, contextSentence: sentence);
      final inferredPos = ContextualPosTagger.inferPosInSentence(
        sentence: sentence,
        token: lower,
        language: lang,
        lemma: lemma,
      );

      candidates.add(
        ExtractedCandidateWord(
          term: token,
          frequencyScore: score,
          estimatedLevel: level,
          isAlreadyInDb: inDb,
          pos: inferredPos,
          suggestedCategory: category,
        ),
      );
    }

    return candidates;
  }
}
