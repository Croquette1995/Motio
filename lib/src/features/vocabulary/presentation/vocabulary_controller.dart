import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../domain/word.dart';
import '../../../core/database/database_providers.dart';
import '../../learning_engine/domain/word_progress.dart';
import '../../settings/application/learned_language_controller.dart';
import '../../settings/application/user_level_controller.dart';

/// Clés canoniques de statut d'apprentissage (jamais affichées telles quelles :
/// les libellés localisés vivent dans les .arb, cf. Issue 70).
const statusNew = 'new';
const statusDue = 'due';
const statusLearning = 'learning';
const statusReview = 'review';
const statusMastered = 'mastered';
const statusLabelKeys = [statusDue, statusLearning, statusReview, statusMastered, statusNew];

final allWordsProvider = FutureProvider<List<Word>>((ref) async {
  final language = ref.watch(learnedLanguageProvider).code;
  final repo = ref.watch(wordRepositoryProvider);
  return repo.getAllWords(language: language);
});

final categoriesProvider = FutureProvider<List<String>>((ref) async {
  final language = ref.watch(learnedLanguageProvider).code;
  final repo = ref.watch(wordRepositoryProvider);
  return repo.getCategories(language: language);
});

class SelectedCategoryNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? cat) => state = cat;
}

final selectedCategoryProvider =
    NotifierProvider<SelectedCategoryNotifier, String?>(SelectedCategoryNotifier.new);

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void update(String query) => state = query;
}

final vocabularySearchQueryProvider =
    NotifierProvider<SearchQueryNotifier, String>(SearchQueryNotifier.new);

class SelectedStatusFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? status) => state = status;
}

final selectedStatusFilterProvider =
    NotifierProvider<SelectedStatusFilterNotifier, String?>(SelectedStatusFilterNotifier.new);

class SelectedLevelFilterNotifier extends Notifier<String?> {
  @override
  String? build() => ref.watch(userLevelProvider).code;

  void select(String? level) => state = level ?? ref.read(userLevelProvider).code;
}

final selectedLevelFilterProvider =
    NotifierProvider<SelectedLevelFilterNotifier, String?>(SelectedLevelFilterNotifier.new);

final wordProgressMapProvider = FutureProvider<Map<int, String>>((ref) async {
  final repo = ref.watch(progressRepositoryProvider);
  final wordsAsync = await ref.watch(allWordsProvider.future);
  final now = DateTime.now();
  final Map<int, String> map = {};
  for (final word in wordsAsync) {
    final prog = await repo.getProgressByWordId(word.id);
    if (prog == null || prog.lastReviewedAt == null) {
      map[word.id] = statusNew;
    } else if (prog.isDue(now)) {
      map[word.id] = statusDue;
    } else {
      map[word.id] = switch (prog.status) {
        WordStatus.newWord => statusNew,
        WordStatus.learning => statusLearning,
        WordStatus.review => statusReview,
        WordStatus.mastered => statusMastered,
      };
    }
  }
  return map;
});

final filteredWordsProvider = Provider<AsyncValue<List<Word>>>((ref) {
  final wordsAsync = ref.watch(allWordsProvider);
  final selectedCat = ref.watch(selectedCategoryProvider);
  final selectedStatus = ref.watch(selectedStatusFilterProvider);
  final selectedLevel = ref.watch(selectedLevelFilterProvider);
  final progressMap = ref.watch(wordProgressMapProvider).valueOrNull;
  final query = ref.watch(vocabularySearchQueryProvider).trim().toLowerCase();

  return wordsAsync.whenData((words) {
    return words.where((w) {
      final matchesCategory = selectedCat == null || w.category == selectedCat;
      final matchesStatus = selectedStatus == null ||
          (progressMap != null && progressMap[w.id] == selectedStatus);
      final matchesLevel = selectedLevel == null ||
          w.level.toUpperCase() == selectedLevel.toUpperCase();
      final matchesQuery = query.isEmpty ||
          w.term.toLowerCase().contains(query) ||
          w.translation.toLowerCase().contains(query);
      return matchesCategory && matchesStatus && matchesLevel && matchesQuery;
    }).toList();
  });
});


String vocabularyStatusLabel(AppLocalizations l10n, String key) {
  return switch (key) {
    statusDue => l10n.vocabularyStatusDue,
    statusLearning => l10n.vocabularyStatusLearning,
    statusReview => l10n.vocabularyStatusReview,
    statusMastered => l10n.vocabularyStatusMastered,
    _ => l10n.vocabularyStatusNew,
  };
}
