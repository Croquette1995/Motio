import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/settings/application/level_unlock_controller.dart';
import 'package:lexiflow/src/features/settings/application/user_level_controller.dart';
import 'package:lexiflow/src/features/settings/application/voice_settings_controller.dart';
import 'package:lexiflow/src/features/settings/domain/cefr_level.dart';
import 'package:lexiflow/src/features/settings/domain/voice_settings.dart';
import 'package:lexiflow/src/features/settings/presentation/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  ProviderContainer buildContainer() {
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
    return container;
  }

  Widget buildApp(ProviderContainer container) => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), home: Scaffold(body: SettingsScreen())),
      );

  testWidgets('le hub expose les sections apprentissage, TTS, données et à propos',
      (tester) async {
    final container = buildContainer();
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp(container));
    await tester.pumpAndSettle();

    expect(find.text('APPRENTISSAGE'), findsOneWidget);
    expect(find.text('Langue apprise'), findsOneWidget);
    expect(find.textContaining('RECHOISIR VIA L\u2019ONBOARDING'), findsOneWidget);
    expect(find.text('NIVEAU CECRL ACTIF : A1'), findsOneWidget);
    expect(find.text('VOIX & LECTURE (TTS)'), findsOneWidget);
    expect(find.text('Lecture vocale des phrases'), findsOneWidget);
    expect(find.text('DONNÉES'), findsOneWidget);
    expect(find.text('Recommencer'), findsOneWidget);
    expect(find.text('À PROPOS'), findsOneWidget);
    expect(find.textContaining('version 1.0.0'), findsOneWidget);
    expect(find.textContaining('Tatoeba (CC BY 2.0 FR)'), findsOneWidget);
  });

  testWidgets('le changement de niveau supérieur confirme avant application',
      (tester) async {
    final container = buildContainer();
    await container
        .read(levelUnlockStateProvider.notifier)
        .unlockManually(CefrLevel.a2);

    await tester.pumpWidget(buildApp(container));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Niveau A2 · Élémentaire'));
    await tester.pumpAndSettle();
    expect(find.text('Passer au A2 ?'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(container.read(userLevelProvider), CefrLevel.a1);

    await tester.tap(find.text('Niveau A2 · Élémentaire'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Passer au A2'));
    await tester.pumpAndSettle();

    expect(container.read(userLevelProvider), CefrLevel.a2);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('user_cefr_level'), 'A2');
  });

  testWidgets('un niveau verrouillé ouvre le dialogue de déblocage',
      (tester) async {
    final container = buildContainer();
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp(container));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Niveau B1 · Intermédiaire'));
    await tester.pumpAndSettle();

    expect(find.text('Niveau B1 verrouillé'), findsOneWidget);
    expect(container.read(userLevelProvider), CefrLevel.a1);
  });

  testWidgets('le bouton Recommencer ouvre le dialogue de confirmation',
      (tester) async {
    final container = buildContainer();
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildApp(container));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Recommencer'));
    await tester.pumpAndSettle();

    expect(find.text('Recommencer ?'), findsOneWidget);
    expect(find.widgetWithText(CheckboxListTile, 'Réinitialiser la progression'),
        findsOneWidget);
  });

  group('SettingsScreen multi-breakpoint tests', () {
    const referenceViewports = <(String, Size)>[
      ('mobile portrait', Size(390, 844)),
      ('mobile landscape / compact height', Size(844, 390)),
      ('tablet portrait', Size(768, 1024)),
      ('desktop', Size(1280, 800)),
    ];

    Widget buildResponsiveSettings({
      required WidgetTester tester,
      required ProviderContainer container,
      required Size size,
      TextScaler textScaler = TextScaler.noScaling,
    }) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: Builder(
              builder: (scopedContext) => ResponsiveScope.fromContext(
                context: scopedContext,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
          home: const SettingsScreen(),
        ),
      );
    }

    testWidgets(
      'renders without overflow across all 4 reference viewports and TextScaler 1.35',
      (tester) async {
        for (final (label, size) in referenceViewports) {
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            final container = buildContainer();
            await tester.pumpWidget(
              buildResponsiveSettings(
                tester: tester,
                container: container,
                size: size,
                textScaler: scaler,
              ),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow on $label with $scaler',
            );
            expect(find.text('APPRENTISSAGE'), findsOneWidget);
            expect(find.text('VOIX & LECTURE (TTS)'), findsOneWidget);
            expect(find.text('DONNÉES'), findsOneWidget);
          }
        }
      },
    );

    testWidgets(
      'uses 1 column in compact/medium, 2 columns in expanded, and 3 columns on desktop',
      (tester) async {
        final learningFinder = find.byKey(
          const ValueKey('settings-group-learning'),
        );
        final ttsFinder = find.byKey(const ValueKey('settings-group-tts'));
        final systemFinder = find.byKey(
          const ValueKey('settings-group-system'),
        );

        for (final size in const [Size(390, 844), Size(768, 1024)]) {
          final container = buildContainer();
          await tester.pumpWidget(
            buildResponsiveSettings(
              tester: tester,
              container: container,
              size: size,
            ),
          );
          await tester.pumpAndSettle();

          final lTop = tester.getTopLeft(learningFinder);
          final tTop = tester.getTopLeft(ttsFinder);
          final sTop = tester.getTopLeft(systemFinder);
          expect(tTop.dy, greaterThan(lTop.dy));
          expect(sTop.dy, greaterThan(tTop.dy));
        }

        final expandedContainer = buildContainer();
        await tester.pumpWidget(
          buildResponsiveSettings(
            tester: tester,
            container: expandedContainer,
            size: const Size(844, 390),
          ),
        );
        await tester.pumpAndSettle();

        final eLearning = tester.getTopLeft(learningFinder);
        final eTts = tester.getTopLeft(ttsFinder);
        final eSystem = tester.getTopLeft(systemFinder);
        expect(eTts.dx, greaterThan(eLearning.dx));
        expect(eTts.dy, closeTo(eLearning.dy, 2.0));
        expect(eSystem.dy, greaterThan(eLearning.dy));

        final desktopContainer = buildContainer();
        await tester.pumpWidget(
          buildResponsiveSettings(
            tester: tester,
            container: desktopContainer,
            size: const Size(1280, 800),
          ),
        );
        await tester.pumpAndSettle();

        final dLearning = tester.getTopLeft(learningFinder);
        final dTts = tester.getTopLeft(ttsFinder);
        final dSystem = tester.getTopLeft(systemFinder);
        expect(dTts.dx, greaterThan(dLearning.dx));
        expect(dSystem.dx, greaterThan(dTts.dx));
        expect(dTts.dy, closeTo(dLearning.dy, 2.0));
        expect(dSystem.dy, closeTo(dLearning.dy, 2.0));
      },
    );

    testWidgets(
      'TTS sliders stack cleanly onto 2 lines on narrow screen with TextScaler 1.35',
      (tester) async {
        final container = buildContainer();
        await tester.pumpWidget(
          buildResponsiveSettings(
            tester: tester,
            container: container,
            size: const Size(390, 844),
            textScaler: const TextScaler.linear(1.35),
          ),
        );
        await tester.pumpAndSettle();

        final speedLabel = tester.getTopLeft(find.text('Vitesse'));
        final firstSlider = tester.getTopLeft(find.byType(Slider).first);
        expect(firstSlider.dy, greaterThan(speedLabel.dy));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'language change modal scrolls safely on compact height (844x390) with TextScaler 1.35',
      (tester) async {
        final container = buildContainer();
        await tester.pumpWidget(
          buildResponsiveSettings(
            tester: tester,
            container: container,
            size: const Size(844, 390),
            textScaler: const TextScaler.linear(1.35),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Langue apprise'));
        await tester.pumpAndSettle();

        expect(find.text('Changer de langue'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('Annuler'));
        await tester.tap(find.text('Annuler'));
        await tester.pumpAndSettle();
      },
    );
  });
}
