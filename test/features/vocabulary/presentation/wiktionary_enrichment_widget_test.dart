import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/vocabulary/data/wiktionary_provider.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word_details.dart';
import 'package:lexiflow/src/features/vocabulary/presentation/wiktionary_enrichment_widget.dart';

void main() {
  const testDetails = WordDetails(
    term: 'resilient',
    definitions: [
      WordDefinition(
        partOfSpeech: 'Adjective',
        text: 'Returning quickly to original shape',
        example: 'A resilient material',
      ),
    ],
    etymology: 'From Latin resiliens',
    synonyms: ['flexible', 'strong'],
    translations: [
      WordTranslation(language: 'Français', term: 'résilient'),
    ],
    linguisticBridge: 'Proche du français « résilient ».',
  );

  testWidgets(
      'WiktionaryEnrichmentWidget renders closed tile initially and expands to show content',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wordDetailsProvider('resilient').overrideWith(
            (ref) => Future.value(testDetails),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('fr'),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: WiktionaryEnrichmentWidget(term: 'resilient'),
            ),
          ),
        ),
      ),
    );

    // Should display tile title
    expect(find.text('Définitions et détails'), findsOneWidget);
    expect(find.text('Définitions :'), findsNothing);

    // Tap to expand tile
    await tester.tap(find.text('Définitions et détails'));
    await tester.pumpAndSettle();

    // Now expanded details should be visible
    expect(find.text('Définitions :'), findsOneWidget);
    expect(find.text('Adjective'), findsOneWidget);
    expect(find.text('Returning quickly to original shape'), findsOneWidget);
    expect(find.text('Ex. "A resilient material"'), findsOneWidget);
    expect(find.text('Synonymes :'), findsOneWidget);
    expect(find.text('flexible'), findsOneWidget);
    expect(find.text('strong'), findsOneWidget);
    expect(find.text('Traductions :'), findsOneWidget);
    expect(find.text('Français: résilient'), findsOneWidget);
    expect(find.text('Étymologie : From Latin resiliens'), findsOneWidget);
  });

  testWidgets(
      'WiktionaryEnrichmentWidget displays discrete message when 404 / empty details returned',
      (tester) async {
    const emptyDetails = WordDetails(term: 'nonexistent');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wordDetailsProvider('nonexistent').overrideWith(
            (ref) => Future.value(emptyDetails),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('fr'),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: WiktionaryEnrichmentWidget(term: 'nonexistent'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Définitions et détails'));
    await tester.pumpAndSettle();

    expect(
      find.text('Aucune donnée complémentaire disponible sur Wiktionnaire.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'WiktionaryEnrichmentWidget collapsible=false renders expanded without overflow on narrow pane with TextScaler 1.35',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wordDetailsProvider('resilient').overrideWith(
            (ref) => Future.value(testDetails),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('fr'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.35),
            ),
            child: Builder(
              builder: (scopedContext) => ResponsiveScope.fromContext(
                context: scopedContext,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 280,
                child: WiktionaryEnrichmentWidget(
                  term: 'resilient',
                  collapsible: false,
                  initiallyExpanded: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Définitions :'), findsOneWidget);
    expect(find.text('LIEN AVEC LE FRANÇAIS'), findsOneWidget);
    expect(find.text('Proche du français « résilient ».'), findsOneWidget);
  });
}
