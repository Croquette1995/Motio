import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';

void main() {
  group('WindowWidthClass', () {
    test('classifies M3 width breakpoints accurately at boundaries', () {
      expect(WindowWidthClass.fromWidth(0), WindowWidthClass.compact);
      expect(WindowWidthClass.fromWidth(390), WindowWidthClass.compact);
      expect(WindowWidthClass.fromWidth(599.9), WindowWidthClass.compact);

      expect(WindowWidthClass.fromWidth(600), WindowWidthClass.medium);
      expect(WindowWidthClass.fromWidth(768), WindowWidthClass.medium);
      expect(WindowWidthClass.fromWidth(839.9), WindowWidthClass.medium);

      expect(WindowWidthClass.fromWidth(840), WindowWidthClass.expanded);
      expect(WindowWidthClass.fromWidth(844), WindowWidthClass.expanded);
      expect(WindowWidthClass.fromWidth(1199.9), WindowWidthClass.expanded);

      expect(WindowWidthClass.fromWidth(1200), WindowWidthClass.large);
      expect(WindowWidthClass.fromWidth(1280), WindowWidthClass.large);
      expect(WindowWidthClass.fromWidth(1599.9), WindowWidthClass.large);

      expect(WindowWidthClass.fromWidth(1600), WindowWidthClass.extraLarge);
      expect(WindowWidthClass.fromWidth(1920), WindowWidthClass.extraLarge);
    });

    test('exposes convenience comparison getters', () {
      expect(WindowWidthClass.compact.isCompact, isTrue);
      expect(WindowWidthClass.compact.isAtLeastMedium, isFalse);
      expect(WindowWidthClass.medium.isAtLeastMedium, isTrue);
      expect(WindowWidthClass.medium.isAtLeastExpanded, isFalse);
      expect(WindowWidthClass.expanded.isAtLeastExpanded, isTrue);
      expect(WindowWidthClass.large.isAtLeastLarge, isTrue);
      expect(WindowWidthClass.extraLarge.isAtLeastExtraLarge, isTrue);
    });
  });

  group('WindowHeightClass', () {
    test('classifies M3 height breakpoints accurately at boundaries', () {
      expect(WindowHeightClass.fromHeight(0), WindowHeightClass.compact);
      expect(WindowHeightClass.fromHeight(390), WindowHeightClass.compact);
      expect(WindowHeightClass.fromHeight(479.9), WindowHeightClass.compact);

      expect(WindowHeightClass.fromHeight(480), WindowHeightClass.medium);
      expect(WindowHeightClass.fromHeight(800), WindowHeightClass.medium);
      expect(WindowHeightClass.fromHeight(844), WindowHeightClass.medium);
      expect(WindowHeightClass.fromHeight(899.9), WindowHeightClass.medium);

      expect(WindowHeightClass.fromHeight(900), WindowHeightClass.expanded);
      expect(WindowHeightClass.fromHeight(1024), WindowHeightClass.expanded);
    });
  });

  group('MotioLayoutMetrics', () {
    test('computes M3 margins, gutters, orientation and scale for 4 reference profiles', () {
      final mobilePortrait = MotioLayoutMetrics.fromSize(const Size(390, 844));
      expect(mobilePortrait.widthClass, WindowWidthClass.compact);
      expect(mobilePortrait.heightClass, WindowHeightClass.medium);
      expect(mobilePortrait.orientation, Orientation.portrait);
      expect(mobilePortrait.pageMargin, 16);
      expect(mobilePortrait.gutter, 12);
      expect(mobilePortrait.gridColumns, 4);
      expect(mobilePortrait.typographyScale, 1.0);

      final mobileLandscape = MotioLayoutMetrics.fromSize(const Size(844, 390));
      expect(mobileLandscape.widthClass, WindowWidthClass.expanded);
      expect(mobileLandscape.heightClass, WindowHeightClass.compact);
      expect(mobileLandscape.orientation, Orientation.landscape);
      expect(mobileLandscape.pageMargin, 32);
      expect(mobileLandscape.gutter, 24);
      expect(mobileLandscape.isCompactHeight, isTrue);
      // En hauteur compacte, l'échelle typographique reste bornée à 1.0.
      expect(mobileLandscape.typographyScale, 1.0);

      final tabletPortrait = MotioLayoutMetrics.fromSize(const Size(768, 1024));
      expect(tabletPortrait.widthClass, WindowWidthClass.medium);
      expect(tabletPortrait.heightClass, WindowHeightClass.expanded);
      expect(tabletPortrait.orientation, Orientation.portrait);
      expect(tabletPortrait.pageMargin, 24);
      expect(tabletPortrait.gutter, 16);
      expect(tabletPortrait.gridColumns, 8);
      expect(tabletPortrait.typographyScale, greaterThan(1.0));

      final desktop = MotioLayoutMetrics.fromSize(const Size(1280, 800));
      expect(desktop.widthClass, WindowWidthClass.large);
      expect(desktop.heightClass, WindowHeightClass.medium);
      expect(desktop.orientation, Orientation.landscape);
      expect(desktop.pageMargin, 32);
      expect(desktop.gutter, 24);
      expect(desktop.gridColumns, 12);
      expect(desktop.typographyScale, greaterThan(tabletPortrait.typographyScale));
    });

    test('supports equality and hashCode for InheritedWidget diffing', () {
      final a = MotioLayoutMetrics.fromSize(const Size(768, 1024));
      final b = MotioLayoutMetrics.fromSize(const Size(768, 1024));
      final c = MotioLayoutMetrics.fromSize(const Size(1280, 800));
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });

  group('ResponsiveScope & context.layout', () {
    testWidgets('provides layout metrics to descendants and updates on resize', (
      tester,
    ) async {
      MotioLayoutMetrics? captured;

      Future<void> pumpAtSize(Size size) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => ResponsiveScope.fromContext(
              context: context,
              child: child ?? const SizedBox.shrink(),
            ),
            home: Builder(
              builder: (context) {
                captured = context.layout;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
      }

      addTearDown(tester.view.reset);

      await pumpAtSize(const Size(390, 844));
      expect(captured?.widthClass, WindowWidthClass.compact);
      expect(captured?.pageMargin, 16);

      await pumpAtSize(const Size(844, 390));
      expect(captured?.widthClass, WindowWidthClass.expanded);
      expect(captured?.heightClass, WindowHeightClass.compact);

      await pumpAtSize(const Size(768, 1024));
      expect(captured?.widthClass, WindowWidthClass.medium);
      expect(captured?.pageMargin, 24);

      await pumpAtSize(const Size(1280, 800));
      expect(captured?.widthClass, WindowWidthClass.large);
      expect(captured?.pageMargin, 32);
    });
  });
}
