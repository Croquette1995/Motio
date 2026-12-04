import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/features/learning_engine/domain/practice_mode.dart';
import 'package:lexiflow/src/features/learning_engine/domain/srs_calculator.dart';
import 'package:lexiflow/src/features/learning_engine/domain/word_progress.dart';

void main() {
  group('SrsCalculator - Progression de succès', () {
    final now = DateTime(2026, 1, 1, 10, 0);

    test('Nouveau mot (step 0) -> step 1, intervalle 1 jour, statut learning', () {
      const initial = WordProgress(wordId: 1, step: 0, easeFactor: 2.5);
      final next = SrsCalculator.calculateNextReview(
        current: initial,
        isSuccess: true,
        now: now,
      );

      expect(next.step, 1);
      expect(next.intervalDays, 1);
      expect(next.status, WordStatus.learning);
      expect(next.consecutiveSuccesses, 1);
      expect(next.lastReviewedAt, now);
      expect(next.nextReviewAt, now.add(const Duration(days: 1)));
    });

    test('Step 1 -> step 2, intervalle 3 jours, statut learning', () {
      const initial = WordProgress(
        wordId: 1,
        step: 1,
        intervalDays: 1,
        easeFactor: 2.5,
        consecutiveSuccesses: 1,
      );
      final next = SrsCalculator.calculateNextReview(
        current: initial,
        isSuccess: true,
        now: now,
      );

      expect(next.step, 2);
      expect(next.intervalDays, 3);
      expect(next.status, WordStatus.learning);
      expect(next.consecutiveSuccesses, 2);
      expect(next.nextReviewAt, now.add(const Duration(days: 3)));
    });

    test('Step 2 -> step 3, intervalle 7 jours, statut review', () {
      const initial = WordProgress(
        wordId: 1,
        step: 2,
        intervalDays: 3,
        easeFactor: 2.5,
        consecutiveSuccesses: 2,
      );
      final next = SrsCalculator.calculateNextReview(
        current: initial,
        isSuccess: true,
        now: now,
      );

      expect(next.step, 3);
      expect(next.intervalDays, 7);
      expect(next.status, WordStatus.review);
      expect(next.consecutiveSuccesses, 3);
      expect(next.nextReviewAt, now.add(const Duration(days: 7)));
    });

    test('Step 3 -> step 4, intervalle = round(7 * 2.5) = 18 jours', () {
      const initial = WordProgress(
        wordId: 1,
        step: 3,
        intervalDays: 7,
        easeFactor: 2.5,
        consecutiveSuccesses: 3,
      );
      final next = SrsCalculator.calculateNextReview(
        current: initial,
        isSuccess: true,
        now: now,
      );

      expect(next.step, 4);
      expect(next.intervalDays, 18);
      expect(next.status, WordStatus.review);
      expect(next.consecutiveSuccesses, 4);
      expect(next.nextReviewAt, now.add(const Duration(days: 18)));
    });

    test('Step 4 -> step 5 passe à mastered uniquement en rappel actif', () {
      const initial = WordProgress(
        wordId: 1,
        step: 4,
        intervalDays: 18,
        easeFactor: 2.5,
        consecutiveSuccesses: 4,
      );
      final passiveNext = SrsCalculator.calculateNextReview(
        current: initial,
        isSuccess: true,
        effort: RecallEffort.recognition,
        modeName: ConcretePracticeMode.matching.name,
        now: now,
      );
      expect(passiveNext.step, 5);
      expect(passiveNext.status, WordStatus.review);

      final activeNext = SrsCalculator.calculateNextReview(
        current: initial,
        isSuccess: true,
        effort: RecallEffort.active,
        modeName: ConcretePracticeMode.canvas.name,
        now: now,
      );
      expect(activeNext.step, 5);
      expect(activeNext.status, WordStatus.mastered);
      expect(activeNext.consecutiveSuccesses, 5);
    });
  });

  group('SrsCalculator - Règles Lingvist sur échec, aide et réapprentissage', () {
    final now = DateTime(2026, 1, 1, 10, 0);

    test('Échec réinitialise à step 0, active relearningRemaining=2 et incrémente lapses', () {
      const initial = WordProgress(
        wordId: 1,
        step: 4,
        intervalDays: 18,
        easeFactor: 2.5,
        consecutiveSuccesses: 4,
        status: WordStatus.review,
      );
      final next = SrsCalculator.calculateNextReview(
        current: initial,
        isSuccess: false,
        modeName: ConcretePracticeMode.canvas.name,
        now: now,
      );

      expect(next.step, 0);
      expect(next.intervalDays, 0);
      expect(next.easeFactor, 2.3);
      expect(next.status, WordStatus.learning);
      expect(next.consecutiveSuccesses, 0);
      expect(next.lapses, 1);
      expect(next.relearningRemaining, 2);
      expect(next.lastMode, 'canvas');
      expect(next.nextReviewAt, now);
      expect(next.isDue(now), isTrue);
    });

    test('Réussite pendant le réapprentissage exige 2 confirmations avant progression long terme', () {
      const failed = WordProgress(
        wordId: 1,
        step: 0,
        intervalDays: 0,
        easeFactor: 2.3,
        status: WordStatus.learning,
        lapses: 1,
        relearningRemaining: 2,
      );

      // 1re réussite (intra-session) : ne gradue pas ! Reste dû immédiatement.
      final firstPass = SrsCalculator.calculateNextReview(
        current: failed,
        isSuccess: true,
        now: now,
      );
      expect(firstPass.relearningRemaining, 1);
      expect(firstPass.step, 0);
      expect(firstPass.intervalDays, 0);
      expect(firstPass.status, WordStatus.learning);
      expect(firstPass.isDue(now), isTrue);

      // 2e réussite (session suivante) : sort du réapprentissage et reprend à step 1 (J+1).
      final later = now.add(const Duration(hours: 6));
      final secondPass = SrsCalculator.calculateNextReview(
        current: firstPass,
        isSuccess: true,
        now: later,
      );
      expect(secondPass.relearningRemaining, 0);
      expect(secondPass.step, 1);
      expect(secondPass.intervalDays, 1);
      expect(secondPass.status, WordStatus.learning);
      expect(secondPass.nextReviewAt, later.add(const Duration(days: 1)));
      expect(secondPass.isDue(later), isFalse);
    });

    test('Réussite avec aide (calque/indice) maintient la carte en réapprentissage dû', () {
      const initial = WordProgress(
        wordId: 1,
        step: 2,
        intervalDays: 3,
        easeFactor: 2.5,
        status: WordStatus.learning,
        consecutiveSuccesses: 2,
      );
      final assisted = SrsCalculator.calculateNextReview(
        current: initial,
        isSuccess: true,
        usedHint: true,
        now: now,
      );

      expect(assisted.relearningRemaining, 1);
      expect(assisted.status, WordStatus.learning);
      expect(assisted.consecutiveSuccesses, 0);
      expect(assisted.nextReviewAt, now);
      expect(assisted.isDue(now), isTrue);
    });

    test('EaseFactor ne descend jamais sous le plancher de 1.3', () {
      const initial = WordProgress(
        wordId: 1,
        step: 2,
        intervalDays: 3,
        easeFactor: 1.4,
        consecutiveSuccesses: 2,
      );
      final next = SrsCalculator.calculateNextReview(
        current: initial,
        isSuccess: false,
        now: now,
      );

      expect(next.easeFactor, 1.3);
    });
  });
}
