import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/features/vocabulary/data/wiktionary_service.dart';

void main() {
  group('WiktionaryService Helper Functions', () {
    test('sanitizeHtml removes HTML tags and decodes entities', () {
      const html = '<p>To <b>leave</b> behind &amp; &quot;forsake&quot;</p>';
      final clean = WiktionaryService.sanitizeHtml(html);
      expect(clean, equals('To leave behind & "forsake"'));
    });

    test('cleanWikitext cleans wiki markup, templates, and formatting', () {
      const wikitext = "From {{der|en|la|resiliēns}} '''rebounding'''. {{l|en|flexible}}";
      final clean = WiktionaryService.cleanWikitext(wikitext);
      expect(clean, contains('resiliēns'));
      expect(clean, contains('rebounding'));
    });

    test('extractEnglishSection isolates English section and ignores foreign language blocks', () {
      const wikitext = '''
==English==
===Etymology===
From Middle English word.
====Synonyms====
* {{l|en|term1}}

==Finnish==
===Etymology===
Finnish etymology
====Synonyms====
* {{l|fi|kalmanviiva}}
''';
      final enSection = WiktionaryService.extractEnglishSection(wikitext);
      expect(enSection, contains('From Middle English word.'));
      expect(enSection, contains('term1'));
      expect(enSection, isNot(contains('Finnish etymology')));
      expect(enSection, isNot(contains('kalmanviiva')));
    });

    test('parseEtymology extracts and cleans compound, back-formation, ety, and multi-etymology sections', () {
      const wikitext = '''
===Etymology 1===
{{back-formation|en|troubleshooter}}; {{surf|en|trouble|shoot|nocap=1}}.<ref>A citation note</ref>
===Etymology 2===
{{ety|en|:af|la:resiliō<t:to spring back>|-ence|text=+|tree=1}}
''';
      final etym = WiktionaryService.parseEtymology(wikitext);
      expect(etym, contains('back-formation from troubleshooter'));
      expect(etym, contains('trouble + shoot'));
      expect(etym, contains('resiliō + -ence'));
      expect(etym, isNot(contains('<ref>')));
    });

    test('parseSynonyms extracts inline {{syn|en|...}} and section bullet points without qualifiers', () {
      const wikitext = '''
# A definition.
#: {{syn|en|closing date|time limit}}
#: {{nearsyn|en|deadline#Noun|cutoff<qq:informal>}}
====Synonyms====
* {{l|en|target date}}
* [[checkpoint]]
''';
      final syns = WiktionaryService.parseSynonyms(wikitext);
      expect(syns, contains('closing date'));
      expect(syns, contains('time limit'));
      expect(syns, contains('deadline'));
      expect(syns, contains('cutoff'));
      expect(syns, contains('target date'));
      expect(syns, contains('checkpoint'));
    });
  });

  group('WiktionaryService API and Cache', () {
    late Dio dio;
    late WiktionaryService service;

    setUp(() {
      dio = Dio();
      service = WiktionaryService(dio: dio);
    });

    test('fetchWordDetails normalizes term and uses User-Agent header', () async {
      int requestCount = 0;
      String? userAgentHeader;

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requestCount++;
            userAgentHeader = options.headers['User-Agent'];

            if (options.path.contains('/page/definition/')) {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'en': [
                      {
                        'partOfSpeech': 'Verb',
                        'definitions': [
                          {
                            'definition': 'To <b>abandon</b> something',
                            'examples': ['He abandoned his car.'],
                          }
                        ]
                      }
                    ]
                  },
                ),
              );
            } else {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'wikitext': {
                        '*': '===Etymology===\nFrom French abandonner.\n====Synonyms====\n* {{l|en|forsake}}\n====Translations====\n* {{t+|fr|abandonner}}'
                      }
                    }
                  },
                ),
              );
            }
          },
        ),
      );

      final details = await service.fetchWordDetails('  ABANDON  ');

      expect(details.term, equals('abandon'));
      expect(userAgentHeader, equals(WiktionaryService.defaultUserAgent));
      expect(details.definitions.length, equals(1));
      expect(details.definitions.first.partOfSpeech, equals('Verb'));
      expect(details.definitions.first.text, equals('To abandon something'));
      expect(details.definitions.first.example, equals('He abandoned his car.'));
      expect(details.etymology, contains('abandonner'));
      expect(details.synonyms, contains('forsake'));
      expect(details.translations.first.term, equals('abandonner'));

      // Test Cache: Second call with same term should return cached result without new HTTP requests
      final initialRequestCount = requestCount;
      final cachedDetails = await service.fetchWordDetails('abandon');

      expect(requestCount, equals(initialRequestCount));
      expect(cachedDetails, equals(details));
    });

    test('fetchWordDetails handles 404 gracefully', () async {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            return handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 404,
                ),
                type: DioExceptionType.badResponse,
              ),
            );
          },
        ),
      );

      final details = await service.fetchWordDetails('unknownwordxyz');

      expect(details.term, equals('unknownwordxyz'));
      expect(details.isEmpty, isTrue);
    });

    test('isMarkedObsolete detects obsolete, archaic, dialectal and dated labels', () {
      expect(
        WiktionaryService.isMarkedObsolete(
            '(UK, dialectal or obsolete) A grub or maggot.'),
        isTrue,
      );
      expect(WiktionaryService.isMarkedObsolete('(archaic) A scholar.'), isTrue);
      expect(WiktionaryService.isMarkedObsolete('(dated) A telephone.'), isTrue);
      expect(
        WiktionaryService.isMarkedObsolete('A worm of the family Lumbricidae.'),
        isFalse,
      );
      expect(
        WiktionaryService.isMarkedObsolete('(usually of a person) A wanderer.'),
        isFalse,
      );
    });

    test('fetchWordDetails drops obsolete senses when current senses exist', () async {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path.contains('/page/definition/')) {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'en': [
                      {
                        'partOfSpeech': 'Noun',
                        'definitions': [
                          {
                            'definition':
                                '(UK, dialectal or obsolete) A grub or maggot.',
                          }
                        ]
                      },
                      {
                        'partOfSpeech': 'Verb',
                        'definitions': [
                          {
                            'definition':
                                'Simple past and past participle of make.',
                          }
                        ]
                      }
                    ]
                  },
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'parse': {
                    'wikitext': {
                      '*': '==English==\n{{infl of|en|make||ed-form}}'
                    }
                  }
                },
              ),
            );
          },
        ),
      );

      final details = await service.fetchWordDetails('made');

      expect(details.definitions, hasLength(1),
          reason: 'le sens désuet « a grub or maggot » est écarté');
      expect(details.definitions.first.partOfSpeech, equals('Verb'));
      expect(details.definitions.first.text,
          equals('Simple past and past participle of make.'));
    });

    test('fetchWordDetails keeps obsolete senses when they are the only ones', () async {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path.contains('/page/definition/')) {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'en': [
                      {
                        'partOfSpeech': 'Noun',
                        'definitions': [
                          {'definition': '(obsolete) A grub or maggot.'}
                        ]
                      }
                    ]
                  },
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'parse': {'wikitext': {'*': '==English==\nA rare word.'}}
                },
              ),
            );
          },
        ),
      );

      final details = await service.fetchWordDetails('mawd');

      expect(details.definitions, hasLength(1),
          reason: 'aucun sens courant : le sens désuet est conservé');
    });

    test('extractSection isolates the learned-language section of each edition', () {
      const frWikitext = '''
== {{langue|fr}} ==
=== {{S|étymologie}} ===
Du latin mot.
== {{langue|en}} ==
English etymology
''';
      final frSection = WiktionaryService.extractSection(frWikitext, language: 'fr');
      expect(frSection, contains('Du latin mot.'));
      expect(frSection, isNot(contains('English etymology')));

      const enWikitext = '''
==English==
===Etymology===
From Middle English word.
==Finnish==
Finnish etymology
''';
      final enSection = WiktionaryService.extractSection(enWikitext, language: 'en');
      expect(enSection, contains('From Middle English word.'));
      expect(enSection, isNot(contains('Finnish etymology')));
    });

    test('parseEtymology supports the French edition heading style', () {
      const wikitext = '''
=== {{S|étymologie}} ===
Du latin {{la|resilire}}.
''';
      final etym = WiktionaryService.parseEtymology(wikitext, language: 'fr');
      expect(etym, contains('resilire'));
    });

    test('parseSynonyms supports the learned-language template code', () {
      const wikitext = '''
=== {{S|synonymes}} ===
* {{l|fr|rapide}}
* [[vif]]
''';
      final syns = WiktionaryService.parseSynonyms(wikitext, language: 'fr');
      expect(syns, contains('rapide'));
      expect(syns, contains('vif'));
    });

    test('parseTranslations targets the requested interface language', () {
      const wikitext = '''
====Traductions====
* {{t+|en|quick}}
* {{t+|de|schnell}}
''';
      final en = WiktionaryService.parseTranslations(wikitext, targetLanguage: 'en');
      expect(en, hasLength(1));
      expect(en.first.term, equals('quick'));
      expect(en.first.language, equals('English'));

      final de = WiktionaryService.parseTranslations(wikitext, targetLanguage: 'de');
      expect(de.single.term, equals('schnell'));
      expect(de.single.language, equals('Deutsch'));
    });

    test('edition URLs follow the learned language', () {
      expect(WiktionaryService.editionHost('en'), 'en.wiktionary.org');
      expect(WiktionaryService.editionHost('FR'), 'fr.wiktionary.org');

      final frService = WiktionaryService(language: 'fr', interfaceLanguage: 'en');
      expect(frService.baseRestUrl, 'https://fr.wiktionary.org/api/rest_v1');
      expect(frService.actionApiUrl, 'https://fr.wiktionary.org/w/api.php');
      expect(frService.language, 'fr');
      expect(frService.interfaceLanguage, 'en');
    });

    test('extractLinguisticBridge returns curated or heuristic bridge for FR→EN', () {
      final curated = WiktionaryService.extractLinguisticBridge('deadline', '');
      expect(curated, contains('ligne de mort'));

      final fromFrench = WiktionaryService.extractLinguisticBridge(
          'randomword', 'From Old French desployer.');
      expect(fromFrench, contains('desployer'));

      final compound = WiktionaryService.extractLinguisticBridge(
          'anotherword', '{{compound|en|break|through}}');
      expect(compound, contains('break'));
    });

    test('extractLinguisticBridge uses the curated registry for the requested pair', () {
      const wikitext = 'From Middle English word.';
      final fr = WiktionaryService.extractLinguisticBridge(
        'breakthrough',
        wikitext,
        interfaceLanguage: 'fr',
        learningLanguage: 'en',
      );
      expect(fr, contains('break'));

      // Sans contenu curated pour la paire, pas de pont (jamais de message FR).
      final otherPair = WiktionaryService.extractLinguisticBridge(
        'deadline',
        wikitext,
        interfaceLanguage: 'en',
        learningLanguage: 'de',
      );
      expect(otherPair, isNull);
    });
  });

  group('WiktionaryService multi-edition translations & resilience (Issue 95)', () {
    test('parseTranslations supports multi-edition templates and cleans params/links', () {
      const wikitext = '''
====Translations====
* {{t|fr|aller}}
* {{t+|fr|[[prendre|prends]] [[garde]]|g=m|tr=ignored|lit=take care}}
* {{tt|fr|courir|sc=Latn}}
* {{tt+|fr|[[marcher#French]]|alt=marche}}
* {{t-check|fr|2=partir|1=fr}}
* {{t+check|fr||alt=bouger}}
* {{t-needed|fr}}
* {{trad|fr|voir}}
* {{trad+|fr|[[regarder|observer]]|dif=regarder|sens=voir}}
* {{trad-|fr|écouter}}
* {{Ü|fr|entendre}}
* {{Üt|fr|comprendre|komprɑ̃dr}}
* {{t+|de|gehen}}
''';

      final fr = WiktionaryService.parseTranslations(wikitext, targetLanguage: 'fr');
      expect(
        fr.map((t) => t.term).toList(),
        equals([
          'aller',
          'prends garde',
          'courir',
          'marcher',
          'partir',
          'bouger',
          'voir',
          'observer',
          'écouter',
          'entendre',
          'comprendre',
        ]),
      );
      expect(fr.every((t) => t.language == 'Français'), isTrue);
      expect(fr.any((t) => t.term.contains('t-needed') || t.term == 'gehen'), isFalse);
    });

    test('extractSection isolates French/English/German headings across editions', () {
      const enEdition = '''
==French==
===Noun===
# [[cat]]
==Old French==
# [[chat]]
==Spanish==
# [[gato]]
''';
      final frInEn = WiktionaryService.extractStrictSection(enEdition, language: 'fr');
      expect(frInEn, isNotNull);
      expect(frInEn, contains('[[cat]]'));
      expect(frInEn, isNot(contains('[[chat]]')));
      expect(frInEn, isNot(contains('[[gato]]')));

      const deEdition = '''
== dog ({{Sprache|Englisch}}) ==
=== {{Wortart|Substantiv|Englisch}} ===
{{Bedeutungen}}
:[1] [[Hund]]
== Hund ({{Sprache|Deutsch}}) ==
:[1] Haustier
''';
      final enInDe = WiktionaryService.extractStrictSection(deEdition, language: 'en');
      expect(enInDe, isNotNull);
      expect(enInDe, contains('[[Hund]]'));
      expect(enInDe, isNot(contains('Haustier')));
    });

    test('fetchWordDetails follows /Translations subpages via {{see translation subpage}} and {{trans-see}}', () async {
      final dio = Dio();
      final service = WiktionaryService(dio: dio, retryBaseDelay: Duration.zero);

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final page = options.queryParameters['page'] as String?;
            if (options.path.contains('/page/definition/')) {
              return handler.resolve(
                Response(requestOptions: options, statusCode: 200, data: {'en': []}),
              );
            }
            if (page == 'go') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'go',
                      'wikitext': {
                        '*': '==English==\n====Translations====\n{{see translation subpage|Verb}}',
                      },
                    },
                  },
                ),
              );
            }
            if (page == 'go/Translations') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'go/Translations',
                      'wikitext': {
                        '*': '==English==\n===Verb===\n* {{tt+|fr|aller}}\n* {{tt|fr|partir}}',
                      },
                    },
                  },
                ),
              );
            }
            if (page == 'went') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'went',
                      'wikitext': {
                        '*': '==English==\n====Translations====\n{{trans-see|perform|do}}',
                      },
                    },
                  },
                ),
              );
            }
            if (page == 'do/Translations') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'do/Translations',
                      'wikitext': {
                        '*': '* {{tt+|fr|faire}}',
                      },
                    },
                  },
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'error': {'code': 'missingtitle'}},
              ),
            );
          },
        ),
      );

      final goDetails = await service.fetchWordDetails('go');
      expect(goDetails.translations.map((t) => t.term), equals(['aller', 'partir']));

      final wentDetails = await service.fetchWordDetails('went');
      expect(wentDetails.translations.map((t) => t.term), equals(['faire']));
    });

    test('fetchWordDetails sends redirects=1, handles #REDIRECT and capitalized fallback (Monday)', () async {
      final dio = Dio();
      final service = WiktionaryService(dio: dio, retryBaseDelay: Duration.zero);
      final requestedRedirectsFlags = <dynamic>[];

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.uri.path.contains('/w/api.php')) {
              requestedRedirectsFlags.add(options.queryParameters['redirects']);
            }
            final page = options.queryParameters['page'] as String?;

            if (options.path.contains('/page/definition/Monday')) {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'en': [
                      {
                        'partOfSpeech': 'Noun',
                        'definitions': [
                          {'definition': 'The first day of the week.'}
                        ],
                      }
                    ],
                  },
                ),
              );
            }
            if (options.path.contains('/page/definition/')) {
              return handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 404),
                  type: DioExceptionType.badResponse,
                ),
              );
            }

            if (page == 'monday') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'error': {'code': 'missingtitle'}},
                ),
              );
            }
            if (page == 'Monday') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'Monday',
                      'wikitext': {'*': '==English==\n* {{t+|fr|lundi}}'},
                    },
                  },
                ),
              );
            }
            if (page == 'color') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'color',
                      'wikitext': {'*': '#REDIRECT [[colour]]'},
                    },
                  },
                ),
              );
            }
            if (page == 'colour') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'colour',
                      'wikitext': {'*': '==English==\n* {{t+|fr|couleur}}'},
                    },
                  },
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'error': {'code': 'missingtitle'}},
              ),
            );
          },
        ),
      );

      final monday = await service.fetchWordDetails('monday');
      expect(requestedRedirectsFlags, isNotEmpty);
      expect(requestedRedirectsFlags.every((v) => v == '1'), isTrue);
      expect(monday.translations.single.term, equals('lundi'));
      expect(monday.definitions.single.text, equals('The first day of the week.'));

      final color = await service.fetchWordDetails('color');
      expect(color.translations.single.term, equals('couleur'));
    });

    test('fetchWordDetails follows {{infl of}} / {{past tense of}} / {{plural of}} lemmas for translations', () async {
      final dio = Dio();
      final service = WiktionaryService(dio: dio, retryBaseDelay: Duration.zero);

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path.contains('/page/definition/')) {
              return handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 404),
                  type: DioExceptionType.badResponse,
                ),
              );
            }
            final page = options.queryParameters['page'] as String?;
            if (page == 'made') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'made',
                      'wikitext': {'*': '==English==\n# {{infl of|en|make||ed-form}}'},
                    },
                  },
                ),
              );
            }
            if (page == 'make') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'make',
                      'wikitext': {'*': '==English==\n{{see translation subpage}}'},
                    },
                  },
                ),
              );
            }
            if (page == 'make/Translations') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'make/Translations',
                      'wikitext': {'*': '==English==\n* {{tt+|fr|faire}}'},
                    },
                  },
                ),
              );
            }
            if (page == 'children') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'children',
                      'wikitext': {'*': '==English==\n# {{plural of|en|child}}'},
                    },
                  },
                ),
              );
            }
            if (page == 'child') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'child',
                      'wikitext': {'*': '==English==\n* {{t+|fr|enfant}}'},
                    },
                  },
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'error': {'code': 'missingtitle'}},
              ),
            );
          },
        ),
      );

      final made = await service.fetchWordDetails('made');
      expect(made.translations.single.term, equals('faire'));

      final children = await service.fetchWordDetails('children');
      expect(children.translations.single.term, equals('enfant'));
    });

    test('fetchWordDetails falls back to interface edition for en→fr and fr→en without leaking wrong sections', () async {
      // Pair 1: en -> fr (en.wiktionary has no French translation -> fallback to fr.wiktionary.org)
      final enToFrDio = Dio();
      final enToFrService = WiktionaryService(
        dio: enToFrDio,
        language: 'en',
        interfaceLanguage: 'fr',
        retryBaseDelay: Duration.zero,
      );
      enToFrDio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final host = options.uri.host;
            final page = options.queryParameters['page'] as String?;
            if (options.path.contains('/page/definition/')) {
              return handler.resolve(
                Response(requestOptions: options, statusCode: 200, data: {'en': []}),
              );
            }
            if (host == 'en.wiktionary.org' && page == 'resilient') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'resilient',
                      'wikitext': {'*': '==English==\n# Able to recover.'},
                    },
                  },
                ),
              );
            }
            if (host == 'fr.wiktionary.org' && page == 'resilient') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'resilient',
                      'wikitext': {
                        '*': '''
== {{langue|en}} ==
=== {{S|adjectif|en}} ===
# {{désuet|en}} [[rebondissant|Rebondissant]].
# [[résilient#fr|Résilient]], [[élastique]].
''',
                      },
                    },
                  },
                ),
              );
            }
            if (host == 'en.wiktionary.org' && page == 'main') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'main',
                      'wikitext': {'*': '==English==\n# Chief or principal.'},
                    },
                  },
                ),
              );
            }
            if (host == 'fr.wiktionary.org' && page == 'main') {
              // No == {{langue|en}} == section: must NOT leak == {{langue|fr}} ==!
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'main',
                      'wikitext': {
                        '*': '== {{langue|fr}} ==\n=== {{S|nom|fr}} ===\n# Organe préhensile.',
                      },
                    },
                  },
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'error': {'code': 'missingtitle'}},
              ),
            );
          },
        ),
      );

      final resilient = await enToFrService.fetchWordDetails('resilient');
      expect(resilient.translations, hasLength(1));
      expect(resilient.translations.first.term, equals('Résilient, élastique'));
      expect(resilient.translations.first.language, equals('Français'));

      final mainWord = await enToFrService.fetchWordDetails('main');
      expect(mainWord.translations, isEmpty,
          reason: 'sans section anglaise sur fr.wiktionary, la section française ne doit pas fuiter');

      // Pair 2: fr -> en (fr.wiktionary has no {{trad+|en|...}} -> fallback to en.wiktionary.org)
      final frToEnDio = Dio();
      final frToEnService = WiktionaryService(
        dio: frToEnDio,
        language: 'fr',
        interfaceLanguage: 'en',
        retryBaseDelay: Duration.zero,
      );
      frToEnDio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final host = options.uri.host;
            final page = options.queryParameters['page'] as String?;
            if (options.path.contains('/page/definition/')) {
              return handler.resolve(
                Response(requestOptions: options, statusCode: 200, data: {'fr': []}),
              );
            }
            if (host == 'fr.wiktionary.org' && page == 'montagne') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'montagne',
                      'wikitext': {'*': '== {{langue|fr}} ==\n=== {{S|nom|fr}} ===\n# Élévation naturelle.'},
                    },
                  },
                ),
              );
            }
            if (host == 'en.wiktionary.org' && page == 'montagne') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'montagne',
                      'wikitext': {
                        '*': '''
==French==
===Noun===
# [[mountain]]
''',
                      },
                    },
                  },
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'error': {'code': 'missingtitle'}},
              ),
            );
          },
        ),
      );

      final montagne = await frToEnService.fetchWordDetails('montagne');
      expect(montagne.translations, hasLength(1));
      expect(montagne.translations.first.term, equals('mountain'));
      expect(montagne.translations.first.language, equals('English'));
    });

    test('fetchWordDetails retries transient 429/503/timeouts with bounded attempts and does not retry 404', () async {
      final dio = Dio();
      final service = WiktionaryService(dio: dio, retryBaseDelay: Duration.zero);
      var actionAttempts = 0;
      var notFoundAttempts = 0;

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path.contains('/page/definition/')) {
              return handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 404),
                  type: DioExceptionType.badResponse,
                ),
              );
            }
            final page = options.queryParameters['page'] as String?;
            if (page == 'work') {
              actionAttempts++;
              if (actionAttempts == 1) {
                return handler.reject(
                  DioException(
                    requestOptions: options,
                    response: Response(requestOptions: options, statusCode: 429),
                    type: DioExceptionType.badResponse,
                  ),
                );
              }
              if (actionAttempts == 2) {
                return handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.receiveTimeout,
                  ),
                );
              }
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'parse': {
                      'title': 'work',
                      'wikitext': {'*': '==English==\n* {{t+|fr|travailler}}'},
                    },
                  },
                ),
              );
            }
            if (page == 'ghost' && options.uri.host == 'en.wiktionary.org') {
              notFoundAttempts++;
            }
            return handler.reject(
              DioException(
                requestOptions: options,
                response: Response(requestOptions: options, statusCode: 404),
                type: DioExceptionType.badResponse,
              ),
            );
          },
        ),
      );

      final work = await service.fetchWordDetails('work');
      expect(actionAttempts, equals(3));
      expect(work.translations.single.term, equals('travailler'));

      final ghost = await service.fetchWordDetails('ghost');
      expect(ghost.isEmpty, isTrue);
      expect(notFoundAttempts, equals(1), reason: '404 ne doit pas être relancé en retry');
    });
  });

  group('WiktionaryService.fetchTranslationsBatch (Issue 50 / #96)', () {
    test('batches up to 50 titles per HTTP action=query call without REST /page/definition/', () async {
      final dio = Dio();
      final service = WiktionaryService(dio: dio, retryBaseDelay: Duration.zero);
      var restCalls = 0;
      final queryChunks = <List<String>>[];

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path.contains('/page/definition/')) {
              restCalls++;
              return handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 500),
                ),
              );
            }
            expect(options.queryParameters['action'], equals('query'));
            expect(options.queryParameters['prop'], equals('revisions'));
            expect(options.queryParameters['rvprop'], equals('content'));
            expect(options.queryParameters['rvslots'], equals('main'));
            expect(options.queryParameters['redirects'], equals('1'));

            final titles = (options.queryParameters['titles'] as String).split('|');
            queryChunks.add(titles);

            final pages = <String, dynamic>{};
            for (var i = 0; i < titles.length; i++) {
              final title = titles[i];
              pages['${1000 + i}'] = {
                'pageid': 1000 + i,
                'title': title,
                'revisions': [
                  {
                    'slots': {
                      'main': {
                        '*': '==English==\n* {{t+|fr|trad-$title}}',
                      },
                    },
                  },
                ],
              };
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'query': {'pages': pages}},
              ),
            );
          },
        ),
      );

      final terms = List.generate(75, (i) => 'word$i');
      final batch = await service.fetchTranslationsBatch(terms);

      expect(restCalls, 0, reason: 'zéro appel REST /page/definition/');
      expect(queryChunks, hasLength(2),
          reason: '75 termes doivent être regroupés en 50 + 25 = 2 requêtes HTTP');
      expect(queryChunks[0], hasLength(50));
      expect(queryChunks[1], hasLength(25));
      for (final term in terms) {
        expect(batch[term]?.first.term, equals('trad-$term'));
      }

      // Appel suivant sur les mêmes termes : 100% servi depuis le cache.
      final callsBeforeCache = queryChunks.length;
      final cached = await service.fetchTranslationsBatch(['word0', 'word74']);
      expect(queryChunks.length, callsBeforeCache);
      expect(cached['word0']?.first.term, equals('trad-word0'));
      expect(cached['word74']?.first.term, equals('trad-word74'));
    });

    test('supports redirects, capitalized fallback, /Translations subpages, lemmas, interface fallback and 429 retry', () async {
      final dio = Dio();
      final service = WiktionaryService(
        dio: dio,
        language: 'en',
        interfaceLanguage: 'fr',
        retryBaseDelay: Duration.zero,
      );
      var restCalls = 0;
      var retryAttempt = 0;

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path.contains('/page/definition/')) {
              restCalls++;
              return handler.reject(DioException(requestOptions: options));
            }
            final host = options.uri.host;
            final titles = (options.queryParameters['titles'] as String).split('|');

            if (host == 'en.wiktionary.org' && retryAttempt == 0 && titles.contains('color')) {
              retryAttempt++;
              return handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 429),
                  type: DioExceptionType.badResponse,
                ),
              );
            }

            final pages = <String, dynamic>{};
            final redirects = <Map<String, String>>[];
            var idx = 1;

            for (final title in titles) {
              if (host == 'en.wiktionary.org') {
                if (title == 'color') {
                  redirects.add({'from': 'color', 'to': 'colour'});
                  pages['${idx++}'] = {
                    'title': 'colour',
                    'revisions': [
                      {
                        'slots': {
                          'main': {'*': '==English==\n* {{t+|fr|couleur}}'},
                        },
                      },
                    ],
                  };
                } else if (title == 'Monday') {
                  pages['${idx++}'] = {
                    'title': 'Monday',
                    'revisions': [
                      {
                        'slots': {
                          'main': {'*': '==English==\n* {{t+|fr|lundi}}'},
                        },
                      },
                    ],
                  };
                } else if (title == 'go') {
                  pages['${idx++}'] = {
                    'title': 'go',
                    'revisions': [
                      {
                        'slots': {
                          'main': {'*': '==English==\n{{see translation subpage}}'},
                        },
                      },
                    ],
                  };
                } else if (title == 'go/Translations') {
                  pages['${idx++}'] = {
                    'title': 'go/Translations',
                    'revisions': [
                      {
                        'slots': {
                          'main': {'*': '==English==\n* {{tt+|fr|aller}}'},
                        },
                      },
                    ],
                  };
                } else if (title == 'children') {
                  pages['${idx++}'] = {
                    'title': 'children',
                    'revisions': [
                      {
                        'slots': {
                          'main': {'*': '==English==\n# {{plural of|en|child}}'},
                        },
                      },
                    ],
                  };
                } else if (title == 'child') {
                  pages['${idx++}'] = {
                    'title': 'child',
                    'revisions': [
                      {
                        'slots': {
                          'main': {'*': '==English==\n* {{t+|fr|enfant}}'},
                        },
                      },
                    ],
                  };
                } else if (title == 'resilient') {
                  pages['${idx++}'] = {
                    'title': 'resilient',
                    'revisions': [
                      {
                        'slots': {
                          'main': {'*': '==English==\n# Able to recover.'},
                        },
                      },
                    ],
                  };
                } else {
                  pages['-${idx++}'] = {'title': title, 'missing': ''};
                }
              } else if (host == 'fr.wiktionary.org') {
                if (title == 'resilient') {
                  pages['${idx++}'] = {
                    'title': 'resilient',
                    'revisions': [
                      {
                        'slots': {
                          'main': {
                            '*': '== {{langue|en}} ==\n# [[résilient#fr|Résilient]]',
                          },
                        },
                      },
                    ],
                  };
                } else {
                  pages['-${idx++}'] = {'title': title, 'missing': ''};
                }
              }
            }

            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'query': {
                    if (redirects.isNotEmpty) 'redirects': redirects,
                    'pages': pages,
                  },
                },
              ),
            );
          },
        ),
      );

      final result = await service.fetchTranslationsBatch(
        ['color', 'monday', 'go', 'children', 'resilient', 'unknownxyz'],
      );

      expect(restCalls, 0);
      expect(retryAttempt, 1);
      expect(result['color']?.single.term, equals('couleur'));
      expect(result['monday']?.single.term, equals('lundi'));
      expect(result['go']?.single.term, equals('aller'));
      expect(result['children']?.single.term, equals('enfant'));
      expect(result['resilient']?.single.term, equals('Résilient'));
      expect(result['unknownxyz'], isEmpty);
    });

    test('fetchTranslationsBatch does not pollute fetchWordDetails definitions cache', () async {
      final dio = Dio();
      final service = WiktionaryService(dio: dio, retryBaseDelay: Duration.zero);

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path.contains('/page/definition/dog')) {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'en': [
                      {
                        'partOfSpeech': 'Noun',
                        'definitions': [
                          {'definition': 'A domesticated carnivorous mammal.'}
                        ],
                      }
                    ],
                  },
                ),
              );
            }
            if (options.queryParameters['action'] == 'query') {
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'query': {
                      'pages': {
                        '1': {
                          'title': 'dog',
                          'revisions': [
                            {
                              'slots': {
                                'main': {'*': '==English==\n* {{t+|fr|chien}}'},
                              },
                            },
                          ],
                        },
                      },
                    },
                  },
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'parse': {
                    'title': 'dog',
                    'wikitext': {'*': '==English==\n* {{t+|fr|chien}}'},
                  },
                },
              ),
            );
          },
        ),
      );

      final batch = await service.fetchTranslationsBatch(['dog']);
      expect(batch['dog']?.single.term, equals('chien'));

      final details = await service.fetchWordDetails('dog');
      expect(details.definitions.single.text,
          equals('A domesticated carnivorous mammal.'));
      expect(details.translations.single.term, equals('chien'));
    });

    test('parseTranslations and parseInterfaceDefinitions attach POS from headings',
        () {
      const enWikitext = '''
====Noun====
=====Translations=====
* French: {{t+|fr|montre|f}}
====Verb====
=====Translations=====
* French: {{t+|fr|regarder}}
====Adjective====
=====Translations=====
* French: {{t+|fr|attentif}}
''';
      final trans = WiktionaryService.parseTranslations(
        enWikitext,
        targetLanguage: 'fr',
      );
      expect(trans.firstWhere((t) => t.term == 'montre').pos, 'noun');
      expect(trans.firstWhere((t) => t.term == 'regarder').pos, 'verb');
      expect(trans.firstWhere((t) => t.term == 'attentif').pos, 'adjective');

      const frSection = '''
=== {{S|nom|en}} ===
# Montre (horlogerie).
=== {{S|verbe|en}} ===
# Regarder attentivement.
''';
      final defs = WiktionaryService.parseInterfaceDefinitions(
        frSection,
        targetLanguage: 'fr',
      );
      expect(defs.firstWhere((d) => d.term.contains('Montre')).pos, 'noun');
      expect(defs.firstWhere((d) => d.term.contains('Regarder')).pos, 'verb');
    });
  });
}
