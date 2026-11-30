import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/features/settings/application/voice_settings_controller.dart';
import 'package:lexiflow/src/features/settings/domain/voice_settings.dart';
import 'package:lexiflow/src/features/settings/presentation/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('le changement de langue apprise demande une confirmation', (tester) async {
    final testDb = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(testDb),
        availableVoicesProvider
            .overrideWith((ref, languageCode) async => <TtsVoice>[]),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await testDb.close();
    });

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('fr'),
          home: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Langue apprise'));
    await tester.pumpAndSettle();

    expect(find.text('Changer de langue'), findsOneWidget);
    expect(find.textContaining('La progression SRS et les leçons'), findsOneWidget);

    // Confirmer sans changer de langue est désactivé.
    final confirmButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Changer de langue'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(confirmButton.onPressed, isNull);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('tts_lang'), isNull);
  });
}
