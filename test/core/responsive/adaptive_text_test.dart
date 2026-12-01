import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';

void main() {
  Widget buildHarness({
    required WidgetTester tester,
    required Size size,
    required Widget child,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return MaterialApp(
      theme: AppTheme.lightTheme,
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

  group('AdaptiveText', () {
    testWidgets('adapts fontSize to parent container width within bounds', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          tester: tester,
          size: const Size(1280, 800),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 90,
                child: AdaptiveText.metric(
                  '42',
                  key: Key('narrow'),
                  minFontSize: 16,
                  maxFontSize: 36,
                ),
              ),
              SizedBox(
                width: 320,
                child: AdaptiveText.metric(
                  '42',
                  key: Key('wide'),
                  minFontSize: 16,
                  maxFontSize: 36,
                ),
              ),
            ],
          ),
        ),
      );

      final narrowText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('narrow')),
          matching: find.byType(Text),
        ),
      );
      final wideText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('wide')),
          matching: find.byType(Text),
        ),
      );

      final narrowSize = narrowText.style!.fontSize!;
      final wideSize = wideText.style!.fontSize!;

      expect(narrowSize, inInclusiveRange(16, 36));
      expect(wideSize, inInclusiveRange(16, 36));
      expect(wideSize, greaterThan(narrowSize));
    });

    testWidgets('clamps down gracefully in tight height containers without overflow', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          tester: tester,
          size: const Size(844, 390),
          child: const SizedBox(
            width: 240,
            height: 24,
            child: AdaptiveText.headline(
              'Motio',
              minFontSize: 14,
              maxFontSize: 30,
              maxLines: 1,
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(find.byType(Text));
      expect(text.style!.fontSize!, inInclusiveRange(14, 22));
    });

    testWidgets('respects MediaQuery.textScalerOf(context) across all semantic variants', (
      tester,
    ) async {
      const scaler = TextScaler.linear(1.35);

      await tester.pumpWidget(
        buildHarness(
          tester: tester,
          size: const Size(390, 844),
          textScaler: scaler,
          child: const SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdaptiveText.metric('128'),
                AdaptiveText.headline('Tableau de bord adaptatif'),
                AdaptiveText.title('Progression hebdomadaire'),
                AdaptiveText.body(
                  'Un texte descriptif suffisamment long pour vérifier le retour à la ligne avec un facteur d’accessibilité élevé.',
                ),
                AdaptiveText.label('NIVEAU A1'),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final textWidgets = tester.widgetList<Text>(find.byType(Text));
      expect(textWidgets, hasLength(5));
      for (final widget in textWidgets) {
        expect(widget.textScaler, scaler);
      }
    });
  });

  group('ReadableMeasureBox', () {
    testWidgets('constrains line measure to 40-60 chars on wide screens', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          tester: tester,
          size: const Size(1280, 800),
          child: const ReadableMeasureBox(
            child: SizedBox(
              key: Key('measure-child'),
              width: double.infinity,
              height: 40,
            ),
          ),
        ),
      );

      final childWidth = tester.getSize(find.byKey(const Key('measure-child'))).width;
      expect(childWidth, inInclusiveRange(440, 660));
    });

    testWidgets('uses available width on compact mobile screens', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          tester: tester,
          size: const Size(390, 844),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: ReadableMeasureBox(
              child: SizedBox(
                key: Key('compact-child'),
                width: double.infinity,
                height: 40,
              ),
            ),
          ),
        ),
      );

      final childWidth = tester.getSize(find.byKey(const Key('compact-child'))).width;
      expect(childWidth, 358);
    });
  });
}
