import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/features/settings/domain/cefr_level.dart';
import 'package:lexiflow/src/features/vocabulary/data/tatoeba_service.dart';
import 'package:lexiflow/src/features/vocabulary/domain/lemmatizer.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word_frequency_service.dart';

void main() {
  group('lemmatize — anglais (Issue 32)', () {
    test('inflections from the acceptance list resolve to their lemma', () {
      expect(lemmatize('dogs'), 'dog');
      expect(lemmatize('went'), 'go');
      expect(lemmatize('eating'), 'eat');
      expect(lemmatize('children'), 'child');
      expect(lemmatize('better'), 'good');
    });

    test('no false lemma on invariable or short words', () {
      expect(lemmatize('be'), 'be');
      expect(lemmatize('the'), 'the');
      expect(lemmatize('is'), 'is');
      expect(lemmatize('to'), 'to');
      expect(lemmatize('it'), 'it');
      expect(lemmatize('this'), 'this');
      expect(lemmatize('bus'), 'bus');
      expect(lemmatize('less'), 'less');
      expect(lemmatize('press'), 'press');
    });

    test('regular suffix rules', () {
      expect(lemmatize("dog's"), 'dog');
      expect(lemmatize('cats'), 'cat');
      expect(lemmatize('boxes'), 'box');
      expect(lemmatize('watches'), 'watch');
      expect(lemmatize('studies'), 'study');
      expect(lemmatize('running'), 'run');
      expect(lemmatize('stopped'), 'stop');
      expect(lemmatize('wanted'), 'want');
    });

    test('is a pure function (no transformation of unknown tokens)', () {
      expect(lemmatize('xylophone'), 'xylophone');
      expect(lemmatize('Xylophone'), 'xylophone');
    });
  });

  group('lemmatize — langues romanes et germaniques (règles minimales)', () {
    test('fr : pluriels en -s', () {
      expect(lemmatize('chats', language: 'fr'), 'chat');
      expect(lemmatize('tables', language: 'fr'), 'table');
    });

    test('es : pluriels -s/-es', () {
      expect(lemmatize('gatos', language: 'es'), 'gato');
      expect(lemmatize('árboles', language: 'es'), 'árbol');
    });

    test('it : pluriels -i/-e', () {
      expect(lemmatize('libri', language: 'it'), 'libro');
    });

    test('de : pluriels -e/-en/-er', () {
      expect(lemmatize('tagen', language: 'de'), 'tag');
      expect(lemmatize('kinder', language: 'de'), 'kind');
    });

    test('langues non couvertes : identité sans crash', () {
      for (final lang in ['pt', 'nl', 'sv', 'pl', 'ro']) {
        expect(lemmatize('mot', language: lang), 'mot');
      }
    });
  });

  group('inflected candidates inherit the lemma Zipf level (Issue 31 x 32)', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await WordFrequencyService.preloadLanguage('en');
    });

    test('« dogs » is A1 through « dog »', () {
      final service = const WordFrequencyService();
      expect(service.determineLevel('dogs'), CefrLevel.a1);
      expect(service.getFrequencyScore('dogs'), closeTo(5.1, 0.001),
          reason: 'hérite du Zipf du lemme (dog = 5.1)');
    });

    test('surface form stays authoritative when more frequent than the lemma', () {
      final service = const WordFrequencyService();
      // 'better' (5.76) >= 'good' (6.12) ? non : max -> good ; 'went' -> go.
      expect(service.getFrequencyScore('went'), closeTo(6.03, 0.001),
          reason: 'went (5.5) hérite du Zipf de go (6.03)');
    });
  });

  group('extraction and wordExists resolve the lemma', () {
    late AppDatabase testDb;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await WordFrequencyService.preloadLanguage('en');
      testDb = AppDatabase(NativeDatabase.memory());
      await testDb.seedInitialData();
    });

    tearDown(() async {
      await testDb.close();
    });

    test('extractCandidateTokens deduplicates inflected forms of one lemma',
        () {
      final service = TatoebaService();
      final tokens =
          service.extractCandidateTokens('the dogs and the dog play outside');
      expect(tokens, contains('dogs'));
      expect(tokens, isNot(contains('dog')),
          reason: '« dog » est un doublon lemma de « dogs » (première surface gagnée)');
      expect(tokens, contains('play'));
      expect(tokens, contains('outside'));
    });

    test('wordExists matches an inflected form through its lemma', () async {
      await testDb.into(testDb.wordsTable).insert(
            WordsTableCompanion.insert(
              term: 'dog',
              translation: 'chien',
              contextSentence: 'the dog is here',
              category: 'Daily Life & Home',
              level: 'A1',
            ),
          );

      expect(await testDb.wordExists('dog'), isTrue);
      expect(await testDb.wordExists('dogs'), isTrue,
          reason: 'forme fléchie résolue par le lemme');
      expect(await testDb.wordExists('dog', language: 'fr'), isFalse,
          reason: 'la langue reste discriminante');
      expect(await testDb.wordExists('children'), isFalse);
    });
  });

  group('lemmatize & lemmatizeVerified — Issue 48 (anti-troncatures)', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await WordFrequencyService.preloadLanguage('en');
      await WordFrequencyService.preloadLanguage('fr');
      await WordFrequencyService.preloadLanguage('de');
      await WordFrequencyService.preloadLanguage('es');
    });

    test('protects English invariants in pure and verified modes', () {
      const invariants = [
        'nothing',
        'something',
        'anything',
        'everything',
        'morning',
        'evening',
        'during',
        'according',
        'hundred',
        'indeed',
        'speed',
        'clothes',
        'series',
        'species',
      ];
      for (final word in invariants) {
        expect(lemmatize(word), word, reason: 'mode pur : $word intact');
        expect(
          lemmatizeVerified(
            word,
            isKnownWord: (w) => WordFrequencyService.isKnownWord(w),
          ),
          word,
          reason: 'mode vérifié : $word intact (jamais noth/someth/hundr…)',
        );
      }
    });

    test('restores silent -e, converts -ied -> -y, and preserves lexical doublets',
        () {
      bool isEnKnown(String w) => WordFrequencyService.isKnownWord(w);

      expect(lemmatize('making'), 'make');
      expect(lemmatize('having'), 'have');
      expect(lemmatize('coming'), 'come');
      expect(lemmatize('taking'), 'take');
      expect(lemmatize('giving'), 'give');
      expect(lemmatize('tired'), 'tire');
      expect(lemmatize('united'), 'unite');
      expect(lemmatize('tried'), 'try');
      expect(lemmatize('telling'), 'tell');
      expect(lemmatize('calling'), 'call');
      expect(lemmatize('killed'), 'kill');
      expect(lemmatize('missing'), 'miss');
      expect(lemmatize('loves'), 'love');
      expect(lemmatize('gives'), 'give');

      expect(lemmatizeVerified('making', isKnownWord: isEnKnown), 'make');
      expect(lemmatizeVerified('coming', isKnownWord: isEnKnown), 'come');
      expect(lemmatizeVerified('tired', isKnownWord: isEnKnown), 'tire');
      expect(lemmatizeVerified('united', isKnownWord: isEnKnown), 'unite');
      expect(lemmatizeVerified('tried', isKnownWord: isEnKnown), 'try');
      expect(lemmatizeVerified('telling', isKnownWord: isEnKnown), 'tell');
      expect(lemmatizeVerified('calling', isKnownWord: isEnKnown), 'call');
      expect(lemmatizeVerified('killed', isKnownWord: isEnKnown), 'kill');
      expect(lemmatizeVerified('missing', isKnownWord: isEnKnown), 'miss');
      expect(
        lemmatizeVerified('travelling', isKnownWord: isEnKnown),
        'travel',
        reason: 'travell inconnu -> simplification vers travel validé',
      );
    });

    test('preserves surface form when isKnownWord rejects candidate lemma', () {
      expect(
        lemmatizeVerified(
          'blorping',
          isKnownWord: (w) => WordFrequencyService.isKnownWord(w),
        ),
        'blorping',
      );
      expect(
        lemmatizeVerified(
          'went',
          isKnownWord: (_) => false,
        ),
        'go',
        reason: 'la table d\'irréguliers reste prioritaire',
      );
    });

    test('protects French and German invariants', () {
      bool isFrKnown(String w) =>
          WordFrequencyService.isKnownWord(w, language: 'fr');
      bool isDeKnown(String w) =>
          WordFrequencyService.isKnownWord(w, language: 'de');

      for (final word in [
        'temps',
        'toujours',
        'jamais',
        'après',
        'corps',
        'pays',
        'mois',
        'fois',
      ]) {
        expect(lemmatize(word, language: 'fr'), word);
        expect(
          lemmatizeVerified(word, language: 'fr', isKnownWord: isFrKnown),
          word,
        );
      }

      expect(lemmatize('morgen', language: 'de'), 'morgen');
      expect(lemmatize('essen', language: 'de'), 'essen');
      expect(
        lemmatizeVerified('morgen', language: 'de', isKnownWord: isDeKnown),
        'morgen',
      );
      expect(
        lemmatizeVerified('essen', language: 'de', isKnownWord: isDeKnown),
        'essen',
      );
      expect(
        lemmatizeVerified('tagen', language: 'de', isKnownWord: isDeKnown),
        'tag',
      );
    });

    test('extractCandidateTokens keeps known capitalized words and drops unknown mid-sentence proper nouns',
        () {
      final service = TatoebaService();
      final tokens = service.extractCandidateTokens(
        'I met Kaelen and Layla on Monday morning.',
      );

      expect(tokens, contains('monday'));
      expect(tokens, contains('morning'));
      expect(tokens, isNot(contains('kaelen')));
      expect(tokens, isNot(contains('layla')));
      expect(tokens, isNot(contains('morn')));
    });
  });
}
