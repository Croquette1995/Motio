import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/app.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/core/widgets/bauhaus_dock_shell.dart';

void main() {
  testWidgets('Dock displays 4 tabs, navigates to Référentiel, and toggles Déclinaisons in STUDIO', (tester) async {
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

    expect(find.byType(MainShellScreen), findsOneWidget);
    expect(find.text('ACCUEIL'), findsOneWidget);
    expect(find.text('VOCABULAIRE'), findsOneWidget);
    expect(find.text('RÉFÉRENTIEL'), findsOneWidget);
    expect(find.text('DOMAINES'), findsOneWidget);

    // Tap Référentiel dock tab
    await tester.tap(find.text('RÉFÉRENTIEL'));
    await tester.pumpAndSettle();

    // Côté apprenant : langue apprise imposée ('en' par défaut),
    // pas de sélecteur de langue indépendant.
    expect(find.textContaining('Langue apprise'), findsOneWidget);
    expect(find.text('DE · Allemand'), findsNothing);

    // Langue apprise 'en' : pas de déclinaisons
    expect(find.text('LEÇONS'), findsOneWidget);
    expect(find.text('CONJUGAISONS'), findsOneWidget);
    expect(find.text('DÉCLINAISONS'), findsNothing);

    // Leçon anglaise de la langue apprise
    expect(find.textContaining('présent simple'), findsOneWidget);

    // En mode STUDIO, le choix de langue reste disponible
    await tester.tap(find.text('APPRENANT'));
    await tester.pumpAndSettle();
    expect(find.text('DE · Allemand'), findsOneWidget);

    // Switch to 'de' -> DÉCLINAISONS appears
    await tester.tap(find.text('DE · Allemand'));
    await tester.pumpAndSettle();
    expect(find.text('DÉCLINAISONS'), findsOneWidget);

    // Leçon allemande listée dans la langue STUDIO choisie
    expect(find.textContaining('Nominatif et Accusatif'), findsOneWidget);

    await testDb.close();
  });
}
