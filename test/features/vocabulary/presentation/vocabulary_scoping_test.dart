import 'package:drift/drift.dart' hide Column;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/features/settings/application/voice_settings_controller.dart';
import 'package:lexiflow/src/features/settings/domain/voice_settings.dart';
import 'package:lexiflow/src/features/vocabulary/presentation/vocabulary_controller.dart';

class FixedVoiceSettingsNotifier extends VoiceSettingsNotifier {
  FixedVoiceSettingsNotifier(this._languageCode);
  final String _languageCode;

  @override
  VoiceSettings build() => VoiceSettings(languageCode: _languageCode);
}

/// Issue 74 : le contenu servi (vocabulaire, catégories) est scopé par la
/// langue apprise courante ; changer de langue change le corpus servi.
void main() {
  ProviderContainer buildContainer(AppDatabase testDb, String languageCode) {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(testDb),
        voiceSettingsProvider.overrideWith(
          () => FixedVoiceSettingsNotifier(languageCode),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('allWordsProvider ne sert que les mots de la langue apprise', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.seedInitialData();
    addTearDown(db.close);

    final englishContainer = buildContainer(db, 'en');
    final englishWords = await englishContainer.read(allWordsProvider.future);
    expect(englishWords, isNotEmpty);
    expect(englishWords.every((w) => w.language == 'en'), isTrue,
        reason: 'langue apprise anglais : corpus anglais uniquement');

    final frenchContainer = buildContainer(db, 'fr');
    final frenchWords = await frenchContainer.read(allWordsProvider.future);
    expect(frenchWords, isNotEmpty);
    expect(frenchWords.every((w) => w.language == 'fr'), isTrue);
    expect(
      frenchWords.any((w) => englishWords.any((e) => e.id == w.id)),
      isFalse,
      reason: 'aucun mot anglais ne doit être servi en français',
    );
  });

  test('categoriesProvider ne sert que les catégories de la langue apprise', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.seedInitialData();
    addTearDown(db.close);

    final englishContainer = buildContainer(db, 'en');
    final englishCategories =
        await englishContainer.read(categoriesProvider.future);
    expect(englishCategories, isNotEmpty);

    await db.into(db.wordsTable).insert(
          WordsTableCompanion.insert(
            term: 'motuniquefr',
            translation: 'unique',
            contextSentence: 'Une catégorie propre au corpus français.',
            category: 'Catégorie FR unique',
            level: 'A1',
            language: const Value('fr'),
          ),
        );

    final frenchContainer = buildContainer(db, 'fr');
    final frenchCategories =
        await frenchContainer.read(categoriesProvider.future);
    expect(frenchCategories, isNotEmpty);
    expect(frenchCategories, contains('Catégorie FR unique'));
    expect(englishCategories, isNot(contains('Catégorie FR unique')));
  });
}
