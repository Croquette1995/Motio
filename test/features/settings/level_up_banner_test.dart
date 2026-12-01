import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/features/settings/application/level_up_suggestion_controller.dart';
import 'package:lexiflow/src/features/settings/application/voice_settings_controller.dart';
import 'package:lexiflow/src/features/settings/domain/voice_settings.dart';
import 'package:lexiflow/src/features/settings/domain/cefr_level.dart';
import 'package:lexiflow/src/features/settings/presentation/level_up_banner.dart';
import 'package:lexiflow/src/features/settings/presentation/settings_screen.dart';
import 'package:lexiflow/src/features/vocabulary/application/category_progress_service.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';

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

ProviderContainer buildContainer({
  required int mastered,
  List<Override> extraOverrides = const [],
}) {
  final testDb = AppDatabase(NativeDatabase.memory());
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(testDb),
      levelCategoryProgressProvider(CefrLevel.a1).overrideWith(
            (ref) async => fakeProgress(CefrLevel.a1, 10, mastered),
          ),
      ...extraOverrides,
    ],
  );
  addTearDown(() async {
    container.dispose();
    await testDb.close();
  });
  return container;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('la bannière apparaît quand les critères de maîtrise sont remplis', (
    tester,
  ) async {
    final container = buildContainer(mastered: 8);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), home: Scaffold(body: LevelUpBanner())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('maîtrises 80 % du niveau A1'), findsOneWidget);
    expect(find.text('PASSER AU A2'), findsOneWidget);
    expect(find.text('PLUS TARD'), findsOneWidget);
  });

  testWidgets('la bannière reste absente sous le seuil de maîtrise', (tester) async {
    final container = buildContainer(mastered: 2);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), home: Scaffold(body: LevelUpBanner())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PLUS TARD'), findsNothing);
  });

  testWidgets('refuser replie la bannière', (tester) async {
    final container = buildContainer(mastered: 8);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), home: Scaffold(body: LevelUpBanner())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('PLUS TARD'));
    await tester.pumpAndSettle();

    expect(find.text('PASSER AU A2'), findsNothing);
    expect(find.text('PLUS TARD'), findsNothing);
  });

  testWidgets('le refus ne bloque pas le réaffichage manuel depuis les Paramètres', (tester) async {
    final container = buildContainer(
      mastered: 8,
      extraOverrides: [
        availableVoicesProvider
            .overrideWith((ref, languageCode) async => <TtsVoice>[]),
      ],
    );

    await container.read(levelUpSuggestionStateProvider.future);
    await container.read(levelUpSuggestionStateProvider.notifier).decline();

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), home: Scaffold(body: SettingsScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MONTÉE EN NIVEAU'), findsOneWidget);
    expect(find.text('PASSER AU A2'), findsOneWidget);
  });

  testWidgets('accepter passe au niveau suivant et replie la bannière', (tester) async {
    final container = buildContainer(mastered: 8);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), home: Scaffold(body: LevelUpBanner())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('PASSER AU A2'));
    await tester.pumpAndSettle();

    expect(find.text('PASSER AU A2'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('user_cefr_level'), 'A2');
  });

  testWidgets(
    'LevelUpBanner adapte ses boutons (pile sur étroit, ligne sur large) sans overflow sur les 4 gabarits + TextScaler 1.35',
    (tester) async {
      const viewports = <(String, Size)>[
        ('mobile portrait', Size(390, 844)),
        ('mobile landscape / compact height', Size(844, 390)),
        ('tablet portrait', Size(768, 1024)),
        ('desktop', Size(1280, 800)),
      ];

      for (final (label, size) in viewports) {
        for (final scaler in const [
          TextScaler.noScaling,
          TextScaler.linear(1.35),
        ]) {
          final container = buildContainer(mastered: 8);
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale('fr'),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: scaler),
                  child: Builder(
                    builder: (scopedContext) => ResponsiveScope.fromContext(
                      context: scopedContext,
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
                home: const Scaffold(
                  body: SingleChildScrollView(
                    child: AdaptivePageContainer(child: LevelUpBanner()),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'LevelUpBanner overflow on $label with $scaler',
          );

          final acceptPos = tester.getTopLeft(find.byType(FilledButton));
          final laterPos = tester.getTopLeft(find.byType(OutlinedButton));
          if (size.width < 600) {
            expect(laterPos.dy, greaterThan(acceptPos.dy));
          } else {
            expect(laterPos.dx, greaterThan(acceptPos.dx));
            expect(laterPos.dy, equals(acceptPos.dy));
          }

          tester.view.reset();
        }
      }
    },
  );
}
