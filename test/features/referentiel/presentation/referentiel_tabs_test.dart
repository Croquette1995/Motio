import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/app.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';

void main() {
  testWidgets(
    "langue sans paradigmes verbaux ni déclinaisons : onglets masqués et état vide utile",
    (tester) async {
      final testDb = AppDatabase(NativeDatabase.memory());
      await testDb.seedInitialData();
      await testDb
          .into(testDb.languagesTable)
          .insert(
            LanguagesTableCompanion.insert(
              code: 'ja',
              nameL10nJson: '{"fr":"Japonais"}',
              grammarProfileJson:
                  '{"has_verb_groups":false,"has_declensions":false,"paradigms":[]}',
            ),
          );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(testDb)],
          child: const LexiFlowApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('RÉFÉRENTIEL'));
      await tester.pumpAndSettle();

      // Mode STUDIO puis sélection de la langue 'ja'.
      await tester.tap(find.text('APPRENANT'));
      await tester.pumpAndSettle();
      final jaChip = find.textContaining('Japonais');
      await tester.ensureVisible(jaChip);
      await tester.pumpAndSettle();
      await tester.tap(jaChip, warnIfMissed: false);
      await tester.pumpAndSettle();

      // Aucun paradigme verbal -> pas d'onglet CONJUGAISONS.
      expect(find.text('CONJUGAISONS'), findsNothing);
      // has_declensions == false -> pas d'onglet DÉCLINAISONS.
      expect(find.text('DÉCLINAISONS'), findsNothing);
      expect(find.text('LEÇONS'), findsOneWidget);

      // État vide studio : message clair + point d'entrée studio (import).
      expect(
        find.text(
          'Aucune leçon pour cette langue. Importe un bundle JSON ou crée une leçon.',
        ),
        findsOneWidget,
      );
      expect(find.text('OUVRIR LE STUDIO'), findsOneWidget);

      await testDb.close();
    },
  );

  testWidgets(
    "côté apprenant, une langue apprise sans leçons publiées affiche un état vide avec point d'entrée studio",
    (tester) async {
      final testDb = AppDatabase(NativeDatabase.memory());
      await testDb.seedInitialData();
      final en = await (testDb.select(
        testDb.languagesTable,
      )..where((t) => t.code.equals('en'))).getSingle();
      await (testDb.delete(
        testDb.grammarLessonsTable,
      )..where((t) => t.langId.equals(en.id))).go();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(testDb)],
          child: const LexiFlowApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('RÉFÉRENTIEL'));
      await tester.pumpAndSettle();

      // Langue apprise 'en' : conjugaisons visibles (paradigmes), déclinaisons non.
      expect(find.text('CONJUGAISONS'), findsOneWidget);
      expect(find.text('DÉCLINAISONS'), findsNothing);

      // État vide apprenant : message + entrée studio.
      expect(
        find.text('Aucune leçon publiée en Anglais pour le moment.'),
        findsOneWidget,
      );
      expect(find.text('OUVRIR LE STUDIO'), findsOneWidget);

      await testDb.close();
    },
  );
}
