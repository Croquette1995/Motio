import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/onboarding/presentation/onboarding_screen.dart';
import 'package:lexiflow/src/features/onboarding/presentation/placement_quiz_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group("PlacementQuizCard (intégré à l'onboarding)", () {
    Future<void> openQuiz(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(800, 2400);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(localizationsDelegates: AppLocalizations.localizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, locale: const Locale('fr'), home: OnboardingScreen())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('JE NE SAIS PAS'));
      await tester.pumpAndSettle();
    }

    testWidgets(
        "le bloc A1 est présenté en premier, mots les plus courants d'abord",
        (tester) async {
      await openQuiz(tester);

      expect(find.text('TEST DE POSITIONNEMENT'), findsOneWidget);
      expect(find.text('Niveau A1 · mot 1/10'), findsOneWidget);
      expect(find.text('hello'), findsOneWidget);
    });

    testWidgets(
        "le quiz s'arrête après un niveau non reconnu et recommande le dernier niveau maîtrisé",
        (tester) async {
      await openQuiz(tester);

      for (var i = 0; i < 10; i++) {
        await tester.tap(find.text('JE CONNAIS'));
        await tester.pump();
      }
      expect(find.text('Niveau A2 · mot 1/10'), findsOneWidget);

      for (var i = 0; i < 10; i++) {
        await tester.tap(find.text('JE NE CONNAIS PAS'));
        await tester.pump();
      }

      expect(find.text('NIVEAU RECOMMANDÉ'), findsOneWidget);
      expect(find.text('A1'), findsOneWidget);
    });

    testWidgets(
        "UTILISER CE NIVEAU pré-sélectionne le niveau recommandé dans l'onboarding",
        (tester) async {
      await openQuiz(tester);

      for (var i = 0; i < 10; i++) {
        await tester.tap(find.text('JE CONNAIS'));
        await tester.pump();
      }
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.text('JE CONNAIS'));
        await tester.pump();
      }
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.text('JE NE CONNAIS PAS'));
        await tester.pump();
      }
      expect(find.text('NIVEAU RECOMMANDÉ'), findsOneWidget);
      expect(find.text('A2'), findsOneWidget);

      await tester.tap(find.text('CHOISIR UN AUTRE NIVEAU'));
      await tester.pumpAndSettle();

      expect(find.text('TEST DE POSITIONNEMENT'), findsNothing);
      expect(find.textContaining('niveau recommandé : A2'), findsOneWidget);
      expect(
        find.textContaining('Langue apprise : Anglais · niveau A2'),
        findsOneWidget,
      );
    });
  });

  group('PlacementQuizCard multi-breakpoint tests', () {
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
          home: OnboardingScreen(key: UniqueKey()),
        ),
      );
    }

    testWidgets(
      'renders question and recommendation states without overflow across all 4 viewports + TextScaler 1.35',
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
            await tester.pumpAndSettle();

            await tester.ensureVisible(find.text('JE NE SAIS PAS'));
            await tester.tap(find.text('JE NE SAIS PAS'));
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Quiz question overflow on $label with $scaler',
            );
            expect(find.text('TEST DE POSITIONNEMENT'), findsOneWidget);

            for (var i = 0; i < 10; i++) {
              await tester.ensureVisible(find.text('JE NE CONNAIS PAS'));
              await tester.tap(find.text('JE NE CONNAIS PAS'));
              await tester.pump();
            }

            expect(
              tester.takeException(),
              isNull,
              reason: 'Quiz recommendation overflow on $label with $scaler',
            );
            expect(find.text('NIVEAU RECOMMANDÉ'), findsOneWidget);
          }
        }
      },
    );

    testWidgets(
      'in expanded+ keeps language column on left and updates quiz when language changes',
      (tester) async {
        await tester.pumpWidget(
          buildResponsiveHarness(
            tester: tester,
            size: const Size(1280, 800),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('JE NE SAIS PAS'));
        await tester.pumpAndSettle();

        final langTopLeft = tester.getTopLeft(
          find.byKey(const ValueKey('onboarding-language-column')),
        );
        final quizTopLeft = tester.getTopLeft(find.byType(PlacementQuizCard));
        expect(quizTopLeft.dx, greaterThan(langTopLeft.dx));
        expect(find.text('hello'), findsOneWidget);

        await tester.tap(find.text('Français'));
        await tester.pumpAndSettle();

        expect(find.text('bonjour'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
