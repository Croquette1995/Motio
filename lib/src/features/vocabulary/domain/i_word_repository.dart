import 'word.dart';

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
}
