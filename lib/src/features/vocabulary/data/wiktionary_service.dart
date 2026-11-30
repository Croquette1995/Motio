import 'package:dio/dio.dart';
import '../domain/word_details.dart';
import 'linguistic_bridges.dart';

/// Service Wiktionary piloté par deux langues distinctes (Issue 73) :
/// - [language] : la langue apprise, qui détermine l'édition consultée
///   (`en.wiktionary.org` pour l'anglais, `fr.wiktionary.org` pour le
///   français…) et la section parsée du wikitext ;
/// - [interfaceLanguage] : la langue d'interface, qui détermine la langue des
///   traductions et des ponts linguistiques affichés.
class WiktionaryService {
  final Dio _dio;
  final String language;
  final String interfaceLanguage;
  final Map<String, WordDetails> _cache = {};

  static const String defaultUserAgent = 'LexiFlow/1.0 (contact@lexiflow.app)';

  /// Noms natifs des langues apprenables (wordlists Issue 31), utilisés pour
  /// les intitulés de traductions et les titres de sections de certaines
  /// éditions Wiktionary (ex. `== {{Sprache|Deutsch}} ==` sur de.wiktionary.org).
  static const Map<String, String> languageNativeNames = {
    'en': 'English',
    'fr': 'Français',
    'es': 'Español',
    'de': 'Deutsch',
    'it': 'Italiano',
    'pt': 'Português',
    'nl': 'Nederlands',
    'sv': 'Svenska',
    'ro': 'Română',
    'pl': 'Polski',
  };

  static String normalizeLanguage(String language) =>
      language.trim().toLowerCase().split('-').first;

  /// Hôte de l'édition Wiktionary de [language].
  static String editionHost(String language) =>
      '${normalizeLanguage(language)}.wiktionary.org';

  /// Nom natif d'une langue (fallback : le code lui-même).
  static String languageDisplayName(String language) =>
      languageNativeNames[normalizeLanguage(language)] ?? language;

  WiktionaryService({Dio? dio, String language = 'en', String interfaceLanguage = 'fr'})
      : language = normalizeLanguage(language),
        interfaceLanguage = normalizeLanguage(interfaceLanguage),
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 5),
                receiveTimeout: const Duration(seconds: 5),
              ),
            ) {
    _dio.options.headers['User-Agent'] = defaultUserAgent;
  }

  /// API REST de l'édition de la langue apprise.
  String get baseRestUrl => 'https://${editionHost(language)}/api/rest_v1';

  /// API Action de l'édition de la langue apprise.
  String get actionApiUrl => 'https://${editionHost(language)}/w/api.php';

  /// Sanitize HTML string by stripping tags and unescaping common HTML entities.
  static String sanitizeHtml(String html) {
    if (html.isEmpty) return html;
    var clean = html.replaceAll(RegExp(r'<[^>]*>'), '');
    clean = clean
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return clean;
  }

  /// Titre de section niveau 2 pour la langue apprise, selon les conventions
  /// des éditions Wiktionary : `==English==` (en), `== {{langue|fr}} ==` (fr),
  /// `== {{-it-}} ==` (ancien style it.), `== {{Sprache|Deutsch}} ==` (de, nom
  /// natif dans le template). Retourne null pour une langue inconnue.
  static RegExp? sectionHeadingRegExp(String language) {
    final code = normalizeLanguage(language);
    if (code.isEmpty) return null;
    final native = languageNativeNames[code];
    final nativePattern = native != null ? RegExp.escape(native) : r'\u0000';
    return RegExp(
      '^==\\s*(?:\\{\\{[^}]*\\|?-?$code-?\\}\\}'
      '|$nativePattern)\\s*==',
      caseSensitive: false,
      multiLine: true,
    );
  }

  /// Extrait la section de la langue [language] du wikitext complet ; protège
  /// contre la pollution par les synonymes/étymologies d'autres langues. Sans
  /// section reconnue, retourne le wikitext entier (comportement dégradé).
  static String extractSection(String wikitext, {String language = 'en'}) {
    if (wikitext.isEmpty) return wikitext;
    final heading = sectionHeadingRegExp(language);
    if (heading == null) return wikitext;
    final match = heading.firstMatch(wikitext);
    if (match == null) return wikitext;
    final rest = wikitext.substring(match.end);
    final next = RegExp(r'^==[^=]', multiLine: true).firstMatch(rest);
    return next != null ? rest.substring(0, next.start) : rest;
  }

  /// Compat : section anglaise de l'édition anglaise.
  static String extractEnglishSection(String wikitext) =>
      extractSection(wikitext, language: 'en');

  /// Clean wikitext markup for readable display.
  static String cleanWikitext(String text) {
    if (text.isEmpty) return text;
    var clean = text;

    // Remove <ref>...</ref> and <ref ... />
    clean = clean.replaceAll(RegExp(r'<ref[^>]*>[\s\S]*?</ref>', caseSensitive: false), '');
    clean = clean.replaceAll(RegExp(r'<ref[^/>]*/>', caseSensitive: false), '');

    // Remove HTML tags
    clean = clean.replaceAll(RegExp(r'<[^>]*>'), '');

    // Remove category/file links
    clean = clean.replaceAll(RegExp(r'\[\[(?:Category|File):[^\]]+\]\]', caseSensitive: false), '');

    // Replace [[wiki link|display text]] -> display text or [[text]] -> text
    clean = clean.replaceAllMapped(
      RegExp(r'\[\[(?:[^\|\]]+\|)?([^\]]+)\]\]'),
      (m) => m.group(1) ?? '',
    );

    // Extract term from {{compound|en|word1|word2}} or {{surf|en|w1|w2}} -> word1 + word2
    clean = clean.replaceAllMapped(
      RegExp(r'\{\{(?:compound|surf)\|[a-zA-Z\-]+\|([^\|\}]+)\|([^\|\}]+)(?:\|[^\}]*)?\}\}'),
      (m) => '${m.group(1) ?? ""} + ${m.group(2) ?? ""}',
    );

    // Extract term from {{back-formation|en|term}} -> back-formation from term
    clean = clean.replaceAllMapped(
      RegExp(r'\{\{back-formation\|[a-zA-Z\-]+\|([^\|\}]+)(?:\|[^\}]*)?\}\}'),
      (m) => 'back-formation from ${m.group(1) ?? ""}',
    );

    // Extract term from {{ety|en|...}}
    clean = clean.replaceAllMapped(
      RegExp(r'\{\{ety\|[a-zA-Z\-]+\|([^\}]+)\}\}'),
      (m) {
        final args = (m.group(1) ?? '').split('|');
        final terms = <String>[];
        for (final a in args) {
          if (a.startsWith(':') || a.startsWith('text=') || a.startsWith('tree=') || a.startsWith('id=')) {
            continue;
          }
          var cleanArg = a.replaceAll(RegExp(r'<[^>]+>'), '');
          if (cleanArg.contains(':')) {
            cleanArg = cleanArg.split(':').last;
          }
          cleanArg = cleanArg.trim();
          if (cleanArg.isNotEmpty) {
            terms.add(cleanArg);
          }
        }
        return terms.join(' + ');
      },
    );

    // Extract term from {{t+|fr|term}} or {{t|fr|term}}
    clean = clean.replaceAllMapped(
      RegExp(r'\{\{t\+?\|[a-z]+\|([^\|\}]+)(?:\|[^\}]*)?\}\}'),
      (m) => m.group(1) ?? '',
    );

    // Extract term from {{l|en|term}}, {{m|la|term}}, {{la|term}} (éditions
    // fr), {{der|en|la|term}}, {{bor|...}}, {{inh|...}}, {{cog|...}}
    clean = clean.replaceAllMapped(
      RegExp(r'\{\{(?:l|m|la|der|inh|bor|cog)\|[a-zA-Z\-]+\|(?:[a-zA-Z\-]+\|)?([^\|\}]+)(?:\|[^\}]*)?\}\}'),
      (m) => m.group(1) ?? '',
    );

    // Extract term from {{la|term}} (lien de langue simple des éditions fr)
    clean = clean.replaceAllMapped(
      RegExp(r'\{\{la\|([^\|\}]+)(?:\|[^\}]*)?\}\}'),
      (m) => m.group(1) ?? '',
    );

    // Remove remaining templates
    clean = clean.replaceAll(RegExp(r'\{\{[^\}]+\}\}'), '');

    // Remove bold/italic markers
    clean = clean.replaceAll("'''", '').replaceAll("''", '');

    // Normalize spacing and clean dangling punctuation
    clean = clean.replaceAll(RegExp(r'\s+'), ' ').trim();
    clean = clean.replaceAll(RegExp(r'^[\s;.,]+|[\s;.,]+$'), '');
    return clean;
  }

  /// Parse etymology text from wikitext supporting the heading styles of the
  /// main editions : `===Etymology===` / `===Etymology 1===` (en),
  /// `=== {{S|étymologie}} ===` (fr), `===Étymologie===` (fr ancien style).
  static String? parseEtymology(String wikitext, {String language = 'en'}) {
    final matches = RegExp(
      r'===\s*(?:(?:Etymology|Étymologie|Etymologie)(?:\s*\d+)?'
      r'|\{\{S\|étymologie(?:\s*\d+)?\}\})\s*===\s*\n([\s\S]*?)(?=\n===|\n==|$)',
      caseSensitive: false,
    ).allMatches(wikitext);
    final etymList = <String>[];
    for (final match in matches) {
      final raw = match.group(1) ?? '';
      final cleaned = cleanWikitext(raw);
      if (cleaned.isNotEmpty && !etymList.contains(cleaned)) {
        etymList.add(cleaned);
      }
    }
    return etymList.isNotEmpty ? etymList.join(' | ') : null;
  }

  /// Parse synonyms from wikitext including inline `{{syn|<lang>|...}}` and
  /// synonym sections (Synonyms/Synonymes/Sinónimos…), pour la langue [language].
  static List<String> parseSynonyms(String wikitext, {String language = 'en'}) {
    final lang = normalizeLanguage(language);
    final synSet = <String>{};

    // 1. Match inline {{syn|<lang>|...}} and {{nearsyn|<lang>|...}} and {{synonyms|<lang>|...}}
    final inlineMatches =
        RegExp(r'\{\{(?:syn|nearsyn|synonyms)\|' + lang + r'\|([^\}]+)\}\}', caseSensitive: false)
            .allMatches(wikitext);
    for (final m in inlineMatches) {
      final inner = m.group(1) ?? '';
      final parts = inner.split('|');
      for (final p in parts) {
        if (p.startsWith('qq:') || p.startsWith('t:') || p.startsWith('q:') || p.contains('=')) {
          continue;
        }
        var cleanTerm = p.split('#').first.trim();
        cleanTerm = cleanTerm.replaceAll(RegExp(r'<[^>]+>'), '').trim();
        if (cleanTerm.isNotEmpty && !cleanTerm.startsWith(':')) {
          synSet.add(cleanTerm);
        }
      }
    }

    // 2. Match ===+Synonyms===+ sections (titres selon l'édition, y compris
    // le style français `=== {{S|synonymes}} ===`)
    final sectionMatches = RegExp(
      r'={3,5}\s*(?:Synonyms|Synonymes|Synonyme|Sinónimos|Sinonimi|Sinônimos|Synonymen|Synonymer|Sinonime|Synonimy|\{\{S\|synonymes\}\}|\{\{synonymes\}\})\s*={3,5}\s*\n([\s\S]*?)(?=\n={2,5}|$)',
      caseSensitive: false,
    ).allMatches(wikitext);
    for (final m in sectionMatches) {
      final block = m.group(1) ?? '';
      for (final line in block.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;

        // Match {{l|<lang>|synonym}} or {{syn|<lang>|synonym}}
        final lMatches =
            RegExp(r'\{\{(?:l|m|syn)\|' + lang + r'\|([^\|\}]+)', caseSensitive: false)
                .allMatches(trimmed);
        for (final lm in lMatches) {
          final t = (lm.group(1) ?? '').split('#').first.trim();
          if (t.isNotEmpty) synSet.add(t);
        }

        // Bullet points like * [[synonym]]
        if (trimmed.startsWith('*')) {
          var cleanLine = cleanWikitext(trimmed);
          cleanLine = cleanLine.replaceAll(RegExp(r'^\*\s*'), '').trim();
          if (cleanLine.isNotEmpty && cleanLine != '*') {
            for (final sub in cleanLine.split(',')) {
              final s = sub.trim();
              if (s.isNotEmpty && s.length < 50) {
                synSet.add(s);
              }
            }
          }
        }
      }
    }

    return synSet.toList();
  }

  /// Parse translations towards [targetLanguage] (la langue d'interface) from
  /// the learned-language section wikitext : templates `{{t+|<code>|term}}`.
  static List<WordTranslation> parseTranslations(
    String wikitext, {
    String targetLanguage = 'fr',
  }) {
    final target = normalizeLanguage(targetLanguage);
    final transSet = <String>{};
    final matches = RegExp(r'\{\{t\+?\|' + target + r'\|([^\|\}]+)', caseSensitive: false)
        .allMatches(wikitext);
    for (final m in matches) {
      final term = m.group(1)?.trim();
      if (term != null && term.isNotEmpty) {
        transSet.add(term);
      }
    }
    return transSet
        .map((t) => WordTranslation(language: languageDisplayName(target), term: t))
        .toList();
  }

  /// Détecte les sens marqués désuets, archaïques ou dialectaux dans une
  /// définition Wiktionary, ex. « (UK, dialectal or obsolete) A grub or maggot ».
  static bool isMarkedObsolete(String definitionText) {
    return _obsoleteLabelRegExp.hasMatch(definitionText);
  }

  static final RegExp _obsoleteLabelRegExp = RegExp(
    r'\([a-zA-Z, \-]*\b(?:obsolete|archaic|dialect(?:al)?|dated)\b[a-zA-Z, \-]*\)',
    caseSensitive: false,
  );

  /// Helper to parse REST API definition list. Les définitions sont lues sous
  /// la clé de la langue apprise (ex. 'en' sur en.wiktionary.org, 'fr' sur
  /// fr.wiktionary.org) : l'édition de la langue cible définit les mots dans
  /// cette même langue.
  List<WordDefinition> _parseRestDefinitions(
    Map<String, dynamic> data, {
    String languageCode = 'en',
  }) {
    final List<WordDefinition> defs = [];
    if (data.containsKey(languageCode) && data[languageCode] is List) {
      final List enEntries = data[languageCode];
      for (final entry in enEntries) {
        if (entry is Map<String, dynamic>) {
          final partOfSpeech = entry['partOfSpeech'] as String? ?? 'Inconnu';
          final defsList = entry['definitions'];

          if (defsList is List) {
            for (final def in defsList) {
              if (def is Map<String, dynamic>) {
                final rawDef = def['definition'] as String? ?? '';
                final cleanDef = sanitizeHtml(rawDef);

                if (cleanDef.isNotEmpty) {
                  String? example;
                  if (def['parsedExamples'] is List && (def['parsedExamples'] as List).isNotEmpty) {
                    final exObj = (def['parsedExamples'] as List).first;
                    if (exObj is Map<String, dynamic> && exObj['example'] is String) {
                      example = sanitizeHtml(exObj['example']);
                    }
                  } else if (def['examples'] is List && (def['examples'] as List).isNotEmpty) {
                    final exStr = (def['examples'] as List).first;
                    if (exStr is String) {
                      example = sanitizeHtml(exStr);
                    }
                  }

                  defs.add(
                    WordDefinition(
                      partOfSpeech: partOfSpeech,
                      text: cleanDef,
                      example: example?.isNotEmpty == true ? example : null,
                    ),
                  );
                }
              }
            }
          }
        }
      }
    }

    // Écarter les sens désuets/dialectaux tant qu'il reste des sens courants
    // (ex. « made » : le nom vieilli « a grub or maggot » passe avant le verbe).
    final current = defs.where((d) => !isMarkedObsolete(d.text)).toList();
    return current.isNotEmpty ? current : defs;
  }

  /// Fetch word details from Wiktionary API with cache & error handling.
  Future<WordDetails> fetchWordDetails(String rawTerm) async {
    final word = rawTerm.trim().toLowerCase();
    if (word.isEmpty) {
      return WordDetails(term: rawTerm);
    }

    if (_cache.containsKey(word)) {
      return _cache[word]!;
    }

    List<WordDefinition> definitions = [];
    String? etymology;
    List<String> synonyms = [];
    List<WordTranslation> translations = [];

    final encodedWord = Uri.encodeComponent(word);

    // 1. Fetch REST definitions
    try {
      final restResponse = await _dio.get('$baseRestUrl/page/definition/$encodedWord');

      if (restResponse.statusCode == 200 && restResponse.data is Map<String, dynamic>) {
        definitions =
            _parseRestDefinitions(restResponse.data, languageCode: language);
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        // If not found in REST API, continue to Action API (might be inflected form / wikitext)
      }
    } catch (_) {
      // Ignore parsing errors and fallback gracefully
    }

    // 2. Fetch Wikitext via Action API for Etymology, Synonyms & Translations
    String? linguisticBridge = linguisticBridgeFor(
      word,
      interfaceLanguage: interfaceLanguage,
      learningLanguage: language,
    );

    try {
      final actionResponse = await _dio.get(
        actionApiUrl,
        queryParameters: {
          'action': 'parse',
          'page': word,
          'prop': 'wikitext',
          'format': 'json',
          'origin': '*',
        },
      );

      if (actionResponse.statusCode == 200 && actionResponse.data is Map<String, dynamic>) {
        final parseObj = actionResponse.data['parse'];
        if (parseObj is Map<String, dynamic> && parseObj['wikitext'] is Map<String, dynamic>) {
          final rawWikitext = parseObj['wikitext']['*'] as String? ?? '';

          if (rawWikitext.isNotEmpty) {
            // Isolate the learned-language section to avoid foreign language pollution
            final learnedSection = extractSection(rawWikitext, language: language);

            // Parse Etymology
            etymology = parseEtymology(learnedSection, language: language);

            // Parse Synonyms
            synonyms = parseSynonyms(learnedSection, language: language);

            // Parse translations towards the interface language
            translations = parseTranslations(
              learnedSection,
              targetLanguage: interfaceLanguage,
            );

            // Deduce linguistic bridge if not in the curated registry
            linguisticBridge ??= extractLinguisticBridge(word, learnedSection,
                interfaceLanguage: interfaceLanguage, learningLanguage: language);

            // 3. Fallback for inflected forms (e.g. plural of accommodation)
            if (definitions.isEmpty) {
              final pluralMatch = RegExp(
                r'\{\{(?:plural of|' +
                    language +
                    r'-plural of|inflection of|pluriel de)\|' +
                    language +
                    r'\|([a-zA-Z\-\u00c0-\u024f]+)',
                caseSensitive: false,
              ).firstMatch(learnedSection);
              if (pluralMatch != null) {
                final lemma = pluralMatch.group(1)?.toLowerCase();
                if (lemma != null && lemma != word) {
                  try {
                    final lemmaRest = await _dio.get('$baseRestUrl/page/definition/$lemma');
                    if (lemmaRest.statusCode == 200 && lemmaRest.data is Map<String, dynamic>) {
                      definitions = _parseRestDefinitions(lemmaRest.data,
                          languageCode: language);
                    }
                  } catch (_) {}
                }
              }
            }
          }
        }
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 && definitions.isEmpty && linguisticBridge == null) {
        final emptyDetails = WordDetails(term: word);
        _cache[word] = emptyDetails;
        return emptyDetails;
      }
    } catch (_) {
      // Ignore secondary parsing errors
    }

    final result = WordDetails(
      term: word,
      definitions: definitions,
      etymology: etymology,
      synonyms: synonyms,
      translations: translations,
      linguisticBridge: linguisticBridge,
    );

    if (!result.isEmpty) {
      _cache[word] = result;
    }
    return result;
  }

  /// Extrait ou déduit un pont linguistique pour la paire (interface → apprise)
  /// : d'abord le registre curated ([linguisticBridgeFor]), puis des heuristiques
  /// de dérivation. Les heuristiques rédigées en français ne s'appliquent que
  /// pour l'interface française ; les autres interfaces restent sans pont
  /// jusqu'à l'ajout de leurs contenus dédiés.
  static String? extractLinguisticBridge(
    String term,
    String wikitext, {
    String interfaceLanguage = 'fr',
    String learningLanguage = 'en',
  }) {
    final normalized = term.trim().toLowerCase();
    final curated = linguisticBridgeFor(
      normalized,
      interfaceLanguage: interfaceLanguage,
      learningLanguage: learningLanguage,
    );
    if (curated != null) return curated;

    if (normalizeLanguage(interfaceLanguage) != 'fr') return null;

    // Heuristic 1: French derivation in Wikitext
    final frDerivMatch = RegExp(
      r'(?:From|borrowed from|cognate with)\s+(?:Old\s+|Middle\s+|Anglo-Norman\s+)?French\s+([a-zA-Z\-]+)',
      caseSensitive: false,
    ).firstMatch(wikitext);
    if (frDerivMatch != null) {
      final src = frDerivMatch.group(1);
      return 'Parenté ou emprunt direct au français « $src ».';
    }

    final learned = normalizeLanguage(learningLanguage);
    final frTemplateMatch = RegExp(
      r'\{\{(?:der|bor|inh|cog)\|' + learned + r'\|(?:fro|frm|fr)\|([^\|\}]+)',
      caseSensitive: false,
    ).firstMatch(wikitext);
    if (frTemplateMatch != null) {
      final src = frTemplateMatch.group(1)?.split(':').last;
      if (src != null && src.isNotEmpty) {
        return 'Issu de l\'ancien/moyen français « $src ».';
      }
    }

    // Heuristic 2: Compound words
    final compoundMatch = RegExp(
      r'\{\{(?:compound|surf)\|[a-zA-Z\-]+\|([^\|\}]+)\|([^\|\}]+)',
      caseSensitive: false,
    ).firstMatch(wikitext);
    if (compoundMatch != null) {
      final w1 = compoundMatch.group(1);
      final w2 = compoundMatch.group(2);
      if (w1 != null && w2 != null) {
        return 'Mot composé de « $w1 » + « $w2 ».';
      }
    }

    return null;
  }

  /// Get cached word details if available.
  WordDetails? getCachedDetails(String rawTerm) {
    final word = rawTerm.trim().toLowerCase();
    return _cache[word];
  }

  /// Clear in-memory cache.
  void clearCache() {
    _cache.clear();
  }
}
