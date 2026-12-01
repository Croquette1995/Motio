import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/learning_engine/presentation/dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues({'user_level_onboarded': true});
  });

  Widget buildHarness({
    required WidgetTester tester,
    required AppDatabase db,
    required Size size,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
      ],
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
        home: const DashboardScreen(),
      ),
    );
  }

  group('DashboardScreen multi-breakpoint tests', () {
    testWidgets(
      'renders without overflow across all 4 reference viewports and TextScaler 1.35',
      (tester) async {
        final testDb = AppDatabase(NativeDatabase.memory());
        addTearDown(testDb.close);
        await testDb.seedInitialData();

        for (final (label, size) in referenceViewports) {
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                db: testDb,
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
            expect(find.text('NIVEAU ACTUEL'), findsOneWidget);
            expect(find.byKey(const ValueKey('dashboard-kpi-grid')), findsOneWidget);
            expect(
              find.byKey(const ValueKey('dashboard-start-session-btn')),
              findsOneWidget,
            );
          }
        }
      },
    );

    testWidgets(
      'stacks supporting pane in compact/medium and places it side-by-side in expanded+',
      (tester) async {
        final testDb = AppDatabase(NativeDatabase.memory());
        addTearDown(testDb.close);
        await testDb.seedInitialData();

        for (final size in const [Size(390, 844), Size(768, 1024)]) {
          await tester.pumpWidget(
            buildHarness(tester: tester, db: testDb, size: size),
          );
          await tester.pumpAndSettle();

          final primaryTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('dashboard-primary-pane')),
          );
          final supportingTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('dashboard-supporting-pane')),
          );
          expect(supportingTopLeft.dy, greaterThan(primaryTopLeft.dy));
        }

        for (final size in const [Size(844, 390), Size(1280, 800)]) {
          await tester.pumpWidget(
            buildHarness(tester: tester, db: testDb, size: size),
          );
          await tester.pumpAndSettle();

          final primaryTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('dashboard-primary-pane')),
          );
          final supportingTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('dashboard-supporting-pane')),
          );
          expect(supportingTopLeft.dx, greaterThan(primaryTopLeft.dx));
          expect(supportingTopLeft.dy, closeTo(primaryTopLeft.dy, 2.0));

          final ctaFinder = find.byKey(
            const ValueKey('dashboard-start-session-btn'),
          );
          if (size.height >= 480.0) {
            expect(tester.getBottomRight(ctaFinder).dy, lessThan(size.height));
          } else {
            await tester.ensureVisible(ctaFinder);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'renders 3 KPI metric tiles using AdaptiveText.metric on compact width',
      (tester) async {
        final testDb = AppDatabase(NativeDatabase.memory());
        addTearDown(testDb.close);
        await testDb.seedInitialData();

        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            db: testDb,
            size: const Size(390, 844),
            textScaler: const TextScaler.linear(1.35),
          ),
        );
        await tester.pumpAndSettle();

        final metricFinder = find.descendant(
          of: find.byKey(const ValueKey('dashboard-kpi-grid')),
          matching: find.byWidgetPredicate(
            (w) => w is AdaptiveText && w.role == AdaptiveTextRole.metric,
          ),
        );
        expect(metricFinder, findsNWidgets(3));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
