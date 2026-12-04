import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/database/app_database.dart';

void main() {
  test(
    'Drift migration v5 -> v6 adds Lingvist SRS columns without losing existing progress',
    () async {
      final executor = NativeDatabase.memory(
        setup: (rawDb) {
          rawDb.execute('''
            CREATE TABLE words_table (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              term TEXT NOT NULL,
              translation TEXT NOT NULL,
              context_sentence TEXT NOT NULL,
              category TEXT NOT NULL,
              level TEXT NOT NULL,
              language TEXT NOT NULL DEFAULT 'en',
              target_language TEXT NOT NULL DEFAULT 'fr',
              pos TEXT NOT NULL DEFAULT 'noun',
              frequency_score REAL NOT NULL DEFAULT 4.0,
              lemma TEXT NULL,
              created_at INTEGER NOT NULL DEFAULT 0
            );
          ''');
          rawDb.execute('''
            CREATE TABLE word_progress_table (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              word_id INTEGER NOT NULL UNIQUE,
              status TEXT NOT NULL,
              step INTEGER NOT NULL DEFAULT 0,
              ease_factor REAL NOT NULL DEFAULT 2.5,
              interval_days INTEGER NOT NULL DEFAULT 0,
              last_reviewed_at INTEGER NULL,
              next_review_at INTEGER NULL,
              consecutive_successes INTEGER NOT NULL DEFAULT 0
            );
          ''');
          rawDb.execute('''
            INSERT INTO words_table (id, term, translation, context_sentence, category, level)
            VALUES (1, 'deadline', 'date limite', 'Meet the deadline.', 'Work & Tech', 'B1');
          ''');
          rawDb.execute('''
            INSERT INTO word_progress_table (word_id, status, step, ease_factor, interval_days, consecutive_successes)
            VALUES (1, 'review', 3, 2.5, 7, 3);
          ''');
          rawDb.execute('PRAGMA user_version = 5;');
        },
      );

      final db = AppDatabase(executor);
      addTearDown(db.close);
      expect(db.schemaVersion, 6);

      final progress = await (db.select(db.wordProgressTable)
            ..where((t) => t.wordId.equals(1)))
          .getSingle();

      expect(progress.status, 'review');
      expect(progress.step, 3);
      expect(progress.intervalDays, 7);
      expect(progress.lapses, 0);
      expect(progress.relearningRemaining, 0);
      expect(progress.lastMode, isNull);
    },
  );
}
