import 'dart:math' as math;

import '../data/drift_progress_repository.dart';
import '../domain/practice_mode.dart';
import '../domain/srs_calculator.dart';
import '../domain/study_session.dart';
import '../domain/word_progress.dart';

class SrsService {
  final DriftProgressRepository progressRepository;

  static const int minIntraSessionSpacing = 3;
  static const int maxIntraSessionRetries = 2;

  SrsService(this.progressRepository);

  /// Processes the user's answer on the current session card using a
  /// Lingvist-inspired spaced-relearning flow:
  /// - Success (unassisted):
  ///   - Advances SRS or decrements `relearningRemaining` (a word recovered
  ///     after failing in the same session keeps `relearningRemaining >= 1`
  ///     and stays due for the next session).
  /// - Failure:
  ///   - Resets consolidation (`step = 0`, `relearningRemaining = 2`, `lapses + 1`).
  ///   - If other cards remain and intra-session retries < [maxIntraSessionRetries],
  ///     re-inserts the card 3-4 positions later in the queue (not immediately,
  ///     to avoid echoic recall).
  ///   - If no other cards remain (last card) or retries are exhausted, parks
  ///     the card as due for the next session without looping endlessly.
  Future<WordProgress?> submitAnswer({
    required StudySession session,
    required bool isSuccess,
    bool usedHint = false,
    RecallEffort effort = RecallEffort.active,
    ConcretePracticeMode? mode,
    DateTime? now,
  }) async {
    if (session.isCompleted) return null;

    final currentCard = session.currentCard;
    if (currentCard == null) return null;

    final referenceTime = now ?? DateTime.now();
    final modeName = mode?.name ?? currentCard.lastAttemptedMode?.name;

    session.remainingQueue.removeFirst();

    final updatedProgress = SrsCalculator.calculateNextReview(
      current: currentCard.progress,
      isSuccess: isSuccess,
      usedHint: usedHint,
      effort: effort,
      modeName: modeName,
      now: referenceTime,
    );

    await progressRepository.saveProgress(updatedProgress);

    if (isSuccess) {
      session.completedCards.add(
        currentCard.copyWith(
          progress: updatedProgress,
          lastAttemptedMode: mode ?? currentCard.lastAttemptedMode,
        ),
      );
      return updatedProgress;
    }

    final canRequeue =
        session.remainingQueue.isNotEmpty &&
        currentCard.failureCountInSession < maxIntraSessionRetries;

    if (canRequeue) {
      final insertOffset = math.min(
        minIntraSessionSpacing + currentCard.failureCountInSession,
        session.remainingQueue.length,
      );
      final reQueuedCard = currentCard.copyWith(
        progress: updatedProgress,
        hasFailedOnce: true,
        failureCountInSession: currentCard.failureCountInSession + 1,
        lastAttemptedMode: mode ?? currentCard.lastAttemptedMode,
      );
      final queueList = session.remainingQueue.toList(growable: true)
        ..insert(insertOffset, reQueuedCard);
      session.remainingQueue
        ..clear()
        ..addAll(queueList);
    } else {
      // Last card of the session or retry cap reached: avoid zero-spacing
      // immediate loop; keep card due (relearningRemaining = 2) for next session.
      final deferredCard = currentCard.copyWith(
        progress: updatedProgress,
        hasFailedOnce: true,
        failureCountInSession: currentCard.failureCountInSession + 1,
        lastAttemptedMode: mode ?? currentCard.lastAttemptedMode,
      );
      session.deferredCards.add(deferredCard);
      session.completedCards.add(deferredCard);
    }

    return updatedProgress;
  }
}
