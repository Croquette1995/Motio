import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/native.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/onboarding/presentation/onboarding_screen.dart';
import 'package:lexiflow/src/features/settings/application/user_level_controller.dart';
import 'package:lexiflow/src/features/vocabulary/data/tatoeba_service.dart';
import 'package:lexiflow/src/features/vocabulary/domain/tatoeba_sentence.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';

class _TatoebaOfflineStub extends TatoebaService {
  @override
  Future<List<TatoebaSentence>> searchSentences({
    required String from,
    required String to,
    String query = '',
    bool random = true,
    int pageSize = 5,
    int wordCountMin = 3,
    int wordCountMax = 12,
  }) async =>
      [];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  GoRouter testRouter(ProviderContainer container) => GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const OnboardingScreen(),
          ),
          GoRoute(
            path: '/home',
            builder: (_, __) =>
                const Scaffold(body: Center(child: Text('dashboard'))),
          ),
        ],
        redirect: (context, state) {
          final onboarded =
              container.read(isLevelOnboardedProvider).valueOrNull;
          if (onboarded == true && state.matchedLocation == '/') {
            return '/home';
          }
          return null;
        },
      );

  group('OnboardingScreen Tests', () {
    void useTallViewport(WidgetTester tester) {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.reset);
    }
    testWidgets('shows language choice, level choice and A1 preselected', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), home: OnboardingScreen())),
      );

      expect(find.text('Bienvenue dans Motio'), findsOneWidget);
      expect(find.text('Anglais'), findsOneWidget);
      expect(find.text('Français'), findsOneWidget);
      expect(find.text('Allemand'), findsOneWidget);
      expect(find.text('Roumain'), findsOneWidget);
      expect(find.text('Niveau A1 · Débutant'), findsOneWidget);
      expect(find.text('Niveau B2 · Avancé'), findsOneWidget);
      expect(
        find.textContaining('Langue apprise : Anglais · niveau A1'),
        findsOneWidget,
      );
    });

    testWidgets('summary updates when level selection changes', (
      tester,
    ) async {
      useTallViewport(tester);
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), home: OnboardingScreen())),
      );

      await tester.tap(find.text('Niveau B2 · Avancé'));
      await tester.pump();

      expect(
        find.textContaining('Langue apprise : Anglais · niveau B2'),
        findsOneWidget,
      );
    });

    testWidgets('COMMENCER persists language and level then leaves', (
      tester,
    ) async {
      useTallViewport(tester);
      final testDb = AppDatabase(NativeDatabase.memory());
      addTearDown(testDb.close);
      await testDb.seedInitialData();
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
          tatoebaServiceProvider.overrideWithValue(_TatoebaOfflineStub()),
        ],
      );
      addTearDown(container.dispose);
      final router = testRouter(container);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Niveau A2 · Élémentaire'));
      await tester.pump();
      await tester.tap(find.text('COMMENCER'));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('user_cefr_level'), equals('A2'));
      expect(prefs.getBool('user_level_onboarded'), isTrue);
      expect(prefs.getString('tts_lang'), equals('en'));
      expect(find.text('Bienvenue dans Motio'), findsNothing);
      expect(find.text('dashboard'), findsOneWidget);
    });

    testWidgets('choisir Français à l\'onboarding persiste les clés scopées par langue (Issue 74)', (
      tester,
    ) async {
      useTallViewport(tester);
      final testDb = AppDatabase(NativeDatabase.memory());
      addTearDown(testDb.close);
      await testDb.seedInitialData();
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
          tatoebaServiceProvider.overrideWithValue(_TatoebaOfflineStub()),
        ],
      );
      addTearDown(container.dispose);
      final router = testRouter(container);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Français'));
      await tester.pump();

      expect(
        find.textContaining('Langue apprise : Français · niveau A1'),
        findsOneWidget,
      );

      await tester.tap(find.text('COMMENCER'));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('user_cefr_level_fr'), equals('A1'));
      expect(prefs.getBool('user_level_onboarded_fr'), isTrue);
      expect(prefs.getString('user_cefr_level'), isNull);
      expect(prefs.getString('tts_lang'), equals('fr'));
      expect(find.text('dashboard'), findsOneWidget);
    });

    testWidgets('le test de positionnement sert le corpus de la langue choisie (Issue 74)', (
      tester,
    ) async {
      useTallViewport(tester);
      final testDb = AppDatabase(NativeDatabase.memory());
      addTearDown(testDb.close);
      await testDb.seedInitialData();
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
          tatoebaServiceProvider.overrideWithValue(_TatoebaOfflineStub()),
        ],
      );
      addTearDown(container.dispose);
      final router = testRouter(container);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Français'));
      await tester.pump();
      await tester.tap(find.text('JE NE SAIS PAS'));
      await tester.pumpAndSettle();

      expect(find.text('TEST DE POSITIONNEMENT'), findsOneWidget);
      expect(find.text('bonjour'), findsOneWidget);
    });

    testWidgets('JE NE SAIS PAS opens the placement quiz; PASSER completes with A1', (
      tester,
    ) async {
      useTallViewport(tester);
      final testDb = AppDatabase(NativeDatabase.memory());
      addTearDown(testDb.close);
      await testDb.seedInitialData();
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
          tatoebaServiceProvider.overrideWithValue(_TatoebaOfflineStub()),
        ],
      );
      addTearDown(container.dispose);
      final router = testRouter(container);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('JE NE SAIS PAS'));
      await tester.pumpAndSettle();

      expect(find.text('TEST DE POSITIONNEMENT'), findsOneWidget);
      expect(find.text('hello'), findsOneWidget);

      await tester.tap(find.text('PASSER'));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('user_cefr_level'), equals('A1'));
      expect(prefs.getBool('user_level_onboarded'), isTrue);
      expect(find.text('Bienvenue dans Motio'), findsNothing);
      expect(find.text('dashboard'), findsOneWidget);
    });
  });

  group('OnboardingScreen multi-breakpoint tests', () {
    const referenceViewports = <(String, Size)>[
      ('mobile portrait', Size(390, 844)),
      ('mobile landscape / compact height', Size(844, 390)),
      ('tablet portrait', Size(768, 1024)),
      ('desktop', Size(1280, 800)),
    ];

    Widget buildResponsiveHarness({
      required WidgetTester tester,
      required Size size,
      TextScaler textScaler = TextScaler.noScaling,
    }) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      return ProviderScope(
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
          home: const OnboardingScreen(),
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
            await tester.pumpWidget(
              buildResponsiveHarness(
                tester: tester,
                size: size,
                textScaler: scaler,
              ),
            );
            await tester.pump();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow on $label with $scaler',
            );
            expect(find.text('Bienvenue dans Motio'), findsOneWidget);
            expect(find.text('LANGUE APPRISE'), findsOneWidget);
            expect(find.text('NIVEAU DE DÉPART'), findsOneWidget);
          }
        }
      },
    );

    testWidgets(
      'stacks vertically in compact/medium and splits into 2 columns in expanded+',
      (tester) async {
        for (final size in const [Size(390, 844), Size(768, 1024)]) {
          await tester.pumpWidget(
            buildResponsiveHarness(tester: tester, size: size),
          );
          await tester.pump();

          final langTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('onboarding-language-column')),
          );
          final levelTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('onboarding-level-column')),
          );
          expect(levelTopLeft.dy, greaterThan(langTopLeft.dy));
        }

        for (final size in const [Size(844, 390), Size(1280, 800)]) {
          await tester.pumpWidget(
            buildResponsiveHarness(tester: tester, size: size),
          );
          await tester.pump();

          final langTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('onboarding-language-column')),
          );
          final levelTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('onboarding-level-column')),
          );
          expect(levelTopLeft.dx, greaterThan(langTopLeft.dx));
          expect(levelTopLeft.dy, closeTo(langTopLeft.dy, 2.0));
        }
      },
    );

    testWidgets(
      'action buttons stack on compact width with TextScaler 1.35 and align side-by-side on desktop',
      (tester) async {
        await tester.pumpWidget(
          buildResponsiveHarness(
            tester: tester,
            size: const Size(390, 844),
            textScaler: const TextScaler.linear(1.35),
          ),
        );
        await tester.pump();

        final compactQuiz = tester.getTopLeft(
          find.widgetWithText(OutlinedButton, 'JE NE SAIS PAS'),
        );
        final compactStart = tester.getTopLeft(
          find.widgetWithText(FilledButton, 'COMMENCER'),
        );
        expect(compactStart.dy, greaterThan(compactQuiz.dy));
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          buildResponsiveHarness(
            tester: tester,
            size: const Size(1280, 800),
          ),
        );
        await tester.pump();

        final desktopQuiz = tester.getCenter(
          find.widgetWithText(OutlinedButton, 'JE NE SAIS PAS'),
        );
        final desktopStart = tester.getCenter(
          find.widgetWithText(FilledButton, 'COMMENCER'),
        );
        expect(desktopStart.dx, greaterThan(desktopQuiz.dx));
        expect(desktopStart.dy, closeTo(desktopQuiz.dy, 2.0));
      },
    );
  });
}
