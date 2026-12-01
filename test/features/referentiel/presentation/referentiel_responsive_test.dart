import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/core/widgets/adaptive_bauhaus_dialog.dart';
import 'package:lexiflow/src/features/referentiel/application/referentiel_controllers.dart';
import 'package:lexiflow/src/features/referentiel/data/drift_referentiel_repository.dart';
import 'package:lexiflow/src/features/referentiel/presentation/conjugation_detail_screen.dart';
import 'package:lexiflow/src/features/referentiel/presentation/declension_detail_screen.dart';
import 'package:lexiflow/src/features/referentiel/presentation/lesson_detail_screen.dart';
import 'package:lexiflow/src/features/referentiel/presentation/lesson_practice_screen.dart';
import 'package:lexiflow/src/features/referentiel/presentation/referentiel_screen.dart';
import 'package:lexiflow/src/features/referentiel/presentation/studio/bundle_import_export_screen.dart';
import 'package:lexiflow/src/features/referentiel/presentation/studio/conjugation_editor_screen.dart';
import 'package:lexiflow/src/features/referentiel/presentation/studio/declension_editor_screen.dart';
import 'package:lexiflow/src/features/referentiel/presentation/studio/lesson_editor_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestStudioModeNotifier extends StudioModeNotifier {
  _TestStudioModeNotifier(this._initial);
  final bool _initial;

  @override
  bool build() => _initial;
}

class _TestStudioLangNotifier extends StudioReferentielLangNotifier {
  _TestStudioLangNotifier(this._initial);
  final String _initial;

  @override
  String build() => _initial;
}

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  late AppDatabase testDb;
  late DriftReferentielRepository refRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();
    refRepo = DriftReferentielRepository(testDb);
  });

  tearDown(() async {
    await testDb.close();
  });

  Widget buildHarness({
    required WidgetTester tester,
    required Size size,
    required Widget home,
    TextScaler textScaler = TextScaler.noScaling,
    bool studioMode = false,
    String studioLang = 'fr',
    Key? appKey,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return ProviderScope(
      key: appKey,
      overrides: [
        appDatabaseProvider.overrideWithValue(testDb),
        referentielStudioModeProvider.overrideWith(
          () => _TestStudioModeNotifier(studioMode),
        ),
        studioReferentielLangProvider.overrideWith(
          () => _TestStudioLangNotifier(studioLang),
        ),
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
        home: home,
      ),
    );
  }

  group('ReferentielScreen multi-breakpoint tests', () {
    testWidgets(
      'learner & Studio tabs + filters render without overflow across all 4 viewports and TextScaler 1.35',
      (tester) async {
        for (final (label, size) in referenceViewports) {
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                size: size,
                textScaler: scaler,
                appKey: UniqueKey(),
                home: const ReferentielScreen(),
              ),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Referentiel learner overflow on $label with $scaler',
            );
            expect(
              find.byKey(const ValueKey('referentiel-list-pane')),
              findsOneWidget,
            );

            // Switch to Studio mode & German (has lessons, conjugations, declensions)
            await tester.tap(find.text('APPRENANT'));
            await tester.pumpAndSettle();
            final deChip = find.text('DE · Allemand');
            await tester.ensureVisible(deChip);
            await tester.pumpAndSettle();
            await tester.tap(deChip);
            await tester.pumpAndSettle();

            expect(
              find.byKey(const ValueKey('referentiel-studio-toolbar')),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);

            // Conjugations tab
            await tester.tap(find.text('CONJUGAISONS'));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Conjugations tab overflow on $label with $scaler',
            );

            // Declensions tab + POS filter chips
            await tester.tap(find.text('DÉCLINAISONS'));
            await tester.pumpAndSettle();
            expect(
              find.byKey(const ValueKey('referentiel-pos-filters')),
              findsOneWidget,
            );
            expect(
              tester.takeException(),
              isNull,
              reason: 'Declensions tab overflow on $label with $scaler',
            );
          }
        }
      },
    );

    testWidgets(
      'expanded+ uses 2-pane AdaptiveListDetail for lessons, conjugations & declensions',
      (tester) async {
        for (final size in const [Size(844, 390), Size(1280, 800)]) {
          await tester.pumpWidget(
            buildHarness(
              tester: tester,
              size: size,
              textScaler: const TextScaler.linear(1.35),
              studioMode: true,
              studioLang: 'de',
              appKey: UniqueKey(),
              home: const ReferentielScreen(),
            ),
          );
          await tester.pumpAndSettle();

          // Placeholder visible before selecting an item
          expect(
            find.text('Sélectionnez un élément pour afficher les détails.'),
            findsOneWidget,
          );

          // Select a lesson
          final lessonFinder = find.textContaining('Nominatif et Accusatif');
          await tester.scrollUntilVisible(
            lessonFinder,
            150,
            scrollable: find
                .descendant(
                  of: find.byKey(const ValueKey('referentiel-list-pane')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
          await tester.tap(lessonFinder);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final lessonDetailFinder = find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith(
                  'referentiel-detail-pane-lesson-',
                ),
          );
          expect(lessonDetailFinder, findsOneWidget);

          final listRect = tester.getRect(
            find.byKey(const ValueKey('referentiel-list-pane')),
          );
          final detailRect = tester.getRect(lessonDetailFinder);
          expect(detailRect.left, greaterThan(listRect.left));

          // Switch to Declensions and select 'gut'
          await tester.tap(find.text('DÉCLINAISONS'));
          await tester.pumpAndSettle();
          final gutFinder = find.text('gut');
          await tester.scrollUntilVisible(
            gutFinder,
            150,
            scrollable: find
                .descendant(
                  of: find.byKey(const ValueKey('referentiel-list-pane')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
          await tester.tap(gutFinder.first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith(
                    'referentiel-detail-pane-decl-',
                  ),
            ),
            findsOneWidget,
          );
        }
      },
    );

    testWidgets(
      'preserves selected lesson across 2-pane <-> 1-pane resize transitions',
      (tester) async {
        const appKey = ValueKey('referentiel-resize-app');

        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(1280, 800),
            appKey: appKey,
            home: const ReferentielScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining('présent simple'));
        await tester.pumpAndSettle();
        expect(
          find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith(
                  'referentiel-detail-pane-lesson-',
                ),
          ),
          findsOneWidget,
        );

        // Resize down to mobile portrait -> keeps detail open with back button
        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(390, 844),
            appKey: appKey,
            home: const ReferentielScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('referentiel-detail-back')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('referentiel-list-pane')),
          findsNothing,
        );

        // Tap back -> returns to list
        await tester.tap(find.byKey(const ValueKey('referentiel-detail-back')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('referentiel-list-pane')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('LessonDetailScreen & LessonPracticeScreen multi-breakpoint tests', () {
    testWidgets(
      'LessonDetailScreen & LessonPracticeScreen use ReadableMeasureBox without overflow',
      (tester) async {
        final fr = (await refRepo.getLanguageByCode('fr'))!;
        final lesson = (await refRepo.findLessonBySlug(
          fr.id,
          'subjonctif-present',
        ))!;

        for (final (label, size) in referenceViewports) {
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                size: size,
                textScaler: scaler,
                home: LessonDetailScreen(lessonId: lesson.id),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'LessonDetailScreen overflow on $label with $scaler',
            );
            expect(find.byType(ReadableMeasureBox), findsWidgets);

            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                size: size,
                textScaler: scaler,
                home: LessonPracticeScreen(lessonId: lesson.id),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'LessonPracticeScreen overflow on $label with $scaler',
            );
            expect(find.byType(ReadableMeasureBox), findsWidgets);
          }
        }
      },
    );
  });

  group('ConjugationDetailScreen & DeclensionDetailScreen multi-breakpoint tests', () {
    testWidgets(
      'paradigm tables switch from 1 column in compact to multi-column in medium+ without overflow',
      (tester) async {
        final fr = (await refRepo.getLanguageByCode('fr'))!;
        final prendre = (await refRepo.findConjugationByLemma(fr.id, 'prendre'))!;
        final de = (await refRepo.getLanguageByCode('de'))!;
        final decls = await refRepo.getDeclensions(de.id, publishedOnly: false);
        final gut = decls.firstWhere((d) => d.lemma == 'gut');

        for (final (label, size) in referenceViewports) {
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                size: size,
                textScaler: scaler,
                home: ConjugationDetailScreen(conjugationId: prendre.id),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'ConjugationDetailScreen overflow on $label with $scaler',
            );

            final gridFinder = find.byKey(
              const ValueKey('conjugation-paradigms-grid'),
            );
            expect(gridFinder, findsOneWidget);
            final grid = tester.widget<AdaptiveResponsiveGrid>(gridFinder);
            expect(grid.children.length, greaterThanOrEqualTo(2));

            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                size: size,
                textScaler: scaler,
                home: DeclensionDetailScreen(declensionId: gut.id),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'DeclensionDetailScreen overflow on $label with $scaler',
            );
            expect(
              find.byKey(const ValueKey('declension-paradigms-grid')),
              findsOneWidget,
            );
          }
        }

        // Verify 1 column on compact vs >= 2 columns on desktop
        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(390, 844),
            home: ConjugationDetailScreen(conjugationId: prendre.id),
          ),
        );
        await tester.pumpAndSettle();
        final compactGrid = tester.widget<AdaptiveResponsiveGrid>(
          find.byKey(const ValueKey('conjugation-paradigms-grid')),
        );
        final firstCompactRect = tester.getRect(
          find.byWidget(compactGrid.children[0]),
        );
        final secondCompactRect = tester.getRect(
          find.byWidget(compactGrid.children[1]),
        );
        expect(secondCompactRect.left, closeTo(firstCompactRect.left, 1.0));
        expect(secondCompactRect.top, greaterThan(firstCompactRect.top));

        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(1280, 800),
            home: ConjugationDetailScreen(conjugationId: prendre.id),
          ),
        );
        await tester.pumpAndSettle();
        final wideGrid = tester.widget<AdaptiveResponsiveGrid>(
          find.byKey(const ValueKey('conjugation-paradigms-grid')),
        );
        final firstWideRect = tester.getRect(
          find.byWidget(wideGrid.children[0]),
        );
        final secondWideRect = tester.getRect(
          find.byWidget(wideGrid.children[1]),
        );
        expect(secondWideRect.left, greaterThan(firstWideRect.left));
      },
    );
  });

  group('Studio editors multi-breakpoint tests', () {
    testWidgets(
      'all 4 Studio screens adapt via AdaptiveSupportingPane without overflow across all 4 viewports',
      (tester) async {
        final de = (await refRepo.getLanguageByCode('de'))!;
        final lessons = await refRepo.getLessons(de.id, publishedOnly: false);
        final conjs = await refRepo.getConjugations(de.id, publishedOnly: false);
        final decls = await refRepo.getDeclensions(de.id, publishedOnly: false);

        for (final (label, size) in referenceViewports) {
          final isExpanded = size.width >= MotioBreakpoints.widthExpanded;
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            // 1. LessonEditorScreen
            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                size: size,
                textScaler: scaler,
                studioMode: true,
                studioLang: 'de',
                home: LessonEditorScreen(initialRecord: lessons.first),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'LessonEditorScreen overflow on $label with $scaler',
            );
            final lessonPrimary = tester.getRect(
              find.byKey(const ValueKey('studio-lesson-primary-pane')),
            );
            final lessonSupporting = tester.getRect(
              find.byKey(const ValueKey('studio-lesson-supporting-pane')),
            );
            if (isExpanded) {
              expect(lessonSupporting.left, greaterThan(lessonPrimary.left));
            } else {
              expect(lessonSupporting.top, greaterThan(lessonPrimary.top));
            }

            // 2. ConjugationEditorScreen
            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                size: size,
                textScaler: scaler,
                studioMode: true,
                studioLang: 'de',
                home: ConjugationEditorScreen(initialRecord: conjs.first),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'ConjugationEditorScreen overflow on $label with $scaler',
            );
            final conjPrimary = tester.getRect(
              find.byKey(const ValueKey('studio-conjugation-primary-pane')),
            );
            final conjSupporting = tester.getRect(
              find.byKey(const ValueKey('studio-conjugation-supporting-pane')),
            );
            if (isExpanded) {
              expect(conjSupporting.left, greaterThan(conjPrimary.left));
            } else {
              expect(conjSupporting.top, greaterThan(conjPrimary.top));
            }

            // 3. DeclensionEditorScreen
            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                size: size,
                textScaler: scaler,
                studioMode: true,
                studioLang: 'de',
                home: DeclensionEditorScreen(initialRecord: decls.first),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'DeclensionEditorScreen overflow on $label with $scaler',
            );
            final declPrimary = tester.getRect(
              find.byKey(const ValueKey('studio-declension-primary-pane')),
            );
            final declSupporting = tester.getRect(
              find.byKey(const ValueKey('studio-declension-supporting-pane')),
            );
            if (isExpanded) {
              expect(declSupporting.left, greaterThan(declPrimary.left));
            } else {
              expect(declSupporting.top, greaterThan(declPrimary.top));
            }

            // 4. BundleImportExportScreen
            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                size: size,
                textScaler: scaler,
                studioMode: true,
                studioLang: 'de',
                home: const BundleImportExportScreen(),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason:
                  'BundleImportExportScreen overflow on $label with $scaler',
            );
            expect(
              find.byKey(const ValueKey('studio-bundle-toolbar')),
              findsOneWidget,
            );
          }
        }
      },
    );

    testWidgets(
      'LessonEditorScreen opens AdaptiveBauhausDialog for block/exercise creation without overflow',
      (tester) async {
        for (final size in const [Size(390, 844), Size(844, 390)]) {
          await tester.pumpWidget(
            buildHarness(
              tester: tester,
              size: size,
              textScaler: const TextScaler.linear(1.35),
              studioMode: true,
              studioLang: 'de',
              home: const LessonEditorScreen(),
            ),
          );
          await tester.pumpAndSettle();

          final addBlockBtn = find.text('AJOUTER BLOC');
          await tester.ensureVisible(addBlockBtn);
          await tester.pumpAndSettle();
          await tester.tap(addBlockBtn);
          await tester.pumpAndSettle();

          expect(find.byType(AdaptiveBauhausDialog), findsOneWidget);
          expect(tester.takeException(), isNull);

          final cancelBtn = find.text('ANNULER');
          await tester.ensureVisible(cancelBtn);
          await tester.pumpAndSettle();
          await tester.tap(cancelBtn);
          await tester.pumpAndSettle();
        }
      },
    );
  });
}
