import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/features/settings/domain/cefr_level.dart';
import 'package:lexiflow/src/features/vocabulary/data/tatoeba_service.dart';
import 'package:lexiflow/src/features/vocabulary/domain/i_word_repository.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';

class FakeWordRepository implements IWordRepository {
  final Set<String> knownTerms = {'cat', 'house', 'water'};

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
      createdAt: DateTime.now(),
    );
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
}
