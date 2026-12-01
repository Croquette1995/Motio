import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/app.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/core/widgets/bauhaus_dock_shell.dart';

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  Widget buildShellTestApp({
    required WidgetTester tester,
    required Size size,
    TextScaler textScaler = TextScaler.noScaling,
    Locale locale = const Locale('fr'),
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainShellScreen(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, __) => const Scaffold(
                    body: Center(child: Text('BRANCH_HOME')),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/vocabulary',
                  builder: (_, __) => const Scaffold(
                    body: Center(child: Text('BRANCH_VOCABULARY')),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/referentiel',
                  builder: (_, __) => const Scaffold(
                    body: Center(child: Text('BRANCH_REFERENTIEL')),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/domains',
                  builder: (_, __) => const Scaffold(
                    body: Center(child: Text('BRANCH_DOMAINS')),
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/enrichment',
          builder: (context, _) => Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('ROUTE_ENRICHMENT')),
          ),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, _) => Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('ROUTE_SETTINGS')),
          ),
        ),
      ],
    );

    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: Builder(
          builder: (scopedContext) => ResponsiveScope.fromContext(
            context: scopedContext,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'Dock displays 4 tabs, navigates to Référentiel, and toggles Déclinaisons in STUDIO',
    (tester) async {
      final testDb = AppDatabase(NativeDatabase.memory());
      await testDb.seedInitialData();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(testDb),
          ],
          child: const LexiFlowApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MainShellScreen), findsOneWidget);
      expect(find.text('ACCUEIL'), findsOneWidget);
      expect(find.text('VOCABULAIRE'), findsOneWidget);
      expect(find.text('RÉFÉRENTIEL'), findsOneWidget);
      expect(find.text('DOMAINES'), findsOneWidget);

      // Tap Référentiel tab on compact rail (800x600 default test surface)
      await tester.tap(find.text('RÉFÉRENTIEL'));
      await tester.pumpAndSettle();

      // Côté apprenant : langue apprise imposée ('en' par défaut),
      // pas de sélecteur de langue indépendant.
      expect(find.textContaining('Langue apprise'), findsOneWidget);
      expect(find.text('DE · Allemand'), findsNothing);

      // Langue apprise 'en' : pas de déclinaisons
      expect(find.text('LEÇONS'), findsOneWidget);
      expect(find.text('CONJUGAISONS'), findsOneWidget);
      expect(find.text('DÉCLINAISONS'), findsNothing);

      // Leçon anglaise de la langue apprise
      expect(find.textContaining('présent simple'), findsOneWidget);

      // En mode STUDIO, le choix de langue reste disponible
      await tester.tap(find.text('APPRENANT'));
      await tester.pumpAndSettle();
      expect(find.text('DE · Allemand'), findsOneWidget);

      // Switch to 'de' -> DÉCLINAISONS appears
      await tester.tap(find.text('DE · Allemand'));
      await tester.pumpAndSettle();
      expect(find.text('DÉCLINAISONS'), findsOneWidget);

      // Leçon allemande listée dans la langue STUDIO choisie
      expect(find.textContaining('Nominatif et Accusatif'), findsOneWidget);

      await testDb.close();
    },
  );

  testWidgets(
    'MainShellScreen adapts across all 4 reference viewports and TextScaler 1.35 without overflow',
    (tester) async {
      for (final (label, size) in referenceViewports) {
        for (final scaler in const [
          TextScaler.noScaling,
          TextScaler.linear(1.35),
        ]) {
          await tester.pumpWidget(
            buildShellTestApp(
              tester: tester,
              size: size,
              textScaler: scaler,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Shell overflow on $label with $scaler',
          );
          expect(find.text('BRANCH_HOME'), findsOneWidget);

          if (size.width < MotioBreakpoints.widthMedium &&
              size.height >= MotioBreakpoints.heightMedium) {
            expect(find.byKey(const ValueKey('shell-bottom-dock')), findsOneWidget);
            expect(find.byKey(const ValueKey('shell-compact-rail')), findsNothing);
            expect(find.byKey(const ValueKey('shell-expanded-rail')), findsNothing);
          } else if (size.width >= MotioBreakpoints.widthLarge &&
              size.height >= MotioBreakpoints.heightMedium) {
            expect(find.byKey(const ValueKey('shell-expanded-rail')), findsOneWidget);
            expect(find.byKey(const ValueKey('shell-compact-rail')), findsNothing);
            expect(find.byKey(const ValueKey('shell-bottom-dock')), findsNothing);
            expect(find.text('Motio'), findsOneWidget);
            expect(find.text('Enrichir'), findsOneWidget);
            expect(find.text('Paramètres'), findsOneWidget);
          } else {
            expect(find.byKey(const ValueKey('shell-compact-rail')), findsOneWidget);
            expect(find.byKey(const ValueKey('shell-bottom-dock')), findsNothing);
            expect(find.byKey(const ValueKey('shell-expanded-rail')), findsNothing);
          }

          // Navigation entre onglets via icônes / libellés
          await tester.tap(find.byIcon(Icons.menu_book_outlined));
          await tester.pumpAndSettle();
          expect(find.text('BRANCH_REFERENTIEL'), findsOneWidget);
          expect(
            tester.takeException(),
            isNull,
            reason: 'Tab navigation overflow on $label with $scaler',
          );

          // Accès aux utilitaires Enrichir et Paramètres depuis le rail
          if (find.byKey(const ValueKey('shell-utility-enrich')).evaluate().isNotEmpty) {
            await tester.tap(find.byKey(const ValueKey('shell-utility-enrich')));
            await tester.pumpAndSettle();
            expect(find.text('ROUTE_ENRICHMENT'), findsOneWidget);

            await tester.tap(find.byType(BackButton));
            await tester.pumpAndSettle();

            await tester.tap(find.byKey(const ValueKey('shell-utility-settings')));
            await tester.pumpAndSettle();
            expect(find.text('ROUTE_SETTINGS'), findsOneWidget);
          }
        }
      }
    },
  );
}
