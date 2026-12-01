import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/practice_canvas/presentation/canvas_view.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  final testWord = Word(
    id: 1,
    term: 'deadline',
    translation: 'date limite',
    contextSentence: 'We have a strict deadline for this engineering project.',
    category: 'work',
    level: 'B1',
    createdAt: DateTime(2026),
  );

  Widget buildHarness({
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
        home: Scaffold(
          body: CanvasPracticeView(
            key: UniqueKey(),
            word: testWord,
          ),
        ),
      ),
    );
  }

  group('CanvasPracticeView multi-breakpoint tests', () {
    testWidgets(
      'renders without overflow across all 4 viewports and TextScaler 1.35 (including revealed state)',
      (tester) async {
        for (final (label, size) in referenceViewports) {
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            await tester.pumpWidget(
              buildHarness(tester: tester, size: size, textScaler: scaler),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Initial overflow on $label with $scaler',
            );
            expect(
              find.byKey(const ValueKey('canvas-drawing-pane')),
              findsOneWidget,
            );

            final revealBtn = find.text('RÉVÉLER');
            await tester.ensureVisible(revealBtn);
            await tester.pumpAndSettle();
            await tester.tap(revealBtn);
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Revealed overflow on $label with $scaler',
            );
            expect(find.text('À REVOIR'), findsOneWidget);
            expect(find.text('MÉMORISÉ'), findsOneWidget);
          }
        }
      },
    );

    testWidgets(
      'uses stacked layout on portrait compact/medium and horizontal split on compactHeight/expanded+',
      (tester) async {
        for (final size in const [Size(390, 844), Size(768, 1024)]) {
          await tester.pumpWidget(buildHarness(tester: tester, size: size));
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('canvas-stacked-layout')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('canvas-split-layout')),
            findsNothing,
          );
        }

        for (final size in const [Size(844, 390), Size(1280, 800)]) {
          await tester.pumpWidget(buildHarness(tester: tester, size: size));
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('canvas-split-layout')),
            findsOneWidget,
          );
          final promptTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('canvas-prompt-pane')),
          );
          final canvasTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('canvas-drawing-pane')),
          );
          expect(canvasTopLeft.dx, greaterThan(promptTopLeft.dx));
          expect(canvasTopLeft.dy, closeTo(promptTopLeft.dy, 2.0));
        }
      },
    );
  });
}
