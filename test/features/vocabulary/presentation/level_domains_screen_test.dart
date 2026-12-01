import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/bauhaus_theme.dart';
import 'package:lexiflow/src/features/settings/application/user_level_controller.dart';
import 'package:lexiflow/src/features/settings/domain/cefr_level.dart';
import 'package:lexiflow/src/features/vocabulary/presentation/level_domains_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  late AppDatabase testDb;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();
  });

  tearDown(() async {
    await testDb.close();
  });

  Widget buildTestableWidget({
    CefrLevel userLevel = CefrLevel.a1,
    Size? size,
    TextScaler textScaler = TextScaler.noScaling,
    Key? appKey,
  }) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(testDb),
        if (userLevel != CefrLevel.a1)
          userLevelProvider.overrideWith(() => _FixedLevelNotifier(userLevel)),
      ],
      child: MaterialApp(
        key: appKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('fr'),
        theme: bauhausTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: Builder(
            builder: (scopedContext) => ResponsiveScope.fromContext(
              context: scopedContext,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
        home: const LevelDomainsScreen(),
      ),
    );
  }

  testWidgets('LevelDomainsScreen renders level tabs and A1 domains',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildTestableWidget());
    await tester.pumpAndSettle();

    // Verify AppBar
    expect(find.text('DOMAINES & PROGRESSION'), findsOneWidget);

    // Verify CEFR level buttons
    expect(find.text('A1'), findsWidgets);
    expect(find.text('A2'), findsWidgets);
    expect(find.text('B1'), findsWidgets);
    expect(find.text('B2'), findsWidgets);

    // Verify category titles for level A1
    expect(find.textContaining('Basics & Greetings'), findsOneWidget);
    expect(find.textContaining('Food & Drink'), findsOneWidget);
    expect(find.textContaining('Daily Life'), findsOneWidget);

    // Verify selection of category displays words in detail pane
    await tester.tap(find.textContaining('Basics & Greetings'));
    await tester.pumpAndSettle();

    // Should display learning cards (hello, welcome...)
    expect(find.text('hello'), findsOneWidget);
    expect(find.text('bonjour'), findsOneWidget);
    expect(find.text('Autres exemples Tatoeba'), findsWidgets);
  });

  testWidgets('LevelDomainsScreen switches level to A2 on tap',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestableWidget(userLevel: CefrLevel.a2));
    await tester.pumpAndSettle();

    // Tap on tab A2
    await tester.tap(find.text('A2').first);
    await tester.pumpAndSettle();

    // Verify A2 subtitle
    expect(find.textContaining('NIVEAU A2'), findsOneWidget);
  });

  group('LevelDomainsScreen multi-breakpoint tests', () {
    testWidgets(
      'renders without overflow across all 4 reference viewports and TextScaler 1.35',
      (tester) async {
        for (final (label, size) in referenceViewports) {
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.reset);

            await tester.pumpWidget(
              buildTestableWidget(textScaler: scaler),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow on $label with $scaler',
            );
            expect(find.byKey(const ValueKey('domains-list-pane')), findsOneWidget);
          }
        }
      },
    );

    testWidgets(
      'uses AdaptiveResponsiveGrid in medium and 2-pane AdaptiveListDetail in expanded+',
      (tester) async {
        // Medium (768x1024): 2-column grid of domain cards
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(buildTestableWidget());
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('domains-medium-grid')), findsOneWidget);
        final gridCards = find.descendant(
          of: find.byKey(const ValueKey('domains-medium-grid')),
          matching: find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('domain-card-'),
          ),
        );
        expect(gridCards, findsAtLeastNWidgets(2));
        final card0 = tester.getTopLeft(gridCards.at(0));
        final card1 = tester.getTopLeft(gridCards.at(1));
        expect(card1.dy, closeTo(card0.dy, 2.0));
        expect(card1.dx, greaterThan(card0.dx));

        // Desktop (1280x800): 2-pane List-Detail
        tester.view.physicalSize = const Size(1280, 800);
        await tester.pumpWidget(
          buildTestableWidget(
            textScaler: const TextScaler.linear(1.35),
            appKey: UniqueKey(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Sélectionnez un élément pour afficher les détails.'),
          findsOneWidget,
        );
        final basicsFinder = find.byKey(
          const ValueKey('domain-card-Basics & Greetings'),
        );
        final listScrollable = find.descendant(
          of: find.byKey(const ValueKey('domains-list-pane')),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          basicsFinder,
          200,
          scrollable: listScrollable.first,
        );
        await tester.pumpAndSettle();
        await tester.tap(basicsFinder);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final listRect = tester.getRect(
          find.byKey(const ValueKey('domains-list-pane')),
        );
        final detailRect = tester.getRect(
          find.byKey(
            const ValueKey('domains-detail-pane-Basics & Greetings'),
          ),
        );
        expect(detailRect.left, greaterThan(listRect.left));
        expect(find.text('hello'), findsOneWidget);
      },
    );

    testWidgets(
      'preserves selected domain across 1-pane <-> 2-pane resize transitions',
      (tester) async {
        const appKey = ValueKey('domains-resize-app');

        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(buildTestableWidget(appKey: appKey));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('domain-card-Basics & Greetings')),
        );
        await tester.pumpAndSettle();
        expect(find.text('hello'), findsOneWidget);

        // Resize to compact 1-pane -> selected domain stays open with back button
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(buildTestableWidget(appKey: appKey));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('domains-detail-back')), findsOneWidget);
        expect(find.byKey(const ValueKey('domains-list-pane')), findsNothing);
        expect(find.text('hello'), findsOneWidget);

        // Tap back in compact -> returns to domain list
        await tester.tap(find.byKey(const ValueKey('domains-detail-back')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('domains-list-pane')), findsOneWidget);

        // Select again in compact, resize back to desktop -> 2-pane preserves selection
        await tester.tap(
          find.byKey(const ValueKey('domain-card-Basics & Greetings')),
        );
        await tester.pumpAndSettle();

        tester.view.physicalSize = const Size(1280, 800);
        await tester.pumpWidget(buildTestableWidget(appKey: appKey));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('domains-list-pane')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('domains-detail-pane-Basics & Greetings')),
          findsOneWidget,
        );
        expect(find.text('hello'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _FixedLevelNotifier extends UserLevelNotifier {
  _FixedLevelNotifier(this.level);

  final CefrLevel level;

  @override
  CefrLevel build() => level;
}
