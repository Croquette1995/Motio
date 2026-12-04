import 'dart:math' as math;
import 'word_progress.dart';

enum RecallEffort { recognition, active }

class SrsCalculator {
  static const double minEaseFactor = 1.3;
  static const double defaultEaseFactor = 2.5;
  static const double easeFactorPenalty = 0.2;
  static const int defaultRelearningSteps = 2;

  /// Pure function calculating the updated WordProgress based on success/failure,
  /// hint usage, and cognitive recall effort.
  static WordProgress calculateNextReview({
    required WordProgress current,
    required bool isSuccess,
    bool usedHint = false,
    RecallEffort effort = RecallEffort.active,
    String? modeName,
    DateTime? now,
  }) {
    final referenceTime = now ?? DateTime.now();
    final effectiveMode = modeName ?? current.lastMode;

    if (!isSuccess) {
      // Failure: reset consolidation, record lapse, and require 2 spaced
      // confirmations (intra-session + next session) before long-term growth.
      final updatedEaseFactor = math.max(
        minEaseFactor,
        current.easeFactor - easeFactorPenalty,
      );
      final roundedEase = double.parse(updatedEaseFactor.toStringAsFixed(2));

      return current.copyWith(
        step: 0,
        intervalDays: 0,
        easeFactor: roundedEase,
        status: WordStatus.learning,
        consecutiveSuccesses: 0,
        lapses: current.lapses + 1,
        relearningRemaining: defaultRelearningSteps,
        lastMode: effectiveMode,
        lastReviewedAt: referenceTime,
        nextReviewAt: referenceTime,
      );
    }

    if (usedHint) {
      // Assisted recall (e.g. tracing watermark or cloze hint) does not advance
      // long-term mastery: keep card due for an unassisted check next session.
      final pendingRelearn = math.max(1, current.relearningRemaining);
      return current.copyWith(
        status: WordStatus.learning,
        consecutiveSuccesses: 0,
        relearningRemaining: pendingRelearn,
        lastMode: effectiveMode,
        lastReviewedAt: referenceTime,
        nextReviewAt: referenceTime,
      );
    }

    if (current.relearningRemaining > 0) {
      final remaining = current.relearningRemaining - 1;
      if (remaining > 0) {
        // First successful recall after a failure (typically same session):
        // stay in learning and remain due for the next session.
        return current.copyWith(
          step: 0,
          intervalDays: 0,
          status: WordStatus.learning,
          consecutiveSuccesses: 1,
          relearningRemaining: remaining,
          lastMode: effectiveMode,
          lastReviewedAt: referenceTime,
          nextReviewAt: referenceTime,
        );
      }

      // Final relearning confirmation succeeded cleanly in a later session:
      // graduate back onto the normal SRS curve at step 1 (1 day).
      return current.copyWith(
        step: 1,
        intervalDays: 1,
        status: WordStatus.learning,
        consecutiveSuccesses: current.consecutiveSuccesses + 1,
        relearningRemaining: 0,
        lastMode: effectiveMode,
        lastReviewedAt: referenceTime,
        nextReviewAt: referenceTime.add(const Duration(days: 1)),
      );
    }

    final int newStep;
    final int newIntervalDays;

    if (current.step == 0) {
      newStep = 1;
      newIntervalDays = 1;
    } else if (current.step == 1) {
      newStep = 2;
      newIntervalDays = 3;
    } else if (current.step == 2) {
      newStep = 3;
      newIntervalDays = 7;
    } else {
      newStep = current.step + 1;
      newIntervalDays = (current.intervalDays * current.easeFactor).round();
    }

    final WordStatus newStatus;
    if (newStep >= 5 && effort == RecallEffort.active) {
      newStatus = WordStatus.mastered;
    } else if (newStep >= 3) {
      newStatus = WordStatus.review;
    } else {
      newStatus = WordStatus.learning;
    }

    return current.copyWith(
      step: newStep,
      intervalDays: newIntervalDays,
      easeFactor: current.easeFactor,
      status: newStatus,
      consecutiveSuccesses: current.consecutiveSuccesses + 1,
      relearningRemaining: 0,
      lastMode: effectiveMode,
      lastReviewedAt: referenceTime,
      nextReviewAt: referenceTime.add(Duration(days: newIntervalDays)),
    );
  }
}
