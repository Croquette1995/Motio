import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/features/referentiel/application/referentiel_controllers.dart';
import 'package:lexiflow/src/features/settings/application/voice_settings_controller.dart';
import 'package:lexiflow/src/features/settings/domain/voice_settings.dart';

class FixedVoiceSettingsNotifier extends VoiceSettingsNotifier {
  @override
  VoiceSettings build() => const VoiceSettings(languageCode: 'en');
}

void main() {
  ProviderContainer buildContainer(AppDatabase testDb) {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(testDb),
        voiceSettingsProvider.overrideWith(FixedVoiceSettingsNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test("activeLanguageRecordProvider dérive de la langue apprise côté apprenant", () async {
    final testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();
    final container = buildContainer(testDb);
    addTearDown(testDb.close);

    final lang = await container.read(activeLanguageRecordProvider.future);
    expect(lang, isNotNull);
    expect(lang!.code, 'en');
  });

  test("en mode STUDIO, la langue du référentiel est choisie indépendamment", () async {
    final testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();
    final container = buildContainer(testDb);
    addTearDown(testDb.close);

    container.read(referentielStudioModeProvider.notifier).setEnabled(true);
    container.read(studioReferentielLangProvider.notifier).select('fr');

    final lang = await container.read(activeLanguageRecordProvider.future);
    expect(lang!.code, 'fr');
  });

  test("le retour en mode apprenant reprend la langue apprise", () async {
    final testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();
    final container = buildContainer(testDb);
    addTearDown(testDb.close);

    container.read(referentielStudioModeProvider.notifier).setEnabled(true);
    container.read(studioReferentielLangProvider.notifier).select('fr');
    container.read(referentielStudioModeProvider.notifier).setEnabled(false);

    final lang = await container.read(activeLanguageRecordProvider.future);
    expect(lang!.code, 'en');
  });
}
