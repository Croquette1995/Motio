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
  final Duration retryBaseDelay;
  final Map<String, WordDetails> _cache = {};
  final Map<String, List<WordTranslation>> _translationsCache = {};

  static const String defaultUserAgent = 'Motio/1.2 (https://github.com/Croquette1995/Motio)';
  static const int _maxRetries = 2;
  static const int _maxInflectionDepth = 1;
  static const int _maxSubpages = 3;
  static const int maxBatchTitles = 50;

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

  /// Variantes de titres de section utilisées selon les éditions Wiktionary
  /// (`==French==` sur en.wiktionary, `== {{Sprache|Englisch}} ==` sur
  /// de.wiktionary, etc.).
  static const Map<String, List<String>> _languageHeadingAliases = {
    'en': ['English', 'Anglais', 'Englisch'],
    'fr': ['Français', 'French', 'Französisch'],
    'es': ['Español', 'Spanish', 'Spanisch', 'Espagnol'],
    'de': ['Deutsch', 'German', 'Allemand'],
    'it': ['Italiano', 'Italian', 'Italienisch', 'Italien'],
    'pt': ['Português', 'Portuguese', 'Portugiesisch', 'Portugais'],
    'nl': ['Nederlands', 'Dutch', 'Niederländisch', 'Néerlandais'],
    'sv': ['Svenska', 'Swedish', 'Schwedisch', 'Suédois'],
    'ro': ['Română', 'Romanian', 'Rumänisch', 'Roumain'],
    'pl': ['Polski', 'Polish', 'Polnisch', 'Polonais'],
  };

  static const Set<String> _translationTemplateNames = {
    't',
    't+',
    'tt',
    'tt+',
    't-check',
    't+check',
    'trad',
    'trad+',
    'trad-',
    'ü',
    'üt',
    'ö',
    'ö+',
  };

  static const Set<String> _langFirstInflectionTemplates = {
    'infl of',
    'inflection of',
    'plural of',
    'past tense of',
    'simple past of',
    'past participle of',
    'present participle of',
    'third-person singular of',
    'comparative of',
    'superlative of',
    'alternative form of',
    'alternative spelling of',
    'alt form',
    'alternate form of',
    'archaic form of',
    'obsolete form of',
    'gerund of',
  };

  static const Set<String> _directInflectionTemplates = {
    'pluriel de',
    'féminin de',
    'masculin pluriel de',
    'féminin pluriel de',
    'flexion de',
    'lemmaverweis',
    'grundformverweis',
    'grundformverweis konj',
    'grundformverweis dekl',
  };

  static const Set<String> _ignoredInterfaceSubsections = {
    'etymology',
    'étymologie',
    'etymologie',
    'herkunft',
    'pronunciation',
    'prononciation',
    'aussprache',
    'synonyms',
    'synonymes',
    'synonyme',
    'antonyms',
    'antonymes',
    'antonyme',
    'anagrams',
    'anagrammes',
    'anagramme',
    'derived terms',
    'dérivés',
    'related terms',
    'apparentés',
    'references',
    'références',
    'see also',
    'voir aussi',
    'translations',
    'traductions',
    'übersetzungen',
  };

  static const Set<String> _labelTemplateNames = {
    'lb',
    'label',
    'info lex',
    'lexique',
    'context',
    'cx',
    'term',
    'figuré',
    'familier',
    'populaire',
    'soutenu',
    'littéraire',
    'argot',
    'régionalisme',
    'désuet',
    'archaïque',
    'vieilli',
    'qualifier',
    'q',
    'qq',
    'gl',
    'gloss',
    'g',
    'm',
    'f',
    'n',
    'p',
    's',
    'pron',
    'ind',
    'tr',
  };

  static String normalizeLanguage(String language) =>
      language.trim().toLowerCase().split('-').first;

  /// Hôte de l'édition Wiktionary de [language].
  static String editionHost(String language) =>
      '${normalizeLanguage(language)}.wiktionary.org';

  /// Nom natif d'une langue (fallback : le code lui-même).
  static String languageDisplayName(String language) =>
      languageNativeNames[normalizeLanguage(language)] ?? language;

  WiktionaryService({
    Dio? dio,
    String language = 'en',
    String interfaceLanguage = 'fr',
    this.retryBaseDelay = const Duration(milliseconds: 250),
  })  : language = normalizeLanguage(language),
        interfaceLanguage = normalizeLanguage(interfaceLanguage),
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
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
  /// des éditions Wiktionary : `==English==` / `==French==` (en),
  /// `== {{langue|fr}} ==` (fr), `== {{-it-}} ==` (ancien style it.),
  /// `== {{Sprache|Deutsch}} ==` / `== word ({{Sprache|Englisch}}) ==` (de).
  /// Retourne null pour une langue vide.
  static RegExp? sectionHeadingRegExp(String language) {
    final code = normalizeLanguage(language);
    if (code.isEmpty) return null;
    final aliasSet = <String>{
      if (languageNativeNames.containsKey(code)) languageNativeNames[code]!,
      ...?_languageHeadingAliases[code],
    };
    final aliasesPattern = aliasSet.map(RegExp.escape).join('|');
    final templateTargets =
        aliasesPattern.isNotEmpty ? '${RegExp.escape(code)}|$aliasesPattern' : RegExp.escape(code);

    final branches = <String>[
      r'[^=\n]*\(\s*\{\{[^}]*\|(?:' + templateTargets + r')\}\}\s*\)',
      r'\{\{[^}]*\|?-?(?:' + templateTargets + r')-?\}\}',
      if (aliasesPattern.isNotEmpty) '(?:$aliasesPattern)',
    ];

    return RegExp(
      '^==\\s*(?:${branches.join('|')})\\s*==',
      caseSensitive: false,
      multiLine: true,
    );
  }

  /// Extrait strictement la section de [language] ; retourne `null` si aucun
  /// titre de niveau 2 ne correspond à cette langue (utile pour le fallback
  /// inter-éditions afin d'éviter la fuite d'entrées d'une autre langue).
  static String? extractStrictSection(
    String wikitext, {
    required String language,
  }) {
    if (wikitext.isEmpty) return null;
    final heading = sectionHeadingRegExp(language);
    if (heading == null) return null;
    final match = heading.firstMatch(wikitext);
    if (match == null) return null;
    final rest = wikitext.substring(match.end);
    final next = RegExp(r'^==[^=]', multiLine: true).firstMatch(rest);
    return next != null ? rest.substring(0, next.start) : rest;
  }

  /// Extrait la section de la langue [language] du wikitext complet ; protège
  /// contre la pollution par les synonymes/étymologies d'autres langues. Sans
  /// section reconnue, retourne le wikitext entier (comportement dégradé).
  static String extractSection(String wikitext, {String language = 'en'}) {
    if (wikitext.isEmpty) return wikitext;
    return extractStrictSection(wikitext, language: language) ?? wikitext;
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

  /// Extrait les appels de templates MediaWiki dont le nom (en minuscules)
  /// appartient à [allowedNames], en respectant les imbrications `{{...}}` et
  /// `[[...]]`.
  static List<({String name, List<String> args})> _extractTemplateCalls(
    String wikitext,
    Set<String> allowedNames,
  ) {
    final calls = <({String name, List<String> args})>[];
    var i = 0;
    final len = wikitext.length;

    while (i < len - 3) {
      final start = wikitext.indexOf('{{', i);
      if (start < 0) break;
      // Ignorer les paramètres de modèle {{{...}}}
      if (start + 2 < len && wikitext[start + 2] == '{') {
        i = start + 3;
        continue;
      }

      var pos = start + 2;
      var braceDepth = 1;
      var bracketDepth = 0;
      while (pos < len && braceDepth > 0) {
        if (pos + 1 < len && wikitext[pos] == '{' && wikitext[pos + 1] == '{') {
          braceDepth++;
          pos += 2;
          continue;
        }
        if (pos + 1 < len && wikitext[pos] == '}' && wikitext[pos + 1] == '}') {
          braceDepth--;
          if (braceDepth == 0) break;
          pos += 2;
          continue;
        }
        if (pos + 1 < len && wikitext[pos] == '[' && wikitext[pos + 1] == '[') {
          bracketDepth++;
          pos += 2;
          continue;
        }
        if (pos + 1 < len && wikitext[pos] == ']' && wikitext[pos + 1] == ']') {
          if (bracketDepth > 0) bracketDepth--;
          pos += 2;
          continue;
        }
        pos++;
      }

      if (braceDepth != 0) {
        i = start + 2;
        continue;
      }

      final inner = wikitext.substring(start + 2, pos);
      final parts = _splitTopLevelPipes(inner);
      final name = parts.isNotEmpty ? parts.first.trim().toLowerCase() : '';
      if (allowedNames.contains(name)) {
        calls.add((name: name, args: parts.sublist(1)));
        i = pos + 2;
      } else {
        i = start + 2;
      }
    }
    return calls;
  }

  static List<String> _splitTopLevelPipes(String inner) {
    final parts = <String>[];
    var braceDepth = 0;
    var bracketDepth = 0;
    var lastSplit = 0;

    for (var i = 0; i < inner.length; i++) {
      if (i + 1 < inner.length) {
        final pair = inner.substring(i, i + 2);
        if (pair == '{{') {
          braceDepth++;
          i++;
          continue;
        }
        if (pair == '}}') {
          if (braceDepth > 0) braceDepth--;
          i++;
          continue;
        }
        if (pair == '[[') {
          bracketDepth++;
          i++;
          continue;
        }
        if (pair == ']]') {
          if (bracketDepth > 0) bracketDepth--;
          i++;
          continue;
        }
      }
      if (inner[i] == '|' && braceDepth == 0 && bracketDepth == 0) {
        parts.add(inner.substring(lastSplit, i));
        lastSplit = i + 1;
      }
    }
    parts.add(inner.substring(lastSplit));
    return parts;
  }

  static int _topLevelEqualsIndex(String arg) {
    var braceDepth = 0;
    var bracketDepth = 0;
    for (var i = 0; i < arg.length; i++) {
      if (i + 1 < arg.length) {
        final pair = arg.substring(i, i + 2);
        if (pair == '{{') {
          braceDepth++;
          i++;
          continue;
        }
        if (pair == '}}') {
          if (braceDepth > 0) braceDepth--;
          i++;
          continue;
        }
        if (pair == '[[') {
          bracketDepth++;
          i++;
          continue;
        }
        if (pair == ']]') {
          if (bracketDepth > 0) bracketDepth--;
          i++;
          continue;
        }
      }
      if (arg[i] == '=' && braceDepth == 0 && bracketDepth == 0) {
        return i;
      }
    }
    return -1;
  }

  static String _stripWikiLinks(String text) {
    var clean = text.replaceAllMapped(
      RegExp(r'\[\[[^\[\]\|]+\|([^\[\]]+)\]\]'),
      (m) => m.group(1) ?? '',
    );
    clean = clean.replaceAllMapped(
      RegExp(r'\[\[([^\[\]\#\|]+)(?:#[^\[\]]+)?\]\]'),
      (m) => m.group(1) ?? '',
    );
    return clean;
  }

  static String _cleanTranslationTerm(String raw) {
    if (raw.isEmpty) return '';
    var clean = raw;
    clean = clean.replaceAll(RegExp(r'<ref[^>]*>[\s\S]*?</ref>', caseSensitive: false), '');
    clean = clean.replaceAll(RegExp(r'<ref[^/>]*/>', caseSensitive: false), '');
    clean = clean.replaceAll(RegExp(r'<[^>]*>'), '');
    clean = _stripWikiLinks(clean);
    clean = clean.replaceAll(RegExp(r'\{\{[^\}]+\}\}'), '');
    clean = clean.replaceAll("'''", '').replaceAll("''", '');
    clean = clean.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean == '-' || clean == '?' || clean == '—' || clean == '…') {
      return '';
    }
    return clean;
  }

  static const Set<String> _posPreservingSubsections = {
    'translations',
    'traductions',
    'traductions à trier',
    'übersetzungen',
    'traducciones',
    'traduzioni',
    'traduções',
    'vertalingen',
    'översättningar',
    'traduceri',
    'tłumaczenia',
    'synonyms',
    'synonymes',
    'synonyme',
    'antonyms',
    'antonymes',
    'antonyme',
    'derived terms',
    'dérivés',
    'related terms',
    'apparentés',
    'usage notes',
    'notes',
    'conjugation',
    'conjugaison',
    'declension',
    'déclinaison',
  };

  /// Normalise un titre de catégorie grammaticale Wiktionary multi-éditions
  /// (`Verb`, `{{S|verbe|en}}`, `{{Wortart|Substantiv|Deutsch}}`, etc.) en code
  /// canonique (`verb`, `noun`, `adjective`, `adverb`, ...), ou `null`.
  static String? normalizePosHeading(String heading) {
    final cleaned = heading
        .toLowerCase()
        .replaceAll(RegExp(r'\s*\d+\s*$'), '')
        .trim();
    if (cleaned.isEmpty) return null;

    if (cleaned == 'verb' ||
        cleaned == 'verbe' ||
        cleaned == 'verbo' ||
        cleaned == 'werkwoord' ||
        cleaned == 'czasownik' ||
        cleaned.startsWith('verb ') ||
        cleaned.startsWith('verbe ')) {
      return 'verb';
    }
    if (cleaned == 'noun' ||
        cleaned == 'nom' ||
        cleaned == 'nom commun' ||
        cleaned == 'substantiv' ||
        cleaned == 'sustantivo' ||
        cleaned == 'sostantivo' ||
        cleaned == 'naamwoord' ||
        cleaned == 'rzeczownik' ||
        cleaned.startsWith('noun ') ||
        cleaned.startsWith('nom ')) {
      return 'noun';
    }
    if (cleaned == 'adjective' ||
        cleaned == 'adjectif' ||
        cleaned == 'adjektiv' ||
        cleaned == 'adjetivo' ||
        cleaned == 'aggettivo' ||
        cleaned == 'adjectivo' ||
        cleaned == 'bijvoeglijk naamwoord' ||
        cleaned == 'przymiotnik') {
      return 'adjective';
    }
    if (cleaned == 'adverb' ||
        cleaned == 'adverbe' ||
        cleaned == 'adverbio' ||
        cleaned == 'avverbio' ||
        cleaned == 'advérbio' ||
        cleaned == 'bijwoord' ||
        cleaned == 'przysłówek') {
      return 'adverb';
    }
    if (cleaned == 'pronoun' || cleaned == 'pronom' || cleaned == 'pronomen') {
      return 'pronoun';
    }
    if (cleaned == 'preposition' ||
        cleaned == 'préposition' ||
        cleaned == 'präposition') {
      return 'preposition';
    }
    if (cleaned == 'conjunction' ||
        cleaned == 'conjonction' ||
        cleaned == 'konjunktion') {
      return 'conjunction';
    }
    if (cleaned == 'interjection' || cleaned == 'interjektion') {
      return 'interjection';
    }
    return null;
  }

  /// Parse translations towards [targetLanguage] (la langue d'interface) from
  /// the learned-language section wikitext.
  ///
  /// Supporte les principaux modèles multi-éditions :
  /// - en.wiktionary : `{{t}}`, `{{t+}}`, `{{tt}}`, `{{tt+}}`, `{{t-check}}`, `{{t+check}}`
  /// - fr.wiktionary : `{{trad}}`, `{{trad+}}`, `{{trad-}}`
  /// - de.wiktionary : `{{Ü}}`, `{{Üt}}`
  /// - sv.wiktionary : `{{ö}}`, `{{ö+}}`
  /// Nettoie les liens `[[cible|affiché]]` / `[[mot]]`, ignore les paramètres
  /// nommés/qualifieurs (`tr=`, `g=`, `lit=`, `sc=`, etc.) et associe la
  /// catégorie grammaticale (`pos`) issue du titre englobant (`===Verb===`…).
  static List<WordTranslation> parseTranslations(
    String wikitext, {
    String targetLanguage = 'fr',
  }) {
    if (wikitext.isEmpty) return const [];
    final target = normalizeLanguage(targetLanguage);
    final seen = <String>{};
    final translations = <WordTranslation>[];

    final headingRegex = RegExp(r'^(={2,6})\s*(.+?)\s*={2,6}\s*$', multiLine: true);
    final matches = headingRegex.allMatches(wikitext).toList(growable: false);

    final slices = <({String text, String? pos})>[];
    if (matches.isEmpty) {
      slices.add((text: wikitext, pos: null));
    } else {
      if (matches.first.start > 0) {
        slices.add((text: wikitext.substring(0, matches.first.start), pos: null));
      }
      String? currentPos;
      for (var i = 0; i < matches.length; i++) {
        final m = matches[i];
        final level = (m.group(1) ?? '===').length;
        final rawHeading = m.group(2) ?? '';
        final normalizedHeading = _stripHeadingTemplates(rawHeading).toLowerCase();
        if (level == 2) {
          currentPos = null;
        } else {
          final maybePos = normalizePosHeading(normalizedHeading);
          if (maybePos != null) {
            currentPos = maybePos;
          } else if (!_posPreservingSubsections.any(
            (sub) =>
                normalizedHeading == sub || normalizedHeading.startsWith('$sub '),
          )) {
            currentPos = null;
          }
        }
        final end = i + 1 < matches.length ? matches[i + 1].start : wikitext.length;
        slices.add((text: wikitext.substring(m.end, end), pos: currentPos));
      }
    }

    for (final slice in slices) {
      for (final call in _extractTemplateCalls(slice.text, _translationTemplateNames)) {
        String? langArg;
        String? positionalTerm;
        String? namedTerm2;
        String? altTerm;
        var positionalCount = 0;

        for (final rawArg in call.args) {
          final eqIdx = _topLevelEqualsIndex(rawArg);
          if (eqIdx >= 0) {
            final key = rawArg.substring(0, eqIdx).trim().toLowerCase();
            final val = rawArg.substring(eqIdx + 1).trim();
            if (key == '1') {
              langArg = val;
            } else if (key == '2') {
              namedTerm2 = val;
            } else if (key == 'alt' || key == 'dif') {
              altTerm ??= val;
            }
            continue;
          }

          if (positionalCount == 0 && langArg == null) {
            langArg = rawArg.trim();
          } else if (positionalCount == 0 ||
              (positionalCount == 1 && langArg != null)) {
            positionalTerm ??= rawArg.trim();
          }
          positionalCount++;
        }

        if (langArg == null || normalizeLanguage(langArg) != target) continue;

        final candidateRaw = (namedTerm2 != null && namedTerm2.isNotEmpty)
            ? namedTerm2
            : ((positionalTerm != null && positionalTerm.isNotEmpty)
                ? positionalTerm
                : (altTerm ?? ''));
        final cleaned = _cleanTranslationTerm(candidateRaw);
        if (cleaned.isNotEmpty && seen.add('$cleaned\u0000${slice.pos ?? ''}')) {
          translations.add(
            WordTranslation(
              language: languageDisplayName(target),
              term: cleaned,
              pos: slice.pos,
            ),
          );
        }
      }
    }

    return translations;
  }

  /// Extrait les sous-pages `/Translations` référencées par
  /// `{{see translation subpage}}` ou `{{trans-see|...}}`.
  static List<String> extractTranslationSubpages(
    String wikitext, {
    required String baseTitle,
  }) {
    if (wikitext.isEmpty || baseTitle.trim().isEmpty) return const [];
    final subpages = <String>{};
    final calls = _extractTemplateCalls(
      wikitext,
      const {'see translation subpage', 'trans-see'},
    );

    String normalizeSubpage(String rawPage) {
      final withoutAnchor = rawPage.split('#').first.trim();
      if (withoutAnchor.isEmpty) return '';
      if (withoutAnchor.toLowerCase().endsWith('/translations')) {
        return withoutAnchor;
      }
      return '$withoutAnchor/Translations';
    }

    for (final call in calls) {
      if (call.name == 'see translation subpage') {
        String? explicitPage;
        for (final arg in call.args) {
          final eqIdx = _topLevelEqualsIndex(arg);
          if (eqIdx >= 0) {
            final key = arg.substring(0, eqIdx).trim().toLowerCase();
            final val = arg.substring(eqIdx + 1).trim();
            if (key == 'page' && val.isNotEmpty) {
              explicitPage = val;
              break;
            }
          }
        }
        final resolved = normalizeSubpage(explicitPage ?? baseTitle);
        if (resolved.isNotEmpty) subpages.add(resolved);
        continue;
      }

      // {{trans-see|...}}
      final positional = <String>[];
      String? namedPage;
      for (final arg in call.args) {
        final eqIdx = _topLevelEqualsIndex(arg);
        if (eqIdx >= 0) {
          final key = arg.substring(0, eqIdx).trim().toLowerCase();
          final val = arg.substring(eqIdx + 1).trim();
          if (key == 'page' && val.isNotEmpty) namedPage = val;
          continue;
        }
        final cleaned = _stripWikiLinks(arg).trim();
        if (cleaned.isNotEmpty) positional.add(cleaned);
      }

      if (namedPage != null) {
        final resolved = normalizeSubpage(namedPage);
        if (resolved.isNotEmpty) subpages.add(resolved);
      } else if (positional.length >= 2) {
        final resolved = normalizeSubpage(positional[1]);
        if (resolved.isNotEmpty) subpages.add(resolved);
      } else if (positional.length == 1) {
        final single = positional.first;
        if (single.toLowerCase().contains('/translations')) {
          final resolved = normalizeSubpage(single);
          if (resolved.isNotEmpty) subpages.add(resolved);
        } else {
          if (!single.contains(' ')) {
            final targetSub = normalizeSubpage(single);
            if (targetSub.isNotEmpty) subpages.add(targetSub);
          }
          final ownSub = normalizeSubpage(baseTitle);
          if (ownSub.isNotEmpty) subpages.add(ownSub);
        }
      } else {
        final ownSub = normalizeSubpage(baseTitle);
        if (ownSub.isNotEmpty) subpages.add(ownSub);
      }
    }

    return subpages.take(_maxSubpages).toList(growable: false);
  }

  /// Extrait un lemme cible depuis les modèles de flexion Wiktionary
  /// (`{{infl of|<lang>|<lemme>|...}}`, `{{plural of|...}}`,
  /// `{{past tense of|...}}`, `{{pluriel de|<lemme>|<lang>}}`, etc.).
  static String? extractInflectionLemma(
    String wikitext, {
    String language = 'en',
  }) {
    if (wikitext.isEmpty) return null;
    final lang = normalizeLanguage(language);
    final specificTemplates = <String>{
      '$lang-plural of',
      '$lang-past of',
      '$lang-third-person singular of',
      '$lang-ing form of',
      '$lang-comparative of',
      '$lang-superlative of',
    };
    final allowed = <String>{
      ..._langFirstInflectionTemplates,
      ..._directInflectionTemplates,
      ...specificTemplates,
    };

    for (final call in _extractTemplateCalls(wikitext, allowed)) {
      final positional = <String>[];
      String? named1;
      String? named2;
      for (final arg in call.args) {
        final eqIdx = _topLevelEqualsIndex(arg);
        if (eqIdx >= 0) {
          final key = arg.substring(0, eqIdx).trim().toLowerCase();
          final val = arg.substring(eqIdx + 1).trim();
          if (key == '1') named1 = val;
          if (key == '2') named2 = val;
          continue;
        }
        positional.add(arg.trim());
      }

      String? rawLemma;
      if (_langFirstInflectionTemplates.contains(call.name)) {
        final templateLang = named1 ?? (positional.isNotEmpty ? positional[0] : '');
        if (templateLang.isNotEmpty && normalizeLanguage(templateLang) != lang) {
          continue;
        }
        rawLemma = named2 ??
            (named1 != null
                ? (positional.isNotEmpty ? positional[0] : null)
                : (positional.length >= 2 ? positional[1] : null));
      } else {
        final first = named1 ?? (positional.isNotEmpty ? positional[0] : null);
        if (first != null && normalizeLanguage(first) == lang) {
          rawLemma = named2 ?? (positional.length >= 2 ? positional[1] : null);
        } else {
          rawLemma = first;
        }
      }

      if (rawLemma == null) continue;
      final cleanLemma = _cleanTranslationTerm(rawLemma.split('#').first).toLowerCase();
      if (cleanLemma.isNotEmpty) {
        return cleanLemma;
      }
    }
    return null;
  }

  /// Détecte les sens marqués désuets, archaïques ou dialectaux dans une
  /// définition Wiktionary, ex. « (UK, dialectal or obsolete) A grub or maggot ».
  static bool isMarkedObsolete(String definitionText) {
    return _obsoleteLabelRegExp.hasMatch(definitionText);
  }

  static final RegExp _obsoleteLabelRegExp = RegExp(
    r'\([a-zA-Z, \-]*\b(?:obsolete|archaic|dialect(?:al)?|dated|désuet|archaïque|vieilli|veraltet)\b[a-zA-Z, \-]*\)',
    caseSensitive: false,
  );

  static final RegExp _obsoleteTemplateRegExp = RegExp(
    r'\{\{(?:désuet|archaïque|vieilli|veraltet|obsolete|archaic)\b[^\}]*\}\}',
    caseSensitive: false,
  );

  /// Extrait des traductions depuis les lignes de définition (`# ...` ou
  /// `:[1] ...` en allemand) d'une section de l'édition Wiktionary de la
  /// langue d'interface (ex. `== {{langue|en}} ==` sur `fr.wiktionary.org`,
  /// `==French==` sur `en.wiktionary.org`).
  static List<WordTranslation> parseInterfaceDefinitions(
    String sectionWikitext, {
    required String targetLanguage,
  }) {
    if (sectionWikitext.isEmpty) return const [];
    final target = normalizeLanguage(targetLanguage);
    final currentSeen = <String>{};
    final obsoleteSeen = <String>{};
    final currentGlosses = <WordTranslation>[];
    final obsoleteGlosses = <WordTranslation>[];
    var inIgnoredSubsection = false;
    String? currentPos;

    for (final rawLine in sectionWikitext.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      final headingMatch = RegExp(r'^={3,5}\s*(.+?)\s*={3,5}$').firstMatch(line);
      if (headingMatch != null) {
        final rawHeading = headingMatch.group(1) ?? '';
        final normalizedHeading = _stripHeadingTemplates(rawHeading).toLowerCase();
        inIgnoredSubsection = _ignoredInterfaceSubsections.any(
          (ignored) => normalizedHeading == ignored || normalizedHeading.startsWith('$ignored '),
        );
        final maybePos = normalizePosHeading(normalizedHeading);
        if (maybePos != null) {
          currentPos = maybePos;
        } else if (inIgnoredSubsection) {
          currentPos = null;
        }
        continue;
      }

      if (inIgnoredSubsection) continue;

      String? defBody;
      final standardDef = RegExp(r'^#(?!\*|:|#|;)\s*(.+)$').firstMatch(line);
      if (standardDef != null) {
        defBody = standardDef.group(1);
      } else {
        final deDef = RegExp(r'^:\[\d+[a-z]?\]\s*(.+)$').firstMatch(line);
        if (deDef != null) {
          defBody = deDef.group(1);
        }
      }
      if (defBody == null) continue;

      // Ne jamais traiter une ligne purement flexionnelle comme une traduction.
      if (extractInflectionLemma(defBody, language: target) != null ||
          _extractInflectionTemplateOnly(defBody)) {
        continue;
      }

      final obsolete = isMarkedObsolete(defBody) || _obsoleteTemplateRegExp.hasMatch(defBody);
      final cleaned = _cleanInterfaceGloss(defBody);
      if (cleaned.isEmpty) continue;

      final key = '$cleaned\u0000${currentPos ?? ''}';
      final item = WordTranslation(
        language: languageDisplayName(target),
        term: cleaned,
        pos: currentPos,
      );
      if (obsolete) {
        if (obsoleteSeen.add(key)) obsoleteGlosses.add(item);
      } else {
        if (currentSeen.add(key)) currentGlosses.add(item);
      }
    }

    return currentGlosses.isNotEmpty ? currentGlosses : obsoleteGlosses;
  }

  static String _stripHeadingTemplates(String rawHeading) {
    // `{{S|étymologie}}` / `{{S|nom|en}}` / `{{Wortart|Verb|Deutsch}}`
    final sMatch = RegExp(
      r'\{\{(?:S|Wortart)\|([^\|\}]+)',
      caseSensitive: false,
    ).firstMatch(rawHeading);
    if (sMatch != null) return (sMatch.group(1) ?? '').trim();
    return cleanWikitext(rawHeading);
  }

  static bool _extractInflectionTemplateOnly(String defBody) {
    return RegExp(
      r'\{\{(?:[a-z]{2}-)?(?:infl of|inflection of|plural of|past tense of|simple past of|past participle of|present participle of|third-person singular of|comparative of|superlative of|pluriel de|féminin de|flexion de|lemmaverweis|grundformverweis)\b',
      caseSensitive: false,
    ).hasMatch(defBody);
  }

  static String _cleanInterfaceGloss(String rawBody) {
    var text = rawBody;
    text = text.replaceAll(RegExp(r'<ref[^>]*>[\s\S]*?</ref>', caseSensitive: false), '');
    text = text.replaceAll(RegExp(r'<ref[^/>]*/>', caseSensitive: false), '');
    text = text.replaceAll(RegExp(r'<[^>]*>'), '');

    // Remplacer {{lien|mot|lang}} (fr.wiktionary : le terme est en param 1).
    text = text.replaceAllMapped(
      RegExp(r'\{\{lien\|([^\|\}]+)(?:\|[^\}]*)?\}\}', caseSensitive: false),
      (m) => m.group(1) ?? '',
    );

    // Remplacer {{l|lang|mot}}, {{m|lang|mot}}.
    text = text.replaceAllMapped(
      RegExp(r'\{\{(?:l|m)\|[a-zA-Z\-]+\|([^\|\}]+)(?:\|[^\}]*)?\}\}', caseSensitive: false),
      (m) => m.group(1) ?? '',
    );

    // Supprimer les templates de registre/contexte/grammaire.
    for (final call in _extractTemplateCalls(text, _labelTemplateNames)) {
      final rawName = RegExp.escape(call.name);
      text = text.replaceFirst(RegExp(r'\{\{\s*' + rawName + r'(?:\|[^\}]*)?\}\}', caseSensitive: false), '');
    }

    text = _stripWikiLinks(text);
    text = text.replaceAll(RegExp(r'\{\{[^\}]+\}\}'), '');
    text = text.replaceAll("'''", '').replaceAll("''", '');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Retirer un éventuel préfixe parenthétique `(Familier) ...` s'il reste un terme après.
    final leadingParen = RegExp(r'^\([^\)]{1,40}\)\s*(.+)$').firstMatch(text);
    if (leadingParen != null) {
      final rest = (leadingParen.group(1) ?? '').trim();
      if (rest.isNotEmpty) text = rest;
    }

    text = text.replaceAll(RegExp(r'^[\s;.,:]+|[\s;.,:]+$'), '').trim();
    if (text == '-' || text == '?' || text == '—' || text == '…') return '';

    if (text.length > 200) {
      final clauseEnd = text.indexOf(RegExp(r'[;.]'));
      if (clauseEnd > 0 && clauseEnd <= 200) {
        text = text.substring(0, clauseEnd).trim();
      } else {
        text = '${text.substring(0, 197).trim()}...';
      }
    }
    return text;
  }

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

  static bool _isTransientStatus(int statusCode) =>
      statusCode == 429 || (statusCode >= 500 && statusCode < 600);

  static bool _isTransientDioError(DioException error, int? statusCode) {
    if (statusCode != null) return _isTransientStatus(statusCode);
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.connectionError;
  }

  Future<void> _sleepRetry(int attempt, String? retryAfterHeader) async {
    if (retryBaseDelay <= Duration.zero) return;
    var delay = retryBaseDelay * (1 << attempt);
    final seconds = int.tryParse(retryAfterHeader?.trim() ?? '');
    if (seconds != null && seconds > 0) {
      delay = Duration(milliseconds: (seconds * 1000).clamp(0, 3000));
    }
    await Future<void>.delayed(delay);
  }

  Future<Response<dynamic>?> _getWithRetry(
    String url, {
    Map<String, dynamic>? queryParameters,
    void Function()? onTransientFailure,
  }) async {
    for (var attempt = 0; attempt <= _maxRetries; attempt++) {
      try {
        final response = await _dio.get(url, queryParameters: queryParameters);
        final status = response.statusCode ?? 200;
        if (_isTransientStatus(status)) {
          if (attempt < _maxRetries) {
            await _sleepRetry(attempt, response.headers.value('retry-after'));
            continue;
          }
          onTransientFailure?.call();
          return null;
        }
        return response;
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        final transient = _isTransientDioError(e, status);
        if (transient && attempt < _maxRetries) {
          await _sleepRetry(attempt, e.response?.headers.value('retry-after'));
          continue;
        }
        if (transient) onTransientFailure?.call();
        return null;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Future<List<WordDefinition>> _fetchRestDefinitions(
    String pageTitle, {
    void Function()? onTransientFailure,
  }) async {
    final encoded = Uri.encodeComponent(pageTitle);
    final response = await _getWithRetry(
      '$baseRestUrl/page/definition/$encoded',
      onTransientFailure: onTransientFailure,
    );
    if (response != null &&
        response.statusCode == 200 &&
        response.data is Map<String, dynamic>) {
      return _parseRestDefinitions(response.data, languageCode: language);
    }
    return const [];
  }

  static String _capitalizeFirst(String term) {
    if (term.isEmpty) return term;
    return term[0].toUpperCase() + term.substring(1);
  }

  Future<({String title, String wikitext})?> _fetchSingleActionPage(
    String host,
    String pageTitle, {
    int redirectDepth = 0,
    void Function()? onTransientFailure,
  }) async {
    final response = await _getWithRetry(
      'https://$host/w/api.php',
      queryParameters: {
        'action': 'parse',
        'page': pageTitle,
        'prop': 'wikitext',
        'redirects': '1',
        'format': 'json',
        'origin': '*',
      },
      onTransientFailure: onTransientFailure,
    );
    if (response == null ||
        response.statusCode != 200 ||
        response.data is! Map<String, dynamic>) {
      return null;
    }

    final data = response.data as Map<String, dynamic>;
    if (data.containsKey('error')) return null;

    final parseObj = data['parse'];
    if (parseObj is! Map<String, dynamic> ||
        parseObj['wikitext'] is! Map<String, dynamic>) {
      return null;
    }
    final rawWikitext = parseObj['wikitext']['*'] as String? ?? '';
    if (rawWikitext.isEmpty) return null;

    final resolvedTitle = (parseObj['title'] as String?)?.trim();
    final title = (resolvedTitle != null && resolvedTitle.isNotEmpty)
        ? resolvedTitle
        : pageTitle;

    // Filet de sécurité si un #REDIRECT [[...]] brut est renvoyé malgré redirects=1.
    if (redirectDepth < 1) {
      final redirectMatch = RegExp(
        r'^\s*#REDIRECT\s*\[\[([^\|\]]+)',
        caseSensitive: false,
      ).firstMatch(rawWikitext);
      if (redirectMatch != null) {
        final target = (redirectMatch.group(1) ?? '').split('#').first.trim();
        if (target.isNotEmpty && target.toLowerCase() != pageTitle.toLowerCase()) {
          return _fetchSingleActionPage(
            host,
            target,
            redirectDepth: redirectDepth + 1,
            onTransientFailure: onTransientFailure,
          );
        }
      }
    }

    return (title: title, wikitext: rawWikitext);
  }

  Future<({String title, String wikitext})?> _fetchActionPageWithCaseFallback({
    required String host,
    required String term,
    required String learnedLanguage,
    void Function()? onTransientFailure,
  }) async {
    final primary = await _fetchSingleActionPage(
      host,
      term,
      onTransientFailure: onTransientFailure,
    );
    final cap = _capitalizeFirst(term);
    if (cap == term) return primary;

    if (primary == null) {
      return _fetchSingleActionPage(
        host,
        cap,
        onTransientFailure: onTransientFailure,
      );
    }

    // Si la page minuscule existe uniquement dans une autre langue (ex. un mot
    // français homographe sans section anglaise), tenter la variante capitalisée.
    final hasLevel2Heading =
        RegExp(r'^==[^=]', multiLine: true).hasMatch(primary.wikitext);
    if (hasLevel2Heading &&
        extractStrictSection(primary.wikitext, language: learnedLanguage) == null) {
      final capResult = await _fetchSingleActionPage(
        host,
        cap,
        onTransientFailure: onTransientFailure,
      );
      if (capResult != null) return capResult;
    }
    return primary;
  }

  Future<List<WordTranslation>> _fetchInterfaceEditionTranslations({
    required String term,
    required Set<String> visited,
    required int depth,
    void Function()? onTransientFailure,
  }) async {
    if (interfaceLanguage.isEmpty || interfaceLanguage == language) {
      return const [];
    }

    final page = await _fetchActionPageWithCaseFallback(
      host: editionHost(interfaceLanguage),
      term: term,
      learnedLanguage: language,
      onTransientFailure: onTransientFailure,
    );
    if (page == null) return const [];

    final section = extractStrictSection(page.wikitext, language: language);
    if (section == null || section.trim().isEmpty) return const [];

    final directTags = parseTranslations(
      section,
      targetLanguage: interfaceLanguage,
    );
    if (directTags.isNotEmpty) return directTags;

    final glosses = parseInterfaceDefinitions(
      section,
      targetLanguage: interfaceLanguage,
    );
    if (glosses.isNotEmpty) return glosses;

    if (depth < _maxInflectionDepth) {
      final lemma = extractInflectionLemma(section, language: language);
      if (lemma != null && lemma != term && !visited.contains(lemma)) {
        visited.add(lemma);
        return _fetchInterfaceEditionTranslations(
          term: lemma,
          visited: visited,
          depth: depth + 1,
          onTransientFailure: onTransientFailure,
        );
      }
    }
    return const [];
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

    return _fetchWordDetailsInternal(
      word,
      visited: <String>{word},
      depth: 0,
    );
  }

  Future<WordDetails> _fetchWordDetailsInternal(
    String word, {
    required Set<String> visited,
    required int depth,
  }) async {
    if (_cache.containsKey(word)) {
      return _cache[word]!;
    }

    var hadTransientFailure = false;
    void markTransientFailure() => hadTransientFailure = true;

    List<WordDefinition> definitions = await _fetchRestDefinitions(
      word,
      onTransientFailure: markTransientFailure,
    );
    String? etymology;
    List<String> synonyms = [];
    List<WordTranslation> translations = [];

    String? linguisticBridge = linguisticBridgeFor(
      word,
      interfaceLanguage: interfaceLanguage,
      learningLanguage: language,
    );

    final learnedHost = editionHost(language);
    final actionPage = await _fetchActionPageWithCaseFallback(
      host: learnedHost,
      term: word,
      learnedLanguage: language,
      onTransientFailure: markTransientFailure,
    );

    if (actionPage != null) {
      if (definitions.isEmpty && actionPage.title != word) {
        definitions = await _fetchRestDefinitions(
          actionPage.title,
          onTransientFailure: markTransientFailure,
        );
      }

      final learnedSection =
          extractSection(actionPage.wikitext, language: language);

      etymology = parseEtymology(learnedSection, language: language);
      synonyms = parseSynonyms(learnedSection, language: language);
      translations = parseTranslations(
        learnedSection,
        targetLanguage: interfaceLanguage,
      );

      linguisticBridge ??= extractLinguisticBridge(
        word,
        learnedSection,
        interfaceLanguage: interfaceLanguage,
        learningLanguage: language,
      );

      // 2b. Suivi des sous-pages /Translations ({{see translation subpage}}, {{trans-see}})
      if (translations.isEmpty) {
        final subpages = extractTranslationSubpages(
          learnedSection,
          baseTitle: actionPage.title,
        );
        for (final subpage in subpages) {
          final subResult = await _fetchSingleActionPage(
            learnedHost,
            subpage,
            onTransientFailure: markTransientFailure,
          );
          if (subResult == null) continue;
          final subSection =
              extractSection(subResult.wikitext, language: language);
          final subTrans = parseTranslations(
            subSection,
            targetLanguage: interfaceLanguage,
          );
          if (subTrans.isNotEmpty) {
            translations = subTrans;
            break;
          }
        }
      }

      // 2c. Suivi du lemme pour les formes fléchies ({{infl of}}, {{plural of}}, {{past tense of}}…)
      if ((translations.isEmpty || definitions.isEmpty) &&
          depth < _maxInflectionDepth) {
        final lemma = extractInflectionLemma(learnedSection, language: language);
        if (lemma != null && lemma != word && !visited.contains(lemma)) {
          visited.add(lemma);
          final lemmaDetails = await _fetchWordDetailsInternal(
            lemma,
            visited: visited,
            depth: depth + 1,
          );
          if (translations.isEmpty && lemmaDetails.translations.isNotEmpty) {
            translations = lemmaDetails.translations;
          }
          if (definitions.isEmpty && lemmaDetails.definitions.isNotEmpty) {
            definitions = lemmaDetails.definitions;
          }
        }
      }
    }

    // 3. Fallback inter-éditions : interroger l'édition de la langue d'interface
    if (translations.isEmpty) {
      translations = await _fetchInterfaceEditionTranslations(
        term: word,
        visited: Set<String>.from(visited),
        depth: depth,
        onTransientFailure: markTransientFailure,
      );
    }

    final result = WordDetails(
      term: word,
      definitions: definitions,
      etymology: etymology,
      synonyms: synonyms,
      translations: translations,
      linguisticBridge: linguisticBridge,
    );

    if (!result.isEmpty || (!hadTransientFailure && actionPage == null)) {
      _cache[word] = result;
    }
    return result;
  }

  static final RegExp _level2HeadingRegExp = RegExp(r'^==[^=]', multiLine: true);
  static final RegExp _rawRedirectRegExp = RegExp(
    r'^\s*#REDIRECT\s*\[\[([^\|\]]+)',
    caseSensitive: false,
  );

  static String? _extractRevisionWikitext(Map<String, dynamic> page) {
    final missing = page['missing'];
    if (missing == true || missing is String) return null;

    final revisions = page['revisions'];
    if (revisions is! List || revisions.isEmpty) return null;
    final firstRev = revisions.first;
    if (firstRev is! Map<String, dynamic>) return null;

    final slots = firstRev['slots'];
    if (slots is Map<String, dynamic>) {
      final mainSlot = slots['main'];
      if (mainSlot is Map<String, dynamic>) {
        final content =
            (mainSlot['*'] as String?) ?? (mainSlot['content'] as String?);
        if (content != null && content.isNotEmpty) return content;
      }
    }

    final legacy =
        (firstRev['*'] as String?) ?? (firstRev['content'] as String?);
    return (legacy != null && legacy.isNotEmpty) ? legacy : null;
  }

  Future<Map<String, ({String title, String wikitext})>> _fetchQueryPagesChunk(
    String host,
    List<String> titles, {
    void Function()? onTransientFailure,
  }) async {
    if (titles.isEmpty) return const {};
    final response = await _getWithRetry(
      'https://$host/w/api.php',
      queryParameters: {
        'action': 'query',
        'prop': 'revisions',
        'rvprop': 'content',
        'rvslots': 'main',
        'redirects': '1',
        'titles': titles.join('|'),
        'format': 'json',
        'origin': '*',
      },
      onTransientFailure: onTransientFailure,
    );
    if (response == null ||
        response.statusCode != 200 ||
        response.data is! Map<String, dynamic>) {
      return const {};
    }

    final data = response.data as Map<String, dynamic>;
    final query = data['query'];
    if (query is! Map<String, dynamic>) return const {};

    final normalizedMap = <String, String>{};
    final normalizedList = query['normalized'];
    if (normalizedList is List) {
      for (final item in normalizedList) {
        if (item is Map<String, dynamic>) {
          final from = item['from'] as String?;
          final to = item['to'] as String?;
          if (from != null && to != null) {
            normalizedMap[from] = to;
          }
        }
      }
    }

    final redirectMap = <String, String>{};
    final redirectsList = query['redirects'];
    if (redirectsList is List) {
      for (final item in redirectsList) {
        if (item is Map<String, dynamic>) {
          final from = item['from'] as String?;
          final to = item['to'] as String?;
          if (from != null && to != null) {
            redirectMap[from] = to;
          }
        }
      }
    }

    final pagesByTitle = <String, ({String title, String wikitext})>{};
    final rawPages = query['pages'];
    final Iterable<dynamic> pageEntries;
    if (rawPages is Map<String, dynamic>) {
      pageEntries = rawPages.values;
    } else if (rawPages is List) {
      pageEntries = rawPages;
    } else {
      return const {};
    }

    for (final rawPage in pageEntries) {
      if (rawPage is! Map<String, dynamic>) continue;
      final title = (rawPage['title'] as String?)?.trim() ?? '';
      if (title.isEmpty) continue;
      final wikitext = _extractRevisionWikitext(rawPage);
      if (wikitext == null || wikitext.isEmpty) continue;
      pagesByTitle[title] = (title: title, wikitext: wikitext);
    }

    final resolved = <String, ({String title, String wikitext})>{};
    for (final requested in titles) {
      var current = normalizedMap[requested] ?? requested;
      final visited = <String>{current};
      while (redirectMap.containsKey(current)) {
        final next = redirectMap[current]!;
        if (!visited.add(next)) break;
        current = next;
      }
      final page = pagesByTitle[current] ?? pagesByTitle[requested];
      if (page != null) {
        resolved[requested] = page;
      }
    }
    return resolved;
  }

  Future<Map<String, ({String title, String wikitext})>> _fetchQueryPagesBatch(
    String host,
    List<String> titles, {
    int chunkSize = maxBatchTitles,
    int redirectDepth = 0,
    void Function()? onTransientFailure,
  }) async {
    final unique = <String>[];
    final seen = <String>{};
    for (final t in titles) {
      final trimmed = t.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        unique.add(trimmed);
      }
    }
    if (unique.isEmpty) return const {};

    final size = chunkSize.clamp(1, maxBatchTitles);
    final result = <String, ({String title, String wikitext})>{};

    for (var i = 0; i < unique.length; i += size) {
      final end = (i + size < unique.length) ? i + size : unique.length;
      final chunk = unique.sublist(i, end);
      final chunkPages = await _fetchQueryPagesChunk(
        host,
        chunk,
        onTransientFailure: onTransientFailure,
      );
      result.addAll(chunkPages);
    }

    if (redirectDepth < 1 && result.isNotEmpty) {
      final rawRedirectTargets = <String, String>{};
      for (final entry in result.entries) {
        final match = _rawRedirectRegExp.firstMatch(entry.value.wikitext);
        if (match == null) continue;
        final target = (match.group(1) ?? '').split('#').first.trim();
        if (target.isNotEmpty &&
            target.toLowerCase() != entry.key.toLowerCase()) {
          rawRedirectTargets[entry.key] = target;
        }
      }
      if (rawRedirectTargets.isNotEmpty) {
        final redirected = await _fetchQueryPagesBatch(
          host,
          rawRedirectTargets.values.toList(growable: false),
          chunkSize: size,
          redirectDepth: redirectDepth + 1,
          onTransientFailure: onTransientFailure,
        );
        for (final entry in rawRedirectTargets.entries) {
          final targetPage = redirected[entry.value];
          if (targetPage != null) {
            result[entry.key] = targetPage;
          }
        }
      }
    }

    return result;
  }

  Future<Map<String, ({String title, String wikitext})>>
      _fetchQueryPagesWithCaseFallback(
    String host,
    List<String> terms, {
    required String learnedLanguage,
    required int chunkSize,
    void Function()? onTransientFailure,
  }) async {
    final primaryPages = await _fetchQueryPagesBatch(
      host,
      terms,
      chunkSize: chunkSize,
      onTransientFailure: onTransientFailure,
    );

    final capFallbackByTerm = <String, String>{};
    for (final term in terms) {
      final cap = _capitalizeFirst(term);
      if (cap == term) continue;
      final primary = primaryPages[term];
      if (primary == null) {
        capFallbackByTerm[term] = cap;
        continue;
      }
      if (_level2HeadingRegExp.hasMatch(primary.wikitext) &&
          extractStrictSection(primary.wikitext, language: learnedLanguage) ==
              null) {
        capFallbackByTerm[term] = cap;
      }
    }

    if (capFallbackByTerm.isNotEmpty) {
      final capPages = await _fetchQueryPagesBatch(
        host,
        capFallbackByTerm.values.toList(growable: false),
        chunkSize: chunkSize,
        onTransientFailure: onTransientFailure,
      );
      for (final entry in capFallbackByTerm.entries) {
        final capPage = capPages[entry.value];
        if (capPage != null) {
          primaryPages[entry.key] = capPage;
        }
      }
    }

    return primaryPages;
  }

  /// Résout en batch les traductions de [terms] via MediaWiki `action=query`
  /// (jusqu'à [maxBatchTitles] titres par requête HTTP, sans aucun appel REST
  /// `/api/rest_v1/page/definition/`).
  ///
  /// Supporte la mise en cache, le fallback majuscule, les sous-pages
  /// `/Translations`, la redirection de lemme (`{{infl of}}`, `{{plural of}}`…),
  /// le fallback inter-éditions ([interfaceLanguage]) et le retry/backoff sur
  /// 429/5xx/timeout.
  Future<Map<String, List<WordTranslation>>> fetchTranslationsBatch(
    List<String> terms, {
    int batchSize = maxBatchTitles,
  }) async {
    final normalizedTerms = <String>[];
    final seenTerms = <String>{};
    for (final raw in terms) {
      final clean = raw.trim().toLowerCase();
      if (clean.isNotEmpty && seenTerms.add(clean)) {
        normalizedTerms.add(clean);
      }
    }
    if (normalizedTerms.isEmpty) return const {};

    final chunkSize = batchSize.clamp(1, maxBatchTitles);
    final results = <String, List<WordTranslation>>{};
    final missing = <String>[];

    for (final term in normalizedTerms) {
      final fullCached = _cache[term];
      if (fullCached != null) {
        results[term] = fullCached.translations;
        continue;
      }
      final transCached = _translationsCache[term];
      if (transCached != null) {
        results[term] = transCached;
        continue;
      }
      missing.add(term);
    }

    if (missing.isEmpty) return results;

    var hadTransientFailure = false;
    void markTransientFailure() => hadTransientFailure = true;

    final resolved = <String, List<WordTranslation>>{};
    final learnedHost = editionHost(language);

    // 1. Requête batch principale sur l'édition de la langue apprise.
    final learnedPages = await _fetchQueryPagesWithCaseFallback(
      learnedHost,
      missing,
      learnedLanguage: language,
      chunkSize: chunkSize,
      onTransientFailure: markTransientFailure,
    );

    final termSubpages = <String, List<String>>{};
    final subpagesToFetch = <String>{};
    final termLemmas = <String, String>{};
    final lemmasToFetch = <String>{};

    for (final term in missing) {
      final page = learnedPages[term];
      if (page == null) continue;

      final learnedSection = extractSection(page.wikitext, language: language);
      final direct = parseTranslations(
        learnedSection,
        targetLanguage: interfaceLanguage,
      );
      if (direct.isNotEmpty) {
        resolved[term] = direct;
        continue;
      }

      final subpages = extractTranslationSubpages(
        learnedSection,
        baseTitle: page.title,
      );
      if (subpages.isNotEmpty) {
        termSubpages[term] = subpages;
        subpagesToFetch.addAll(subpages);
      }

      final lemma = extractInflectionLemma(learnedSection, language: language);
      if (lemma != null && lemma != term) {
        termLemmas[term] = lemma;
        if (results.containsKey(lemma)) {
          final cachedLemmaTrans = results[lemma]!;
          if (cachedLemmaTrans.isNotEmpty) {
            resolved[term] = cachedLemmaTrans;
          }
        } else if (_cache.containsKey(lemma)) {
          final cached = _cache[lemma]!.translations;
          if (cached.isNotEmpty) resolved[term] = cached;
        } else if (_translationsCache.containsKey(lemma)) {
          final cached = _translationsCache[lemma]!;
          if (cached.isNotEmpty) resolved[term] = cached;
        } else if (!resolved.containsKey(lemma)) {
          lemmasToFetch.add(lemma);
        }
      }
    }

    // 2. Sous-pages /Translations en batch.
    if (subpagesToFetch.isNotEmpty) {
      final subPages = await _fetchQueryPagesBatch(
        learnedHost,
        subpagesToFetch.toList(growable: false),
        chunkSize: chunkSize,
        onTransientFailure: markTransientFailure,
      );
      for (final entry in termSubpages.entries) {
        if (resolved.containsKey(entry.key)) continue;
        for (final subTitle in entry.value) {
          final subPage = subPages[subTitle];
          if (subPage == null) continue;
          final subSection = extractSection(
            subPage.wikitext,
            language: language,
          );
          final subTrans = parseTranslations(
            subSection,
            targetLanguage: interfaceLanguage,
          );
          if (subTrans.isNotEmpty) {
            resolved[entry.key] = subTrans;
            break;
          }
        }
      }
    }

    // 3. Lemmes flexionnels (ex. made -> make, children -> child) en batch.
    final unresolvedWithLemma = termLemmas.entries
        .where((e) => !resolved.containsKey(e.key))
        .toList(growable: false);
    if (unresolvedWithLemma.isNotEmpty) {
      // Inclure les lemmes déjà présents dans `missing` déjà résolus plus haut.
      for (final entry in unresolvedWithLemma) {
        final already = resolved[entry.value];
        if (already != null && already.isNotEmpty) {
          resolved[entry.key] = already;
        }
      }

      final missingLemmas = lemmasToFetch
          .where((l) => !resolved.containsKey(l) && !learnedPages.containsKey(l))
          .toList(growable: false);

      if (missingLemmas.isNotEmpty) {
        final lemmaPages = await _fetchQueryPagesWithCaseFallback(
          learnedHost,
          missingLemmas,
          learnedLanguage: language,
          chunkSize: chunkSize,
          onTransientFailure: markTransientFailure,
        );

        final lemmaSubpages = <String, List<String>>{};
        final lemmaSubpagesToFetch = <String>{};

        for (final lemma in missingLemmas) {
          final page = lemmaPages[lemma];
          if (page == null) continue;
          final section = extractSection(page.wikitext, language: language);
          final direct = parseTranslations(
            section,
            targetLanguage: interfaceLanguage,
          );
          if (direct.isNotEmpty) {
            resolved[lemma] = direct;
            if (!hadTransientFailure) _translationsCache[lemma] = direct;
            continue;
          }
          final subpages = extractTranslationSubpages(
            section,
            baseTitle: page.title,
          );
          if (subpages.isNotEmpty) {
            lemmaSubpages[lemma] = subpages;
            lemmaSubpagesToFetch.addAll(subpages);
          }
        }

        if (lemmaSubpagesToFetch.isNotEmpty) {
          final subPages = await _fetchQueryPagesBatch(
            learnedHost,
            lemmaSubpagesToFetch.toList(growable: false),
            chunkSize: chunkSize,
            onTransientFailure: markTransientFailure,
          );
          for (final entry in lemmaSubpages.entries) {
            for (final subTitle in entry.value) {
              final subPage = subPages[subTitle];
              if (subPage == null) continue;
              final subSection = extractSection(
                subPage.wikitext,
                language: language,
              );
              final subTrans = parseTranslations(
                subSection,
                targetLanguage: interfaceLanguage,
              );
              if (subTrans.isNotEmpty) {
                resolved[entry.key] = subTrans;
                if (!hadTransientFailure) _translationsCache[entry.key] = subTrans;
                break;
              }
            }
          }
        }
      }

      for (final entry in unresolvedWithLemma) {
        if (resolved.containsKey(entry.key)) continue;
        final lemmaTrans = resolved[entry.value];
        if (lemmaTrans != null && lemmaTrans.isNotEmpty) {
          resolved[entry.key] = lemmaTrans;
        }
      }
    }

    // 4. Fallback inter-éditions en batch (édition de la langue d'interface).
    final stillUnresolved = missing
        .where((t) => !resolved.containsKey(t))
        .toList(growable: false);
    if (stillUnresolved.isNotEmpty &&
        interfaceLanguage.isNotEmpty &&
        interfaceLanguage != language) {
      final interfaceHost = editionHost(interfaceLanguage);
      final interfacePages = await _fetchQueryPagesWithCaseFallback(
        interfaceHost,
        stillUnresolved,
        learnedLanguage: language,
        chunkSize: chunkSize,
        onTransientFailure: markTransientFailure,
      );

      final interfaceTermLemmas = <String, String>{};
      final interfaceLemmasToFetch = <String>{};

      for (final term in stillUnresolved) {
        final page = interfacePages[term];
        if (page == null) continue;
        final section = extractStrictSection(page.wikitext, language: language);
        if (section == null || section.trim().isEmpty) continue;

        final directTags = parseTranslations(
          section,
          targetLanguage: interfaceLanguage,
        );
        if (directTags.isNotEmpty) {
          resolved[term] = directTags;
          continue;
        }

        final glosses = parseInterfaceDefinitions(
          section,
          targetLanguage: interfaceLanguage,
        );
        if (glosses.isNotEmpty) {
          resolved[term] = glosses;
          continue;
        }

        final lemma = extractInflectionLemma(section, language: language);
        if (lemma != null && lemma != term) {
          interfaceTermLemmas[term] = lemma;
          interfaceLemmasToFetch.add(lemma);
        }
      }

      if (interfaceLemmasToFetch.isNotEmpty) {
        final lemmaPages = await _fetchQueryPagesWithCaseFallback(
          interfaceHost,
          interfaceLemmasToFetch.toList(growable: false),
          learnedLanguage: language,
          chunkSize: chunkSize,
          onTransientFailure: markTransientFailure,
        );
        for (final entry in interfaceTermLemmas.entries) {
          if (resolved.containsKey(entry.key)) continue;
          final page = lemmaPages[entry.value];
          if (page == null) continue;
          final section = extractStrictSection(
            page.wikitext,
            language: language,
          );
          if (section == null || section.trim().isEmpty) continue;

          final directTags = parseTranslations(
            section,
            targetLanguage: interfaceLanguage,
          );
          if (directTags.isNotEmpty) {
            resolved[entry.key] = directTags;
            continue;
          }
          final glosses = parseInterfaceDefinitions(
            section,
            targetLanguage: interfaceLanguage,
          );
          if (glosses.isNotEmpty) {
            resolved[entry.key] = glosses;
          }
        }
      }
    }

    // 5. Finalisation et mise en cache.
    for (final term in missing) {
      final trans = resolved[term] ?? const <WordTranslation>[];
      results[term] = trans;
      if (trans.isNotEmpty || !hadTransientFailure) {
        _translationsCache[term] = trans;
      }
    }

    return results;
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
    _translationsCache.clear();
  }
}
