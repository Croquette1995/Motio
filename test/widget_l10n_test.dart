import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:lexiflow/src/app.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/features/settings/application/interface_language_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Interface language toggles FR to EN', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'user_level_onboarded': true});
    final testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(testDb),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LexiFlowApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('NIVEAU ACTUEL'), findsOneWidget);

    await container
        .read(interfaceLanguageProvider.notifier)
        .setLanguage('en');
    await tester.pumpAndSettle();

    expect(find.text('CURRENT LEVEL'), findsOneWidget);
    expect(find.text('NIVEAU ACTUEL'), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('interface_language'), 'en');

    await testDb.close();
  });

  testWidgets('Interface language persisted as EN restores on startup',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'user_level_onboarded': true,
      'interface_language': 'en',
    });
    final testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: const LexiFlowApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('CURRENT LEVEL'), findsOneWidget);

    await testDb.close();
  });
}
