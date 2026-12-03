import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/features/vocabulary/domain/contextual_pos_tagger.dart';

void main() {
  group('ContextualPosTagger', () {
    test('detects verbs vs nouns accurately on ambiguous English words', () {
      expect(
        ContextualPosTagger.inferPosInSentence(
          sentence: 'I watch television at night.',
          token: 'watch',
          language: 'en',
          lemma: 'watch',
        ),
        'verb',
      );
      expect(
        ContextualPosTagger.inferPosInSentence(
          sentence: 'His watch stopped working.',
          token: 'watch',
          language: 'en',
          lemma: 'watch',
        ),
        'noun',
      );
      expect(
        ContextualPosTagger.inferPosInSentence(
          sentence: 'You must answer the question.',
          token: 'answer',
          language: 'en',
          lemma: 'answer',
        ),
        'verb',
      );
      expect(
        ContextualPosTagger.inferPosInSentence(
          sentence: 'Watch the road closely!',
          token: 'watch',
          language: 'en',
          lemma: 'watch',
        ),
        'verb',
      );
      expect(
        ContextualPosTagger.inferPosInSentence(
          sentence: 'She wants to help you.',
          token: 'help',
          language: 'en',
          lemma: 'help',
        ),
        'verb',
      );
      expect(
        ContextualPosTagger.inferPosInSentence(
          sentence: 'He watches birds every morning.',
          token: 'watches',
          language: 'en',
          lemma: 'watch',
        ),
        'verb',
      );
      expect(
        ContextualPosTagger.inferPosInSentence(
          sentence: 'They are very happy today.',
          token: 'happy',
          language: 'en',
          lemma: 'happy',
        ),
        'adjective',
      );
    });

    test('detects French and German syntactic POS cues', () {
      expect(
        ContextualPosTagger.inferPosInSentence(
          sentence: 'Nous marchons pour trouver la gare.',
          token: 'trouver',
          language: 'fr',
          lemma: 'trouver',
        ),
        'verb',
      );
      expect(
        ContextualPosTagger.inferPosInSentence(
          sentence: 'Ich arbeite jeden Tag.',
          token: 'arbeite',
          language: 'de',
          lemma: 'arbeiten',
        ),
        'verb',
      );
    });

    test('scores Wiktionary translation candidates against Tatoeba target sentence', () {
      final verbScore = ContextualPosTagger.translationContextOverlapScore(
        candidateTranslation: 'regarder',
        translatedSentence: 'Je regarde la télévision ce soir.',
      );
      final nounScore = ContextualPosTagger.translationContextOverlapScore(
        candidateTranslation: 'montre',
        translatedSentence: 'Je regarde la télévision ce soir.',
      );
      expect(verbScore, greaterThan(nounScore));
      expect(verbScore, greaterThan(0));
      expect(nounScore, 0);
    });
  });
}
