import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/features/learning_engine/application/session_scheduler_service.dart';
import 'package:lexiflow/src/features/learning_engine/domain/word_progress.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';

void main() {
  Word createMockWord(int id, String term, {String language = 'en'}) {
    return Word(
      id: id,
      term: term,
      translation: 'traduction_$term',
      contextSentence: 'This is an example sentence for $term.',
      category: 'Work & Tech',
      level: 'B1',
      language: language,
      createdAt: DateTime(2026, 1, 1),
    );
  }

  test('composeSessionList exclut les mots hors langue apprise', () {
    final now = DateTime(2026, 1, 10);

    final dueItems = [
      (
        createMockWord(1, 'house'),
        WordProgress(
          wordId: 1,
          step: 2,
          intervalDays: 3,
          status: WordStatus.learning,
          nextReviewAt: now.subtract(const Duration(days: 1)),
        ),
      ),
      (
        createMockWord(2, 'Haus', language: 'de'),
        WordProgress(
          wordId: 2,
          step: 2,
          intervalDays: 3,
          status: WordStatus.learning,
          nextReviewAt: now.subtract(const Duration(days: 1)),
        ),
      ),
    ];

    final newItems = [
      (
        createMockWord(3, 'water'),
        WordProgress(wordId: 3, step: 0, status: WordStatus.newWord),
      ),
      (
        createMockWord(4, 'Wasser', language: 'de'),
        WordProgress(wordId: 4, step: 0, status: WordStatus.newWord),
      ),
    ];

    final sessionCards = SessionSchedulerService.composeSessionList(
      dueItems: dueItems,
      newItems: newItems,
      maxSessionCards: 10,
      maxNewCards: 5,
      language: 'en',
    );

    expect(sessionCards.length, 2);
    expect(sessionCards.every((c) => c.word.language == 'en'), isTrue);
  });
}
