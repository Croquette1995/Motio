import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/features/learning_engine/domain/adaptive_mode_policy.dart';
import 'package:lexiflow/src/features/learning_engine/domain/practice_mode.dart';
import 'package:lexiflow/src/features/learning_engine/domain/study_session.dart';
import 'package:lexiflow/src/features/learning_engine/domain/word_progress.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';

void main() {
  final sampleWord = Word(
    id: 1,
    term: 'deadline',
    translation: 'date limite',
    contextSentence: 'We must meet the deadline.',
    category: 'Work & Tech',
    level: 'B1',
    createdAt: DateTime(2026),
  );

  group('AdaptiveModePolicy', () {
    test('new word starts in Matching when enough words exist and lastMode != matching', () {
      final card = SessionCard(
        word: sampleWord,
        progress: const WordProgress(wordId: 1, status: WordStatus.newWord, step: 0),
      );
      final resolved = AdaptiveModePolicy.resolveForCard(
        sessionMode: PracticeMode.adaptive,
        card: card,
        hasEnoughWordsForMatching: true,
      );
      expect(resolved.mode, ConcretePracticeMode.matching);
    });

    test('step 1-2 uses Cloze freeText active recall', () {
      final card = SessionCard(
        word: sampleWord,
        progress: WordProgress(
          wordId: 1,
          status: WordStatus.learning,
          step: 2,
          lastReviewedAt: DateTime(2026),
        ),
      );
      final resolved = AdaptiveModePolicy.resolveForCard(
        sessionMode: PracticeMode.adaptive,
        card: card,
      );
      expect(resolved.mode, ConcretePracticeMode.cloze);
      expect(resolved.clozeInputMode, ClozeInputMode.freeText);
    });

    test('step >= 3 upgrades to Canvas active recall to earn mastered', () {
      final card = SessionCard(
        word: sampleWord,
        progress: WordProgress(
          wordId: 1,
          status: WordStatus.review,
          step: 3,
          lastReviewedAt: DateTime(2026),
        ),
      );
      final resolved = AdaptiveModePolicy.resolveForCard(
        sessionMode: PracticeMode.adaptive,
        card: card,
      );
      expect(resolved.mode, ConcretePracticeMode.canvas);
    });

    test('failed card in session scaffolds down to Cloze multipleChoice', () {
      final card = SessionCard(
        word: sampleWord,
        progress: WordProgress(
          wordId: 1,
          status: WordStatus.learning,
          step: 0,
          relearningRemaining: 2,
          lapses: 1,
          lastReviewedAt: DateTime(2026),
        ),
        hasFailedOnce: true,
      );
      final resolved = AdaptiveModePolicy.resolveForCard(
        sessionMode: PracticeMode.adaptive,
        card: card,
      );
      expect(resolved.mode, ConcretePracticeMode.cloze);
      expect(resolved.clozeInputMode, ClozeInputMode.multipleChoice);
    });

    test('final relearning step from previous session uses Cloze freeText', () {
      final card = SessionCard(
        word: sampleWord,
        progress: WordProgress(
          wordId: 1,
          status: WordStatus.learning,
          step: 0,
          relearningRemaining: 1,
          lapses: 1,
          lastReviewedAt: DateTime(2026),
        ),
      );
      final resolved = AdaptiveModePolicy.resolveForCard(
        sessionMode: PracticeMode.adaptive,
        card: card,
      );
      expect(resolved.mode, ConcretePracticeMode.cloze);
      expect(resolved.clozeInputMode, ClozeInputMode.freeText);
    });

    test('explicit PracticeMode overrides adaptive policy', () {
      final card = SessionCard(
        word: sampleWord,
        progress: const WordProgress(wordId: 1, step: 0),
      );
      expect(
        AdaptiveModePolicy.resolveForCard(
          sessionMode: PracticeMode.canvas,
          card: card,
        ).mode,
        ConcretePracticeMode.canvas,
      );
      expect(
        AdaptiveModePolicy.resolveForCard(
          sessionMode: PracticeMode.matching,
          card: card,
        ).mode,
        ConcretePracticeMode.matching,
      );
    });
  });
}
