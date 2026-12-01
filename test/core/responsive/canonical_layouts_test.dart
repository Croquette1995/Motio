import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  Widget buildLocalizedHarness({
    required WidgetTester tester,
    required Size size,
    required Widget child,
    Locale locale = const Locale('fr'),
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return MaterialApp(
      theme: AppTheme.lightTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: Builder(
          builder: (scopedContext) => ResponsiveScope.fromContext(
            context: scopedContext,
            child: inner ?? const SizedBox.shrink(),
          ),
        ),
      ),
      home: Scaffold(body: child),
    );
  }

  group('AdaptivePageContainer', () {
    testWidgets('applies M3 margins and maxWidth centering on desktop', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildLocalizedHarness(
          tester: tester,
          size: const Size(1440, 900),
          child: const AdaptivePageContainer(
            child: SizedBox(
              key: Key('page-content'),
              height: 100,
            ),
          ),
        ),
      );

      final contentSize = tester.getSize(find.byKey(const Key('page-content')));
      // Large width (1440) -> maxContentWidth = 1200, centred.
      expect(contentSize.width, 1200);
    });

    testWidgets('applies 16dp horizontal margins on compact width', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildLocalizedHarness(
          tester: tester,
          size: const Size(390, 844),
          child: const AdaptivePageContainer(
            child: SizedBox(
              key: Key('compact-content'),
              height: 100,
            ),
          ),
        ),
      );

      final contentSize = tester.getSize(find.byKey(const Key('compact-content')));
      expect(contentSize.width, 390 - 32);
    });
  });

  group('AdaptiveListDetail', () {
    testWidgets('renders single pane in compact and medium', (tester) async {
      for (final size in const [Size(390, 844), Size(768, 1024)]) {
        await tester.pumpWidget(
          buildLocalizedHarness(
            tester: tester,
            size: size,
            child: const AdaptiveListDetail(
              listPane: Text('LIST_PANE'),
              detailPane: null,
            ),
          ),
        );

        expect(find.text('LIST_PANE'), findsOneWidget);
        expect(
          find.text('Sélectionnez un élément pour afficher les détails.'),
          findsNothing,
        );

        await tester.pumpWidget(
          buildLocalizedHarness(
            tester: tester,
            size: size,
            child: const AdaptiveListDetail(
              listPane: Text('LIST_PANE'),
              detailPane: Text('DETAIL_PANE'),
            ),
          ),
        );

        expect(find.text('LIST_PANE'), findsNothing);
        expect(find.text('DETAIL_PANE'), findsOneWidget);
      }
    });

    testWidgets('renders dual panes with localized placeholder in expanded+ (FR & EN)', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildLocalizedHarness(
          tester: tester,
          size: const Size(1280, 800),
          locale: const Locale('fr'),
          child: const AdaptiveListDetail(
            listPane: Text('LIST_PANE'),
            detailPane: null,
          ),
        ),
      );

      expect(find.text('LIST_PANE'), findsOneWidget);
      expect(
        find.text('Sélectionnez un élément pour afficher les détails.'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        buildLocalizedHarness(
          tester: tester,
          size: const Size(844, 390),
          locale: const Locale('en'),
          child: const AdaptiveListDetail(
            listPane: Text('LIST_PANE'),
            detailPane: null,
          ),
        ),
      );

      expect(find.text('LIST_PANE'), findsOneWidget);
      expect(
        find.text('Select an item to view its details.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('AdaptiveSupportingPane', () {
    testWidgets('stacks vertically in compact/medium and side-by-side in expanded+', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildLocalizedHarness(
          tester: tester,
          size: const Size(390, 844),
          child: const AdaptiveSupportingPane(
            primaryPane: Text('PRIMARY', key: Key('primary')),
            supportingPane: Text('SUPPORT', key: Key('support')),
          ),
        ),
      );

      final compactPrimary = tester.getTopLeft(find.byKey(const Key('primary')));
      final compactSupport = tester.getTopLeft(find.byKey(const Key('support')));
      expect(compactSupport.dy, greaterThan(compactPrimary.dy));

      await tester.pumpWidget(
        buildLocalizedHarness(
          tester: tester,
          size: const Size(1280, 800),
          child: const AdaptiveSupportingPane(
            primaryPane: Text('PRIMARY', key: Key('primary')),
            supportingPane: Text('SUPPORT', key: Key('support')),
          ),
        ),
      );

      final widePrimary = tester.getTopLeft(find.byKey(const Key('primary')));
      final wideSupport = tester.getTopLeft(find.byKey(const Key('support')));
      expect(wideSupport.dx, greaterThan(widePrimary.dx));
    });
  });

  group('AdaptiveResponsiveGrid', () {
    testWidgets('adapts columns dynamically and avoids overflow across all 4 viewports + TextScaler 1.35', (
      tester,
    ) async {
      for (final (label, size) in referenceViewports) {
        for (final scaler in const [
          TextScaler.noScaling,
          TextScaler.linear(1.35),
        ]) {
          await tester.pumpWidget(
            buildLocalizedHarness(
              tester: tester,
              size: size,
              textScaler: scaler,
              child: SingleChildScrollView(
                child: AdaptivePageContainer(
                  child: AdaptiveResponsiveGrid(
                    minItemWidth: 220,
                    children: List.generate(
                      4,
                      (i) => Container(
                        key: Key('card-$i'),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black, width: 1.5),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AdaptiveText.metric('${(i + 1) * 24}'),
                            const SizedBox(height: 6),
                            AdaptiveText.body(
                              'Carte adaptative $i avec un texte pouvant passer sur plusieurs lignes.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );

          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow detected on $label with $scaler',
          );
        }
      }

      // Vérifie que la grille desktop (1280) place plusieurs cartes sur la même ligne.
      final card0 = tester.getTopLeft(find.byKey(const Key('card-0')));
      final card1 = tester.getTopLeft(find.byKey(const Key('card-1')));
      expect(card1.dx, greaterThan(card0.dx));
      expect(card1.dy, equals(card0.dy));
    });
  });

  group('showAdaptiveBauhausModal', () {
    testWidgets('uses BottomSheet on compact and Dialog on medium+ across all 4 viewports + TextScaler 1.35', (
      tester,
    ) async {
      for (final (label, size) in referenceViewports) {
        for (final scaler in const [
          TextScaler.noScaling,
          TextScaler.linear(1.35),
        ]) {
          await tester.pumpWidget(
            buildLocalizedHarness(
              tester: tester,
              size: size,
              textScaler: scaler,
              child: Builder(
                builder: (context) => Center(
                  child: FilledButton(
                    onPressed: () => showAdaptiveBauhausModal<void>(
                      context: context,
                      title: 'Modale Bauhaus',
                      builder: (_) => const Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AdaptiveText.body(
                            'Contenu adaptatif vérifié sur les 4 gabarits et avec un grand facteur de texte.',
                          ),
                        ],
                      ),
                    ),
                    child: const Text('OPEN'),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('OPEN'));
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Modal overflow on $label with $scaler',
          );
          expect(find.text('Modale Bauhaus'), findsOneWidget);

          if (size.width < MotioBreakpoints.widthMedium) {
            expect(find.byType(BottomSheet), findsOneWidget);
            expect(find.byType(Dialog), findsNothing);
          } else {
            expect(find.byType(Dialog), findsOneWidget);
            expect(find.byType(BottomSheet), findsNothing);
          }

          await tester.tap(find.byIcon(Icons.close));
          await tester.pumpAndSettle();
        }
      }
    });
  });
}
