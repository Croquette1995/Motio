import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/features/learning_engine/application/srs_service.dart';
import 'package:lexiflow/src/features/learning_engine/data/drift_progress_repository.dart';
import 'package:lexiflow/src/features/learning_engine/domain/practice_mode.dart';
import 'package:lexiflow/src/features/learning_engine/domain/study_session.dart';
import 'package:lexiflow/src/features/learning_engine/domain/word_progress.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';

void main() {
  late AppDatabase db;
  late DriftProgressRepository progressRepo;
  late SrsService srsService;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    progressRepo = DriftProgressRepository(db);
    srsService = SrsService(progressRepo);
  });

  tearDown(() async {
    await db.close();
  });

  Word createMockWord(int id, String term) {
    return Word(
      id: id,
      term: term,
      translation: 'traduction_$term',
      contextSentence: 'This is $term.',
      category: 'Work & Tech',
      level: 'B1',
      createdAt: DateTime(2026, 1, 1),
    );
  }

  test(
    'Échec sur une file avec d\'autres cartes ré-insère à +3 positions (pas immédiatement ni tout au bout)',
    () async {
      final now = DateTime(2026, 1, 10, 14, 0);
      final cards = List.generate(
        6,
        (i) => SessionCard(
          word: createMockWord(i + 1, 'word_${i + 1}'),
          progress: WordProgress(
            wordId: i + 1,
            step: 2,
            status: WordStatus.learning,
          ),
        ),
      );
      final session = StudySession(initialCards: cards);

      final updated = await srsService.submitAnswer(
        session: session,
        isSuccess: false,
        mode: ConcretePracticeMode.cloze,
        now: now,
      );

      expect(updated, isNotNull);
      expect(updated!.lapses, 1);
      expect(updated.relearningRemaining, 2);
      expect(updated.step, 0);
      expect(updated.isDue(now), isTrue);

      // Après retrait de word_1, il restait 5 cartes [2,3,4,5,6].
      // Ré-insertion à offset 3 -> [2, 3, 4, 1, 5, 6].
      final remainingIds =
          session.remainingQueue.map((c) => c.word.id).toList();
      expect(remainingIds, [2, 3, 4, 1, 5, 6]);
      expect(session.remainingQueue.elementAt(3).hasFailedOnce, isTrue);
      expect(session.remainingQueue.elementAt(3).failureCountInSession, 1);
    },
  );

  test(
    'Un mot retrouvé une fois après échec reste en réapprentissage (relearningRemaining=1) et dû pour la session suivante',
    () async {
      final now = DateTime(2026, 1, 10, 14, 0);
      final word1 = createMockWord(1, 'deadline');
      final word2 = createMockWord(2, 'budget');
      final session = StudySession(
        initialCards: [
          SessionCard(
            word: word1,
            progress: const WordProgress(
              wordId: 1,
              step: 2,
              status: WordStatus.learning,
            ),
          ),
          SessionCard(
            word: word2,
            progress: const WordProgress(
              wordId: 2,
              step: 1,
              status: WordStatus.learning,
            ),
          ),
        ],
      );

      // 1. Échec initial sur word1 (il reste word2 -> word1 revient après word2)
      await srsService.submitAnswer(
        session: session,
        isSuccess: false,
        now: now,
      );
      expect(session.remainingQueue.map((c) => c.word.id).toList(), [2, 1]);

      // 2. Succès sur word2
      await srsService.submitAnswer(
        session: session,
        isSuccess: true,
        now: now,
      );

      // 3. Succès sur word1 lors de son retour dans la même session
      final recovered = await srsService.submitAnswer(
        session: session,
        isSuccess: true,
        now: now,
      );

      expect(session.isCompleted, isTrue);
      expect(recovered, isNotNull);
      expect(recovered!.relearningRemaining, 1);
      expect(recovered.status, WordStatus.learning);
      expect(recovered.isDue(now), isTrue);

      // En base de données, il reste dû pour la prochaine session
      final dueList = await progressRepo.getDueProgresses(asOf: now);
      expect(dueList.map((p) => p.wordId), contains(1));

      // 4. Session suivante : succès du premier coup consolide enfin le mot !
      final nextSessionTime = now.add(const Duration(hours: 4));
      final nextSession = StudySession(
        initialCards: [SessionCard(word: word1, progress: recovered)],
      );
      final graduated = await srsService.submitAnswer(
        session: nextSession,
        isSuccess: true,
        now: nextSessionTime,
      );
      expect(graduated!.relearningRemaining, 0);
      expect(graduated.step, 1);
      expect(graduated.intervalDays, 1);
      expect(graduated.isDue(nextSessionTime), isFalse);
    },
  );

  test(
    'Échec sur la dernière carte de la file ne boucle pas immédiatement et la diffère proprement à la session suivante',
    () async {
      final now = DateTime(2026, 1, 10, 14, 0);
      final word = createMockWord(1, 'deadline');
      final session = StudySession(
        initialCards: [
          SessionCard(
            word: word,
            progress: const WordProgress(
              wordId: 1,
              step: 2,
              status: WordStatus.learning,
            ),
          ),
        ],
      );

      final updated = await srsService.submitAnswer(
        session: session,
        isSuccess: false,
        now: now,
      );

      expect(session.isCompleted, isTrue);
      expect(session.deferredCards.length, 1);
      expect(session.deferredCards.first.word.id, 1);
      expect(updated!.relearningRemaining, 2);
      expect(updated.isDue(now), isTrue);

      final fromDb = await progressRepo.getProgressByWordId(1);
      expect(fromDb!.relearningRemaining, 2);
      expect(fromDb.isDue(now), isTrue);
    },
  );

  test(
    'Plafond maxIntraSessionRetries évite toute boucle infinie même avec plusieurs cartes',
    () async {
      final now = DateTime(2026, 1, 10, 14, 0);
      final session = StudySession(
        initialCards: [
          SessionCard(
            word: createMockWord(1, 'w1'),
            progress: const WordProgress(wordId: 1),
          ),
          SessionCard(
            word: createMockWord(2, 'w2'),
            progress: const WordProgress(wordId: 2),
          ),
        ],
      );

      // Échec 1 sur w1 -> ré-inséré après w2
      await srsService.submitAnswer(session: session, isSuccess: false, now: now);
      // Succès sur w2 -> reste seulement w1 (dernière carte)
      await srsService.submitAnswer(session: session, isSuccess: true, now: now);
      // Échec 2 sur w1 en fin de file -> différé proprement, session terminée
      await srsService.submitAnswer(session: session, isSuccess: false, now: now);

      expect(session.isCompleted, isTrue);
      expect(session.deferredCards.length, 1);
      expect(session.deferredCards.first.progress.lapses, 2);
      expect(session.deferredCards.first.progress.relearningRemaining, 2);
    },
  );
}
