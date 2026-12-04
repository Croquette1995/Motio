import 'dart:collection';
import '../../vocabulary/domain/word.dart';
import 'practice_mode.dart';
import 'word_progress.dart';

class SessionCard {
  final Word word;
  final WordProgress progress;
  final bool hasFailedOnce;
  final int failureCountInSession;
  final ConcretePracticeMode? lastAttemptedMode;

  const SessionCard({
    required this.word,
    required this.progress,
    this.hasFailedOnce = false,
    this.failureCountInSession = 0,
    this.lastAttemptedMode,
  });

  SessionCard copyWith({
    Word? word,
    WordProgress? progress,
    bool? hasFailedOnce,
    int? failureCountInSession,
    ConcretePracticeMode? lastAttemptedMode,
  }) {
    return SessionCard(
      word: word ?? this.word,
      progress: progress ?? this.progress,
      hasFailedOnce: hasFailedOnce ?? this.hasFailedOnce,
      failureCountInSession: failureCountInSession ?? this.failureCountInSession,
      lastAttemptedMode: lastAttemptedMode ?? this.lastAttemptedMode,
    );
  }
}

class StudySession {
  final Queue<SessionCard> remainingQueue;
  final List<SessionCard> completedCards;
  final List<SessionCard> deferredCards;
  final int initialCardCount;

  StudySession({
    required List<SessionCard> initialCards,
  })  : remainingQueue = Queue.from(initialCards),
        completedCards = [],
        deferredCards = [],
        initialCardCount = initialCards.length;

  bool get isCompleted => remainingQueue.isEmpty;
  int get remainingCount => remainingQueue.length;
  int get completedCount => completedCards.length;
  double get progressRatio =>
      initialCardCount == 0 ? 1.0 : (completedCount / initialCardCount).clamp(0.0, 1.0);

  SessionCard? get currentCard => remainingQueue.isNotEmpty ? remainingQueue.first : null;
}
