import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/settings/domain/cefr_level.dart';
import 'package:lexiflow/src/features/settings/presentation/level_unlock_dialog.dart';
import 'package:lexiflow/src/features/vocabulary/application/category_progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  LevelProgressData fakeProgress(CefrLevel level, int total, int mastered) =>
      LevelProgressData(
        level: level,
        totalWords: total,
        targetWords: level.targetWordCount,
        categories: const [],
        totalMastered: mastered,
        totalReview: 0,
        totalLearning: 0,
        totalNew: total - mastered,
      );

  testWidgets(
    'LevelUnlockDialog and manual confirmation render without overflow across all 4 viewports + TextScaler 1.35',
    (tester) async {
      for (final (label, size) in referenceViewports) {
        for (final scaler in const [
          TextScaler.noScaling,
          TextScaler.linear(1.35),
        ]) {
          final testDb = AppDatabase(NativeDatabase.memory());
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(testDb),
                levelCategoryProgressProvider(CefrLevel.a1).overrideWith(
                  (ref) async => fakeProgress(CefrLevel.a1, 20, 4),
                ),
              ],
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                locale: const Locale('fr'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: scaler),
                  child: Builder(
                    builder: (scopedContext) => ResponsiveScope.fromContext(
                      context: scopedContext,
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
                home: Scaffold(
                  body: Builder(
                    builder: (context) => Center(
                      child: FilledButton(
                        onPressed: () =>
                            LevelUnlockDialog.show(context, CefrLevel.a2),
                        child: const Text('OPEN_UNLOCK'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('OPEN_UNLOCK'));
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'LevelUnlockDialog overflow on $label with $scaler',
          );
          expect(find.text('Niveau A2 verrouillé'), findsOneWidget);
          expect(find.text('4/14 mots maîtrisés'), findsOneWidget);

          // Ouvre le dialogue de confirmation manuelle imbriqué
          final manualBtn = find.text('Je suis certain de mon niveau');
          await tester.ensureVisible(manualBtn);
          await tester.tap(manualBtn);
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Confirm dialog overflow on $label with $scaler',
          );
          expect(find.text('Débloquer le A2 immédiatement ?'), findsOneWidget);

          // Annuler la confirmation puis fermer le dialogue principal
          final cancelBtn = find.text('Annuler');
          await tester.ensureVisible(cancelBtn);
          await tester.tap(cancelBtn);
          await tester.pumpAndSettle();

          final laterBtn = find.text('Plus tard');
          await tester.ensureVisible(laterBtn);
          await tester.tap(laterBtn);
          await tester.pumpAndSettle();

          tester.view.reset();
          await testDb.close();
        }
      }
    },
  );
}
