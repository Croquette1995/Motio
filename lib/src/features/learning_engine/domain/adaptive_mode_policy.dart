import 'practice_mode.dart';
import 'study_session.dart';

class ResolvedCardExercise {
  final ConcretePracticeMode mode;
  final ClozeInputMode clozeInputMode;

  const ResolvedCardExercise({
    required this.mode,
    this.clozeInputMode = ClozeInputMode.multipleChoice,
  });
}

/// Pure policy resolving the concrete exercise and scaffolding level for a
/// session card based on user-selected [PracticeMode] and SRS progress.
class AdaptiveModePolicy {
  AdaptiveModePolicy._();

  static ResolvedCardExercise resolveForCard({
    required PracticeMode sessionMode,
    required SessionCard card,
    bool hasEnoughWordsForMatching = true,
  }) {
    switch (sessionMode) {
      case PracticeMode.canvas:
        return const ResolvedCardExercise(mode: ConcretePracticeMode.canvas);
      case PracticeMode.cloze:
        final useFreeText =
            !card.hasFailedOnce &&
            card.progress.relearningRemaining == 0 &&
            card.progress.step >= 2;
        return ResolvedCardExercise(
          mode: ConcretePracticeMode.cloze,
          clozeInputMode: useFreeText
              ? ClozeInputMode.freeText
              : ClozeInputMode.multipleChoice,
        );
      case PracticeMode.matching:
        return const ResolvedCardExercise(mode: ConcretePracticeMode.matching);
      case PracticeMode.adaptive:
        return _resolveAdaptive(
          card: card,
          hasEnoughWordsForMatching: hasEnoughWordsForMatching,
        );
    }
  }

  static ResolvedCardExercise _resolveAdaptive({
    required SessionCard card,
    required bool hasEnoughWordsForMatching,
  }) {
    final progress = card.progress;

    // If the card already failed in this session, scaffold back down to
    // guided contextual recognition before requiring pure active recall again.
    if (card.hasFailedOnce) {
      return const ResolvedCardExercise(
        mode: ConcretePracticeMode.cloze,
        clozeInputMode: ClozeInputMode.multipleChoice,
      );
    }

    // Relearning from an earlier session: test active recall in sentence
    // context on final confirmation (relearningRemaining == 1), otherwise
    // keep guided multiple-choice scaffolding when multiple lapses occurred.
    if (progress.relearningRemaining > 0) {
      if (progress.relearningRemaining == 1 && progress.lapses <= 2) {
        return const ResolvedCardExercise(
          mode: ConcretePracticeMode.cloze,
          clozeInputMode: ClozeInputMode.freeText,
        );
      }
      return const ResolvedCardExercise(
        mode: ConcretePracticeMode.cloze,
        clozeInputMode: ClozeInputMode.multipleChoice,
      );
    }

    // First contact (step 0 / new): alternate guided Matching and Cloze QCM.
    if (progress.isNew || progress.step == 0) {
      if (hasEnoughWordsForMatching && progress.lastMode != 'matching') {
        return const ResolvedCardExercise(mode: ConcretePracticeMode.matching);
      }
      return const ResolvedCardExercise(
        mode: ConcretePracticeMode.cloze,
        clozeInputMode: ClozeInputMode.multipleChoice,
      );
    }

    // Mid-learning (steps 1-2): active free-text recall in context (Lingvist core).
    if (progress.step <= 2) {
      return const ResolvedCardExercise(
        mode: ConcretePracticeMode.cloze,
        clozeInputMode: ClozeInputMode.freeText,
      );
    }

    // Review / consolidation (step >= 3): pure active recall via Canvas to earn mastered.
    return const ResolvedCardExercise(mode: ConcretePracticeMode.canvas);
  }
}
