import 'word.dart';

class WordBatchEntry {
  final String term;
  final String translation;
  final String contextSentence;
  final String category;
  final String level;
  final String pos;
  final String language;
  final String targetLanguage;
  final double frequencyScore;
  final String? lemma;

  const WordBatchEntry({
    required this.term,
    required this.translation,
    required this.contextSentence,
    required this.category,
    required this.level,
    this.pos = 'noun',
    this.language = 'en',
    this.targetLanguage = 'fr',
    this.frequencyScore = 4.0,
    this.lemma,
  });
}

abstract class IWordRepository {
  Future<List<Word>> getAllWords({String? language});
  Future<Word?> getWordById(int id);
  Future<List<Word>> getWordsByCategory(String category, {String? language});
  Future<List<Word>> getWordsByLevel(String level, {String? language});
  Future<List<String>> getCategories({String? language});
  Future<bool> wordExists(String term, {String language = 'en'});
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
  });
  Future<List<Word>> addWordsBatch(List<WordBatchEntry> entries);
}
