import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/database/app_database.dart';

/// Issue 74 : migration v4 -> v5 — le vocabulaire des langues fr/de/ro est
/// seedé à la première ouverture, sans perdre les données utilisateur.
void main() {
  test("Drift migration v4 -> v5 seede les langues fr/de/ro et préserve l'existant", () async {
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
          INSERT INTO words_table (term, translation, context_sentence, category, level)
          VALUES ('legacy', 'héritage', 'Legacy data stays.', 'Work & Tech', 'B2');
        ''');
        rawDb.execute('PRAGMA user_version = 4;');
      },
    );

    final db = AppDatabase(executor);
    expect(db.schemaVersion, 5);

    final words = await db.select(db.wordsTable).get();
    expect(words.map((w) => w.term), contains('legacy'));

    final byLanguage = {for (final l in ['en', 'fr', 'de', 'ro']) l: 0};
    for (final w in words) {
      byLanguage[w.language] = (byLanguage[w.language] ?? 0) + 1;
    }
    expect(byLanguage['en'], 161,
        reason: 'le vocabulaire anglais (160 mots) + données utilisateur sont conservés');
    for (final language in ['fr', 'de', 'ro']) {
      expect(
        byLanguage[language],
        40,
        reason: 'la langue $language est seedée par la migration v5',
      );
    }

    // Chaque mot seedé ou préexistant possède une ligne de progression SRS
    // « new » : le scheduler ne sert que des mots dotés d'un état.
    final progressWordIds =
        (await db.select(db.wordProgressTable).get()).map((p) => p.wordId).toSet();
    for (final word in words) {
      expect(
        progressWordIds.contains(word.id),
        isTrue,
        reason: 'progression SRS manquante pour ${word.term}',
      );
    }

    await db.close();
  });
}
