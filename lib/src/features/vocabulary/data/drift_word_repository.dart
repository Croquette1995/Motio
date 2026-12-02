import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../domain/i_word_repository.dart';
import '../domain/word.dart';
import 'word_mapper.dart';

class DriftWordRepository implements IWordRepository {
  final AppDatabase db;

  DriftWordRepository(this.db);

  @override
  Future<List<Word>> getAllWords({String? language}) async {
    final query = db.select(db.wordsTable);
    if (language != null) {
      query.where((tbl) => tbl.language.equals(language));
    }
    final entries = await query.get();
    return entries.map((e) => e.toDomain()).toList();
  }

  @override
  Future<Word?> getWordById(int id) async {
    final query = db.select(db.wordsTable)..where((tbl) => tbl.id.equals(id));
    final entry = await query.getSingleOrNull();
    return entry?.toDomain();
  }

  @override
  Future<List<Word>> getWordsByCategory(String category, {String? language}) async {
    final query = db.select(db.wordsTable)
      ..where((tbl) => tbl.category.equals(category));
    if (language != null) {
      query.where((tbl) => tbl.language.equals(language));
    }
    final entries = await query.get();
    return entries.map((e) => e.toDomain()).toList();
  }

  @override
  Future<List<Word>> getWordsByLevel(String level, {String? language}) async {
    final query = db.select(db.wordsTable)
      ..where((tbl) => tbl.level.equals(level));
    if (language != null) {
      query.where((tbl) => tbl.language.equals(language));
    }
    final entries = await query.get();
    return entries.map((e) => e.toDomain()).toList();
  }

  @override
  Future<List<String>> getCategories({String? language}) async {
    final query = db.selectOnly(db.wordsTable, distinct: true)
      ..addColumns([db.wordsTable.category]);
    if (language != null) {
      query.where(db.wordsTable.language.equals(language));
    }
    final rows = await query.get();
    return rows
        .map((row) => row.read(db.wordsTable.category))
        .whereType<String>()
        .toList();
  }

  @override
  Future<bool> wordExists(String term, {String language = 'en'}) async {
    return db.wordExists(term, language: language);
  }

  @override
  Future<Word> addWord({
    required String term,
    required String translation,
    required String contextSentence,
    required String category,
    required String level,
    String pos = 'noun',
    String language = 'en',
    String targetLanguage = 'fr',
    double frequencyScore = 4.0,
    String? lemma,
  }) async {
    final wordId = await db.into(db.wordsTable).insert(
          WordsTableCompanion.insert(
            term: term,
            translation: translation,
            contextSentence: contextSentence,
            category: category,
            level: level,
            language: Value(language),
            targetLanguage: Value(targetLanguage),
            pos: Value(pos),
            frequencyScore: Value(frequencyScore),
            lemma: Value(lemma),
          ),
        );

    // Initialiser automatiquement la progression SRS pour ce nouveau mot
    await db.into(db.wordProgressTable).insert(
          WordProgressTableCompanion.insert(
            wordId: wordId,
            status: 'new',
            step: const Value(0),
            easeFactor: const Value(2.5),
            intervalDays: const Value(0),
            consecutiveSuccesses: const Value(0),
          ),
        );

    final newEntry = await (db.select(db.wordsTable)..where((tbl) => tbl.id.equals(wordId))).getSingle();
    return newEntry.toDomain();
  }

  @override
  Future<List<Word>> addWordsBatch(List<WordBatchEntry> entries) async {
    if (entries.isEmpty) return const [];

    return db.transaction(() async {
      final maxIdExpr = db.wordsTable.id.max();
      final maxRow = await (db.selectOnly(db.wordsTable)..addColumns([maxIdExpr])).getSingle();
      final maxIdBefore = maxRow.read(maxIdExpr) ?? 0;

      await db.batch((batch) {
        batch.insertAll(
          db.wordsTable,
          entries
              .map(
                (entry) => WordsTableCompanion.insert(
                  term: entry.term,
                  translation: entry.translation,
                  contextSentence: entry.contextSentence,
                  category: entry.category,
                  level: entry.level,
                  language: Value(entry.language),
                  targetLanguage: Value(entry.targetLanguage),
                  pos: Value(entry.pos),
                  frequencyScore: Value(entry.frequencyScore),
                  lemma: Value(entry.lemma),
                ),
              )
              .toList(growable: false),
        );
      });

      final inserted = await (db.select(db.wordsTable)
            ..where((tbl) => tbl.id.isBiggerThanValue(maxIdBefore))
            ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)]))
          .get();

      if (inserted.isEmpty) return const [];

      await db.batch((batch) {
        batch.insertAll(
          db.wordProgressTable,
          inserted
              .map(
                (word) => WordProgressTableCompanion.insert(
                  wordId: word.id,
                  status: 'new',
                  step: const Value(0),
                  easeFactor: const Value(2.5),
                  intervalDays: const Value(0),
                  consecutiveSuccesses: const Value(0),
                ),
              )
              .toList(growable: false),
        );
      });

      return inserted.map((e) => e.toDomain()).toList(growable: false);
    });
  }
}
