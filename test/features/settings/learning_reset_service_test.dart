import 'package:drift/drift.dart' hide Column, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/features/settings/application/learning_reset_service.dart';
import 'package:lexiflow/src/features/vocabulary/data/drift_word_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('resetProgress efface la progression SRS et les leçons sans toucher au référentiel', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final service = LearningResetService(db);
    final wordsBefore = await db.select(db.wordsTable).get();
    expect(wordsBefore, isNotEmpty);
    final enWordsBefore = wordsBefore.where((w) => w.language == 'en').length;

    final languages = await db.select(db.languagesTable).get();
    final langIdByCode = {for (final l in languages) l.code: l.id};
    final lessons = await db.select(db.grammarLessonsTable).get();
    final enLesson = lessons.firstWhere((l) => l.langId == langIdByCode['en']);
    final frLesson = lessons.firstWhere((l) => l.langId == langIdByCode['fr']);
    await db.into(db.lessonProgressTable).insert(
          LessonProgressTableCompanion.insert(lessonId: enLesson.id, score: const Value(0.8)),
        );
    await db.into(db.lessonProgressTable).insert(
          LessonProgressTableCompanion.insert(lessonId: frLesson.id, score: const Value(0.6)),
        );

    final summary = await service.reset(
      options: const LearningResetOptions(
        resetProgress: true,
        deleteTatoebaWords: false,
        relaunchOnboarding: false,
      ),
    );

    expect(summary.wordsDeleted, 0);
    expect(summary.lessonProgressRowsDeleted, 1);
    expect(summary.wordProgressRowsDeleted, enWordsBefore);

    // Les autres langues conservent leur progression SRS et de leçons.
    final progressAfter = await db.select(db.wordProgressTable).get();
    expect(progressAfter.length, wordsBefore.length);
    expect(progressAfter.every((p) => p.status == 'new'), isTrue);
    final lessonProgressAfter = await db.select(db.lessonProgressTable).get();
    expect(lessonProgressAfter.length, 1);
    expect(lessonProgressAfter.single.lessonId, frLesson.id);
    expect((await db.select(db.wordsTable).get()).length, wordsBefore.length);
    expect(await db.select(db.grammarLessonsTable).get(), isNotEmpty);
  });

  test('deleteTatoebaWords supprime les mots ajoutés par l\u2019utilisateur mais pas le vocabulaire embarqué', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final repo = DriftWordRepository(db);
    final wordsBefore = await db.select(db.wordsTable).get();
    await repo.addWord(
      term: 'flibbertigibbet',
      translation: 'bavard(e)',
      contextSentence: 'My aunt is a real flibbertigibbet.',
      category: 'Daily Life',
      level: 'B2',
    );

    final service = LearningResetService(db);
    final summary = await service.reset(
      options: const LearningResetOptions(
        resetProgress: false,
        deleteTatoebaWords: true,
        relaunchOnboarding: false,
      ),
    );

    expect(summary.wordsDeleted, 1);
    final rowsAfter = await db.select(db.wordsTable).get();
    final termsAfter = rowsAfter.map((w) => w.term).toSet();
    expect(termsAfter.contains('flibbertigibbet'), isFalse);
    expect(rowsAfter.length, wordsBefore.length);
    expect(termsAfter.contains('hello'), isTrue);

    final progressWordIds =
        (await db.select(db.wordProgressTable).get()).map((p) => p.wordId).toSet();
    for (final word in await db.select(db.wordsTable).get()) {
      expect(progressWordIds.contains(word.id), isTrue);
    }
  });

  test('reset scopé par langue : fr réinitialisé, en conservé (Issue 74)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final repo = DriftWordRepository(db);
    final enWords = await db.select(db.wordsTable).get();
    final enWordsBefore = enWords.where((w) => w.language == 'en').length;
    final frWordsBefore = enWords.where((w) => w.language == 'fr').length;

    await repo.addWord(
      term: 'flibbertigibbet',
      translation: 'bavard(e)',
      contextSentence: 'My aunt is a real flibbertigibbet.',
      category: 'Daily Life',
      level: 'B2',
    );

    // Progression SRS distincte : tous les mots 'en' maîtrisés, tous les
    // mots 'fr' également maîtrisés avant le reset de 'fr'.
    final wordsToMaster = await db.select(db.wordsTable).get();
    for (final word in wordsToMaster.where((w) => w.language == 'en')) {
      await (db.update(db.wordProgressTable)
            ..where((tbl) => tbl.wordId.equals(word.id)))
          .write(const WordProgressTableCompanion(status: Value('mastered')));
    }
    for (final word in enWords.where((w) => w.language == 'fr')) {
      await (db.update(db.wordProgressTable)
            ..where((tbl) => tbl.wordId.equals(word.id)))
          .write(const WordProgressTableCompanion(status: Value('mastered')));
    }
    final service = LearningResetService(db);
    final summary = await service.reset(
      options: const LearningResetOptions(
        resetProgress: true,
        deleteTatoebaWords: true,
        relaunchOnboarding: false,
      ),
      language: 'fr',
    );

    expect(summary.wordProgressRowsDeleted, frWordsBefore);
    expect(summary.wordsDeleted, 0);

    final wordsAfter = await db.select(db.wordsTable).get();
    expect(wordsAfter.where((w) => w.language == 'en').length, enWordsBefore + 1);
    expect(wordsAfter.where((w) => w.language == 'fr').length, frWordsBefore);

    final progressAfter = await db.select(db.wordProgressTable).get();
    final statusByWordId = {for (final p in progressAfter) p.wordId: p.status};
    for (final word in wordsAfter.where((w) => w.language == 'en')) {
      expect(statusByWordId[word.id], 'mastered',
          reason: 'la progression en de ${word.term} doit être conservée');
    }
    for (final word in wordsAfter.where((w) => w.language == 'fr')) {
      expect(statusByWordId[word.id], 'new',
          reason: 'la progression fr de ${word.term} repart à zéro');
    }
  });

  test('clearUnlocks est scopé par langue (Issue 74)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    SharedPreferences.setMockInitialValues({
      'unlocked_cefr_levels_en': ['A2'],
      'unlocked_cefr_levels_fr': ['A2'],
      'unlocked_cefr_levels': ['B1'],
    });

    final service = LearningResetService(db);
    await service.clearUnlocks(language: 'fr');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('unlocked_cefr_levels_fr'), isNull);
    expect(prefs.getStringList('unlocked_cefr_levels_en'), ['A2']);
    expect(prefs.getStringList('unlocked_cefr_levels'), ['B1']);

    await service.clearUnlocks(language: 'en');
    final prefsAfter = await SharedPreferences.getInstance();
    expect(prefsAfter.getStringList('unlocked_cefr_levels_en'), isNull);
    expect(prefsAfter.getStringList('unlocked_cefr_levels'), isNull);
  });

  test('reset sans action ne modifie rien', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final service = LearningResetService(db);
    final wordsBefore = await db.select(db.wordsTable).get();
    final progressBefore = await db.select(db.wordProgressTable).get();

    final summary = await service.reset(
      options: const LearningResetOptions(
        resetProgress: false,
        deleteTatoebaWords: false,
        relaunchOnboarding: false,
      ),
    );

    expect(summary.wordsDeleted, 0);
    expect(summary.wordProgressRowsDeleted, 0);
    expect((await db.select(db.wordsTable).get()).length, wordsBefore.length);
    expect((await db.select(db.wordProgressTable).get()).length, progressBefore.length);
  });

  test('learningResetServiceProvider est câblé sur la base de l\u2019app', () {
    final testDb = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(testDb)],
    );
    addTearDown(() async {
      container.dispose();
      await testDb.close();
    });

    final service = container.read(learningResetServiceProvider);
    expect(service, isA<LearningResetService>());
  });
}
