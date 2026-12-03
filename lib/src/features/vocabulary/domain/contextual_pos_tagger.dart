/// Inférence légère et déterministe de la catégorie grammaticale (POS :
/// `'verb'`, `'noun'`, `'adjective'`, `'adverb'`) d'un mot dans une phrase
/// Tatoeba, ainsi que score de correspondance avec la phrase traduite cible.
class ContextualPosTagger {
  const ContextualPosTagger._();

  static final RegExp _scanRegex = RegExp(
    r'[.,;:!?…]+|[^\s.,;:!?…()\[\]{}«»"“”„—–/\\]+',
  );
  static final RegExp _punctRegex = RegExp(r'^[.,;:!?…]+$');

  static const Set<String> _enModals = {
    'can',
    'could',
    'will',
    'would',
    'shall',
    'should',
    'may',
    'might',
    'must',
    'do',
    'does',
    'did',
    "don't",
    "doesn't",
    "didn't",
    "won't",
    "can't",
    'cannot',
    "couldn't",
    "wouldn't",
    "shouldn't",
    "mustn't",
    "shan't",
    "needn't",
    "let's",
    'let',
  };

  static const Set<String> _enAdverbsBetweenAuxAndVerb = {
    'not',
    'never',
    'always',
    'often',
    'sometimes',
    'usually',
    'just',
    'really',
    'still',
    'already',
    'also',
    'soon',
    'probably',
    'definitely',
    'rarely',
    'seldom',
    'quickly',
    'slowly',
  };

  static const Set<String> _enSubjectPronounsPluralOrFirst = {
    'i',
    'you',
    'we',
    'they',
  };

  static const Set<String> _enSubjectPronouns3sg = {'he', 'she', 'it'};

  static const Set<String> _enBeForms = {
    'am',
    'is',
    'are',
    'was',
    'were',
    'be',
    'been',
    'being',
  };

  static const Set<String> _enDeterminers = {
    'the',
    'a',
    'an',
    'this',
    'that',
    'these',
    'those',
    'my',
    'your',
    'his',
    'her',
    'its',
    'our',
    'their',
    'some',
    'any',
    'no',
    'every',
    'each',
    'many',
    'few',
    'several',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
    'ten',
  };

  static const Set<String> _enMotionBeforeTo = {
    'go',
    'goes',
    'went',
    'gone',
    'going',
    'come',
    'comes',
    'came',
    'coming',
    'walk',
    'walks',
    'walked',
    'run',
    'runs',
    'ran',
    'drive',
    'drives',
    'drove',
    'travel',
    'traveled',
    'travelled',
    'return',
    'returns',
    'returned',
    'move',
    'moves',
    'moved',
    'listen',
    'listens',
    'listened',
    'look',
    'looks',
    'looked',
    'talk',
    'talks',
    'talked',
    'speak',
    'speaks',
    'spoke',
    'spoken',
    'belong',
    'belongs',
    'belonged',
    'way',
    'road',
    'street',
    'close',
    'next',
    'near',
    'back',
    'up',
    'down',
  };

  static const Set<String> _enInfinitiveTriggers = {
    'want',
    'wants',
    'wanted',
    'need',
    'needs',
    'needed',
    'try',
    'tries',
    'tried',
    'like',
    'likes',
    'liked',
    'love',
    'loves',
    'loved',
    'hate',
    'hates',
    'hated',
    'prefer',
    'prefers',
    'preferred',
    'have',
    'has',
    'had',
    'used',
    'ought',
    'able',
    'ready',
    'happy',
    'glad',
    'hard',
    'difficult',
    'easy',
    'important',
    'possible',
    'how',
    'what',
    'where',
    'when',
    'learn',
    'learns',
    'learned',
    'start',
    'starts',
    'started',
    'begin',
    'begins',
    'began',
    'stop',
    'stops',
    'stopped',
    'continue',
    'decide',
    'decides',
    'decided',
    'plan',
    'plans',
    'planned',
    'hope',
    'hopes',
    'hoped',
    'wish',
    'wishes',
    'wished',
    'expect',
    'expects',
    'expected',
    'promise',
    'promises',
    'promised',
    'agree',
    'agrees',
    'agreed',
    'refuse',
    'refuses',
    'refused',
    'forget',
    'forgets',
    'forgot',
    'remember',
    'remembers',
    'remembered',
    'seem',
    'seems',
    'seemed',
    'going',
  };

  static const Set<String> _enObjectPronouns = {
    'me',
    'you',
    'him',
    'her',
    'us',
    'them',
    'it',
    'this',
    'that',
    'these',
    'those',
    'yourself',
    'yourselves',
  };

  static const Set<String> _enFollowingNounStop = {
    'is',
    'are',
    'was',
    'were',
    'has',
    'have',
    'had',
    'can',
    'could',
    'will',
    'would',
    'should',
    'must',
    'may',
    'might',
    'do',
    'does',
    'did',
    'in',
    'on',
    'at',
    'of',
    'to',
    'for',
    'with',
    'from',
    'by',
    'about',
    'into',
    'over',
    'under',
    'after',
    'before',
    'during',
    'without',
    'through',
    'and',
    'or',
    'but',
    'so',
    'because',
    'if',
    'when',
    'while',
    'that',
    'which',
    'who',
  };

  static const Set<String> _enAdjIntensifiers = {
    'very',
    'quite',
    'too',
    'extremely',
    'fairly',
    'pretty',
  };

  static const Map<String, Set<String>> _langSubjectPronouns = {
    'fr': {'je', "j'", 'tu', 'il', 'elle', 'on', 'nous', 'vous', 'ils', 'elles'},
    'es': {'yo', 'tú', 'tu', 'él', 'ella', 'usted', 'nosotros', 'nosotras', 'ellos', 'ellas', 'ustedes'},
    'de': {'ich', 'du', 'er', 'sie', 'es', 'wir', 'ihr'},
    'it': {'io', 'tu', 'lui', 'lei', 'noi', 'voi', 'loro'},
    'pt': {'eu', 'tu', 'ele', 'ela', 'nós', 'nos', 'eles', 'elas', 'você', 'vocês'},
    'ro': {'eu', 'tu', 'el', 'ea', 'noi', 'voi', 'ei', 'ele'},
    'nl': {'ik', 'jij', 'je', 'hij', 'zij', 'ze', 'wij', 'we', 'jullie'},
    'sv': {'jag', 'du', 'han', 'hon', 'den', 'det', 'vi', 'ni', 'de'},
  };

  static const Map<String, Set<String>> _langDeterminers = {
    'fr': {'le', 'la', 'les', 'un', 'une', 'des', 'du', 'au', 'aux', 'ce', 'cet', 'cette', 'ces', 'mon', 'ma', 'mes', 'ton', 'ta', 'tes', 'son', 'sa', 'ses', 'notre', 'votre', 'leur', 'leurs'},
    'es': {'el', 'la', 'los', 'las', 'un', 'una', 'unos', 'unas', 'este', 'esta', 'estos', 'estas', 'mi', 'tu', 'su', 'mis', 'tus', 'sus'},
    'de': {'der', 'die', 'das', 'den', 'dem', 'des', 'ein', 'eine', 'einen', 'einem', 'einer', 'eines', 'mein', 'meine', 'dein', 'deine', 'sein', 'seine', 'ihr', 'ihre', 'unser', 'unsere'},
    'it': {'il', 'lo', 'la', 'i', 'gli', 'le', 'un', 'uno', 'una', 'questo', 'questa', 'mio', 'mia', 'tuo', 'tua', 'suo', 'sua'},
    'pt': {'o', 'a', 'os', 'as', 'um', 'uma', 'uns', 'umas', 'este', 'esta', 'meu', 'minha', 'seu', 'sua'},
    'ro': {'un', 'o', 'niște', 'acest', 'această', 'acesta', 'aceasta'},
    'nl': {'de', 'het', 'een', 'deze', 'die', 'dit', 'dat', 'mijn', 'jouw', 'zijn', 'haar', 'ons', 'onze'},
    'sv': {'en', 'ett', 'den', 'det', 'de', 'min', 'mitt', 'mina', 'din', 'ditt', 'dina', 'sin', 'sitt', 'sina'},
  };

  /// Infère la nature grammaticale probable de [token] dans [sentence]
  /// (`'verb'`, `'noun'`, `'adjective'`, `'adverb'`, ou `null` si ambigu).
  static String? inferPosInSentence({
    required String sentence,
    required String token,
    String language = 'en',
    String? lemma,
  }) {
    final target = token.trim().toLowerCase();
    if (sentence.isEmpty || target.isEmpty) return null;

    final lang = language.trim().toLowerCase().split('-').first;
    final cleanSentence = sentence.replaceAll(RegExp(r"[’‘ʼ]"), "'");
    final rawTokens = <String>[];
    for (final m in _scanRegex.allMatches(cleanSentence)) {
      rawTokens.add(m.group(0)!);
    }
    if (rawTokens.isEmpty) return null;

    var idx = -1;
    for (var i = 0; i < rawTokens.length; i++) {
      final cleaned = _normalizeToken(rawTokens[i]);
      if (cleaned == target) {
        idx = i;
        break;
      }
    }
    if (idx < 0) return null;

    final prev1 = idx > 0 ? rawTokens[idx - 1].toLowerCase() : null;
    final prev2 = idx > 1 ? rawTokens[idx - 2].toLowerCase() : null;
    final next1 = idx + 1 < rawTokens.length ? rawTokens[idx + 1].toLowerCase() : null;
    final isAtClauseStart =
        idx == 0 || (prev1 != null && _punctRegex.hasMatch(prev1));
    final nextIsClauseEndOrBoundary =
        next1 == null || _punctRegex.hasMatch(next1);

    if (lang == 'en') {
      return _inferEnglish(
        target: target,
        lemma: lemma?.trim().toLowerCase(),
        prev1: prev1,
        prev2: prev2,
        next1: next1,
        isAtClauseStart: isAtClauseStart,
        nextIsClauseEndOrBoundary: nextIsClauseEndOrBoundary,
      );
    }

    return _inferNonEnglish(
      lang: lang,
      target: target,
      lemma: lemma?.trim().toLowerCase(),
      prev1: prev1,
      next1: next1,
      nextIsClauseEndOrBoundary: nextIsClauseEndOrBoundary,
    );
  }

  static String? _inferEnglish({
    required String target,
    required String? lemma,
    required String? prev1,
    required String? prev2,
    required String? next1,
    required bool isAtClauseStart,
    required bool nextIsClauseEndOrBoundary,
  }) {
    final prev1Clean = prev1 == null ? null : _stripContractionHead(prev1);

    // 1. Modaux / auxiliaires + (adverbe)? + verbe
    if (prev1 != null && _enModals.contains(prev1)) {
      return 'verb';
    }
    if (prev1 != null &&
        _enAdverbsBetweenAuxAndVerb.contains(prev1) &&
        prev2 != null &&
        _enModals.contains(prev2)) {
      return 'verb';
    }
    if (prev1 == 'please' && !nextIsClauseEndOrBoundary) {
      return 'verb';
    }

    // 2. Infinitif `to + verbe` (hors `go to school` / `listen to music`)
    if (prev1 == 'to') {
      if (prev2 != null && _enInfinitiveTriggers.contains(prev2)) {
        return 'verb';
      }
      if (prev2 == null || _punctRegex.hasMatch(prev2)) {
        return 'verb';
      }
      if (!_enMotionBeforeTo.contains(prev2)) {
        // Ex. "ready to help", "a plan to watch", "need to work":
        // éviter les mots purement nominaux évidents? Les triggers couvrent déjà
        // l'immense majorité des infinitifs ; pour "easy/good/nice/way/time to X"
        if (next1 != null &&
            (_enObjectPronouns.contains(next1) ||
                _enDeterminers.contains(next1))) {
          return 'verb';
        }
      }
    }

    // 3. Progressif `-ing` après `be` ou suivi d'un objet / pronom
    if (lemma != null &&
        lemma != target &&
        target.endsWith('ing') &&
        ((prev1 != null && _enBeForms.contains(prev1)) ||
            (prev1Clean != null && _enBeForms.contains(prev1Clean)) ||
            (next1 != null &&
                (_enObjectPronouns.contains(next1) ||
                    _enDeterminers.contains(next1))))) {
      return 'verb';
    }

    // 4. Prétérit `-ed` avec sujet ou `have/has/had` (sans déterminant devant)
    if (lemma != null &&
        lemma != target &&
        target.endsWith('ed') &&
        prev1 != null &&
        !_enDeterminers.contains(prev1) &&
        (_enSubjectPronounsPluralOrFirst.contains(prev1) ||
            _enSubjectPronouns3sg.contains(prev1) ||
            prev1 == 'have' ||
            prev1 == 'has' ||
            prev1 == 'had' ||
            (next1 != null &&
                (_enObjectPronouns.contains(next1) ||
                    _enDeterminers.contains(next1))))) {
      return 'verb';
    }

    // 5. Pronom sujet direct `I / you / we / they (+ adv) + verbe`
    final subjectTrigger = prev1 != null &&
        _enSubjectPronounsPluralOrFirst.contains(prev1);
    final subjectWithAdverb = prev1 != null &&
        _enAdverbsBetweenAuxAndVerb.contains(prev1) &&
        prev2 != null &&
        _enSubjectPronounsPluralOrFirst.contains(prev2);
    if ((subjectTrigger || subjectWithAdverb) && !target.endsWith('s')) {
      return 'verb';
    }

    // 6. 3e personne du singulier `he / she / it + verbe-s`
    if (prev1 != null &&
        _enSubjectPronouns3sg.contains(prev1) &&
        lemma != null &&
        lemma != target &&
        target.endsWith('s')) {
      return 'verb';
    }

    // 7. Impératif en début de phrase suivi d'un complément objet / déterminant
    if (isAtClauseStart &&
        next1 != null &&
        (_enObjectPronouns.contains(next1) || _enDeterminers.contains(next1)) &&
        !_enDeterminers.contains(target) &&
        !_enSubjectPronounsPluralOrFirst.contains(target) &&
        !_enSubjectPronouns3sg.contains(target)) {
      return 'verb';
    }

    // 8. Déterminant / possessif + NOM (suivi de ponctuation, verbe, prép, conj)
    if (prev1 != null &&
        _enDeterminers.contains(prev1) &&
        (nextIsClauseEndOrBoundary ||
            _enFollowingNounStop.contains(next1) ||
            (next1 != null && next1.length >= 4 && next1.endsWith('ed')))) {
      return 'noun';
    }

    // 9. Intensificateur + adjectif (`very happy`, `quite light`)
    if (prev1 != null &&
        _enAdjIntensifiers.contains(prev1) &&
        !target.endsWith('ly') &&
        target != 'much' &&
        target != 'many' &&
        target != 'well' &&
        target != 'fast' &&
        target != 'hard' &&
        target != 'soon' &&
        target != 'often' &&
        target != 'far') {
      return 'adjective';
    }

    return null;
  }

  static String? _inferNonEnglish({
    required String lang,
    required String target,
    required String? lemma,
    required String? prev1,
    required String? next1,
    required bool nextIsClauseEndOrBoundary,
  }) {
    final subjects = _langSubjectPronouns[lang];
    if (subjects != null && prev1 != null && subjects.contains(prev1)) {
      return 'verb';
    }

    // Infinitifs après prépositions verbales
    if (lang == 'fr' &&
        (prev1 == 'pour' || prev1 == 'sans' || prev1 == 'à' || prev1 == 'de') &&
        (target.endsWith('er') ||
            target.endsWith('ir') ||
            target.endsWith('oir') ||
            target.endsWith('re'))) {
      return 'verb';
    }
    if (lang == 'de' &&
        prev1 == 'zu' &&
        (target.endsWith('en') || target.endsWith('eln') || target.endsWith('ern'))) {
      return 'verb';
    }
    if ((lang == 'es' || lang == 'pt') &&
        (prev1 == 'para' || prev1 == 'sin' || prev1 == 'sem') &&
        (target.endsWith('ar') || target.endsWith('er') || target.endsWith('ir'))) {
      return 'verb';
    }
    if (lang == 'it' &&
        (prev1 == 'per' || prev1 == 'senza') &&
        (target.endsWith('are') || target.endsWith('ere') || target.endsWith('ire'))) {
      return 'verb';
    }

    final determiners = _langDeterminers[lang];
    if (determiners != null &&
        prev1 != null &&
        determiners.contains(prev1) &&
        (nextIsClauseEndOrBoundary ||
            (next1 != null && next1.length <= 4))) {
      if (lemma == null || lemma == target || target.endsWith('s') || target.endsWith('en')) {
        return 'noun';
      }
    }

    return null;
  }

  static String _normalizeToken(String raw) {
    var clean = raw.replaceAll(RegExp(r"^[-']+|[-']+$"), '').toLowerCase();
    clean = clean.replaceFirst(
      RegExp(r"^(?:quelqu|jusqu|lorsqu|puisqu|l|d|n|s|j|m|t|c|qu|un)'"),
      '',
    );
    clean = clean.replaceFirst(RegExp(r"'(?:re|ve|ll|d|m|s)$"), '');
    return clean;
  }

  static String _stripContractionHead(String raw) {
    if (raw.endsWith("'m")) return 'am';
    if (raw.endsWith("'re")) return 'are';
    if (raw.endsWith("'s")) return 'is';
    return raw;
  }

  static const Set<String> _translationNoiseWords = {
    'le',
    'la',
    'les',
    'un',
    'une',
    'des',
    'de',
    'du',
    'se',
    'to',
    'the',
    'a',
    'an',
  };

  /// Score d'overlap lexical entre une traduction candidate Wiktionnaire et la
  /// phrase traduite réelle [translatedSentence] fournie par Tatoeba (`textTarget`).
  ///
  /// Utile pour départager un verbe d'un nom (ex. `"watch"` : `"regarder"` vs
  /// `"montre"` face à `"Je regarde un film."`).
  static int translationContextOverlapScore({
    required String candidateTranslation,
    required String translatedSentence,
  }) {
    if (candidateTranslation.trim().isEmpty || translatedSentence.trim().isEmpty) {
      return 0;
    }

    final candTokens = _contentTokens(candidateTranslation);
    final sentTokens = _contentTokens(translatedSentence);
    if (candTokens.isEmpty || sentTokens.isEmpty) return 0;

    var bestScore = 0;
    for (final ct in candTokens) {
      for (final st in sentTokens) {
        if (ct == st) {
          bestScore += 4;
          break;
        }
        final common = _commonPrefixLength(ct, st);
        final minRequired = (ct.length <= 4 || st.length <= 4) ? 3 : 4;
        if (common >= minRequired) {
          bestScore += 2;
          break;
        }
      }
    }
    return bestScore;
  }

  static List<String> _contentTokens(String input) {
    final norm = _foldAccents(input.toLowerCase());
    final out = <String>[];
    for (final m in RegExp(r'[a-z]+').allMatches(norm)) {
      final w = m.group(0)!;
      if (w.length < 3 || _translationNoiseWords.contains(w)) continue;
      out.add(w);
    }
    return out;
  }

  static int _commonPrefixLength(String a, String b) {
    final limit = a.length < b.length ? a.length : b.length;
    var i = 0;
    while (i < limit && a.codeUnitAt(i) == b.codeUnitAt(i)) {
      i++;
    }
    return i;
  }

  static String _foldAccents(String input) {
    const map = {
      'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ă': 'a',
      'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e',
      'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
      'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o',
      'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
      'ç': 'c', 'ñ': 'n', 'ß': 'ss',
      'ș': 's', 'ş': 's', 'ț': 't', 'ţ': 't',
      'ł': 'l', 'ń': 'n', 'ś': 's', 'ź': 'z', 'ż': 'z',
    };
    final sb = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      sb.write(map[ch] ?? ch);
    }
    return sb.toString();
  }
}
