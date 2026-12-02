/// Lemmatisation minimale multi-langues (Issue 32) : formes fléchies → lemme.
///
/// Fonction pure : aucune IO réseau ni disque, aucune dépendance externe
/// (le palier complet reste UniMorph, Issue 15). Jamais destructif : la forme
/// de surface reste celle affichée et stockée ; le lemme ne sert qu'à la
/// comparaison (wordlist de fréquence Issue 31, dédoublonnage en base).
///
/// Un faux lemme n'est jamais grave : il est toujours testé APRÈS la forme de
/// surface et se solde au pire par une absence de correspondance.
library;

const Map<String, String> _englishIrregulars = {
  // Verbes irréguliers et formes particulières les plus fréquents.
  'was': 'be', 'were': 'be', 'been': 'be',
  'has': 'have', 'had': 'have',
  'did': 'do', 'done': 'do',
  'went': 'go', 'gone': 'go',
  'made': 'make', 'came': 'come', 'got': 'get',
  'took': 'take', 'taken': 'take',
  'saw': 'see', 'seen': 'see',
  'ate': 'eat', 'eaten': 'eat',
  'gave': 'give', 'given': 'give',
  'found': 'find', 'knew': 'know', 'known': 'know',
  'said': 'say', 'told': 'tell',
  'thought': 'think', 'brought': 'bring', 'bought': 'buy',
  'felt': 'feel', 'left': 'leave', 'kept': 'keep', 'met': 'meet',
  'paid': 'pay', 'sent': 'send', 'sat': 'sit', 'stood': 'stand',
  'spent': 'spend', 'spoke': 'speak', 'spoken': 'speak',
  'won': 'win', 'wrote': 'write', 'written': 'write',
  'ran': 'run', 'slept': 'sleep', 'drank': 'drink', 'drunk': 'drink',
  'flew': 'fly', 'flown': 'fly', 'grew': 'grow', 'grown': 'grow',
  'heard': 'hear', 'held': 'hold', 'lost': 'lose',
  'built': 'build', 'caught': 'catch', 'chose': 'choose',
  'chosen': 'choose', 'drew': 'draw', 'drawn': 'draw',
  'drove': 'drive', 'driven': 'drive', 'fell': 'fall',
  'fallen': 'fall', 'fought': 'fight', 'led': 'lead',
  'broke': 'break', 'broken': 'break', 'sold': 'sell',
  'stole': 'steal', 'stolen': 'steal', 'sang': 'sing', 'sung': 'sing',
  'swam': 'swim', 'swum': 'swim', 'taught': 'teach',
  'threw': 'throw', 'thrown': 'throw', 'understood': 'understand',
  'wore': 'wear', 'worn': 'wear',
  'fed': 'feed', 'fled': 'flee', 'bred': 'breed', 'sped': 'speed',
  'bled': 'bleed', 'using': 'use', 'used': 'use',
  // Pluriels et comparatifs irréguliers.
  'children': 'child', 'men': 'man', 'women': 'woman',
  'feet': 'foot', 'teeth': 'tooth', 'mice': 'mouse',
  'people': 'person', 'geese': 'goose', 'wives': 'wife',
  'lives': 'life', 'leaves': 'leaf', 'wolves': 'wolf',
  'knives': 'knife', 'halves': 'half', 'shelves': 'shelf',
  'calves': 'calf', 'loaves': 'loaf', 'thieves': 'thief',
  'scarves': 'scarf', 'selves': 'self', 'elves': 'elf',
  'better': 'good', 'best': 'good', 'worse': 'bad', 'worst': 'bad',
  'older': 'old', 'eldest': 'old',
};

/// Mots anglais invariables (faux positifs de -ing, -ed ou -s).
const Set<String> _englishInvariants = {
  // Terminaisons en -s non plurielles.
  'this', 'bus', 'gas', 'yes', 'plus', 'news', 'always', 'lens', 'chaos',
  'status', 'virus', 'campus', 'canvas', 'alias', 'analysis', 'axis',
  'basis', 'crisis', 'iris', 'tennis', 'canvass', 'harness',
  'clothes', 'series', 'species', 'sometimes', 'perhaps', 'besides',
  'towards', 'forwards', 'backwards', 'upstairs', 'downstairs',
  'indoors', 'outdoors', 'thanks', 'means', 'glasses', 'scissors',
  'stairs', 'pants', 'jeans', 'trousers', 'shorts', 'goods', 'physics',
  'mathematics', 'politics', 'economics', 'ethics', 'headquarters',
  // Terminaisons en -ing non verbales.
  'nothing', 'something', 'anything', 'everything', 'morning', 'evening',
  'during', 'according', 'ceiling', 'sibling', 'wedding', 'pudding',
  'darling', 'sterling', 'shilling', 'herring', 'viking',
  'king', 'ring', 'sing', 'wing', 'bring', 'thing', 'string', 'spring',
  'swing', 'cling', 'fling', 'sling', 'sting', 'wring',
  // Terminaisons en -ed non verbales.
  'hundred', 'indeed', 'speed', 'need', 'seed', 'feed', 'bleed', 'breed',
  'creed', 'greed', 'reed', 'weed', 'steed', 'deed', 'heed',
  'proceed', 'succeed', 'exceed', 'wicked', 'naked', 'sacred', 'beloved',
  'hatred', 'kindred', 'crooked', 'ragged', 'rugged', 'shed', 'sled',
  'shred',
};

/// Verbes en -eed formés de -ee + -d (hors mode vérifié).
const Set<String> _englishEedVerbs = {
  'agreed', 'freed', 'decreed', 'guaranteed',
};

/// Consonnes doublées fréquentes en fin de radical lexical anglais
/// (tell, call, kill, miss, pass, stuff, buzz) : à ne pas dégéminer par défaut.
const Set<String> _lexicalDoubletConsonants = {'l', 's', 'f', 'z'};

/// Terminaisons CVC atones ne prenant pas de -e muet en mode pur.
const Set<String> _nonSilentEEndings = {
  'open', 'listen', 'happen', 'enter', 'offer', 'answer', 'remember',
  'deliver', 'cover', 'wander', 'visit', 'limit', 'edit', 'credit',
  'profit', 'orbit', 'habit', 'rabbit', 'develop', 'gossip', 'gallop',
};

const Set<String> _frenchInvariants = {
  'temps', 'toujours', 'jamais', 'après', 'corps', 'pays', 'mois', 'fois',
  'dans', 'sous', 'sans', 'vers', 'chez', 'hors', 'puis', 'alors',
  'depuis', 'longtemps', 'parfois', 'quelquefois', 'autrefois',
  'toutefois', 'dehors', 'dedans', 'dessus', 'dessous', 'près', 'très',
  'moins', 'plus', 'bras', 'dos', 'cas', 'pas', 'bas', 'tas', 'gaz',
  'nez', 'riz', 'prix', 'voix', 'choix', 'croix', 'noix', 'paix',
  'taux', 'faux', 'doux', 'roux', 'toux', 'cours', 'secours', 'discours',
  'concours', 'parcours', 'velours', 'ours', 'souris', 'brebis', 'radis',
  'tapis', 'avis', 'devis', 'logis', 'colis', 'fils', 'sens', 'printemps',
  'univers', 'travers', 'envers', 'divers', 'exprès', 'succès', 'procès',
  'accès', 'excès', 'progrès', 'congrès', 'décès', 'abcès', 'marais',
  'palais', 'relais', 'harnais', 'français', 'anglais', 'mauvais', 'épais',
  'frais', 'bois', 'poids', 'pois', 'trois', 'suis', 'fais', 'dis',
  'vois', 'sais', 'peux', 'veux', 'dois', 'vais', 'prends', 'mets',
  'viens', 'tiens', 'avais', 'étais', 'nous', 'vous', 'tous', 'plusieurs',
};

const Set<String> _germanInvariants = {
  'morgen', 'essen', 'trinken', 'schlafen', 'gehen', 'kommen', 'sehen',
  'geben', 'nehmen', 'sprechen', 'lesen', 'schreiben', 'machen',
  'arbeiten', 'wohnen', 'leben', 'lieben', 'lernen', 'spielen', 'kaufen',
  'helfen', 'warten', 'wissen', 'denken', 'können', 'müssen', 'wollen',
  'sollen', 'dürfen', 'mögen', 'werden', 'haben', 'sein', 'lassen',
  'bleiben', 'stehen', 'liegen', 'sitzen', 'fahren', 'fliegen', 'laufen',
  'singen', 'lachen', 'fragen', 'glauben', 'hoffen', 'brauchen', 'suchen',
  'finden', 'zeigen', 'bringen', 'halten', 'tragen', 'ziehen', 'fallen',
  'steigen', 'beginnen', 'enden', 'reisen', 'kochen', 'kosten', 'zahlen',
  'oben', 'unten', 'innen', 'außen', 'hinten', 'vorne', 'neben',
  'zwischen', 'gegen', 'wegen', 'ohne', 'unter', 'über', 'hinter',
  'immer', 'wieder', 'aber', 'oder', 'sehr', 'viel', 'mehr', 'wasser',
  'messer', 'zimmer', 'fenster', 'wetter', 'mutter', 'vater', 'bruder',
  'schwester', 'tochter', 'sommer', 'winter', 'lehrer', 'schüler',
  'keller', 'teller', 'finger', 'hunger', 'zucker', 'butter', 'alter',
  'leider', 'heute', 'bitte', 'danke', 'liebe', 'name', 'sprache',
  'straße', 'schule', 'stunde', 'woche', 'minute', 'klasse', 'tasche',
  'flasche', 'tasse', 'lampe', 'katze', 'blume', 'sonne', 'wolke',
  'reise', 'seite', 'mitte', 'ende', 'frage', 'antwort', 'alles',
  'etwas', 'nichts', 'dieses', 'eines', 'keines', 'unser', 'euer',
};

const Set<String> _spanishInvariants = {
  'antes', 'después', 'entonces', 'lunes', 'martes', 'miércoles',
  'jueves', 'viernes', 'lejos', 'menos', 'además', 'quizás', 'jamás',
  'detrás', 'atrás', 'país', 'mes', 'vez', 'dos', 'tres', 'seis',
  'dios', 'pies',
};

const Set<String> _italianInvariants = {
  'sempre', 'dove', 'come', 'pane', 'cane', 'notte', 'gente', 'parte',
  'arte', 'forte', 'morte', 'sorte', 'fame', 'nome', 'sole', 'mare',
  'cuore', 'fiore', 'amore', 'colore', 'calore', 'valore', 'dolore',
  'oggi', 'ieri', 'domani', 'tardi', 'quasi', 'così',
};

const Set<String> _portugueseInvariants = {
  'antes', 'depois', 'mais', 'menos', 'mês', 'país', 'vez', 'três',
  'dois', 'seis', 'atrás', 'após',
};

/// Réduit [token] (forme de surface, insensible à la casse) à son lemme selon
/// des règles de suffixes paramétrées par [language] et une table minimale
/// d'irréguliers pour l'anglais. Les mots courts (< 3 lettres) et invariables
/// sont retournés tels quels.
///
/// Si [isKnownWord] est fourni, tout lemme transformé (hors table d'irréguliers)
/// n'est accepté que s'il est validé par [isKnownWord] ; sinon la forme de
/// surface est conservée intacte.
String lemmatize(
  String token, {
  String language = 'en',
  bool Function(String)? isKnownWord,
}) {
  final w = token.trim().toLowerCase();
  if (w.length < 3) return w;

  switch (language.trim().toLowerCase()) {
    case 'en':
      return _lemmatizeEnglish(w, isKnownWord: isKnownWord);
    case 'fr':
      if (_frenchInvariants.contains(w)) return w;
      return _stripSuffixes(w, const ['s'], isKnownWord: isKnownWord);
    case 'es':
      if (_spanishInvariants.contains(w)) return w;
      return _stripSuffixes(w, const ['es', 's'], isKnownWord: isKnownWord);
    case 'it':
      if (_italianInvariants.contains(w)) return w;
      return _replaceSuffixes(
        w,
        const {'i': 'o', 'e': 'a'},
        isKnownWord: isKnownWord,
      );
    case 'pt':
      if (_portugueseInvariants.contains(w)) return w;
      return _replaceSuffixes(
        w,
        const {'ões': 'ão', 's': ''},
        isKnownWord: isKnownWord,
      );
    case 'ro':
      return _stripSuffixes(w, const ['uri', 'i'], isKnownWord: isKnownWord);
    case 'de':
      if (_germanInvariants.contains(w)) return w;
      return _stripSuffixes(
        w,
        const ['en', 'er', 'e', 's'],
        isKnownWord: isKnownWord,
      );
    case 'nl':
      return _stripSuffixes(w, const ['en', 's'], isKnownWord: isKnownWord);
    case 'sv':
      return _stripSuffixes(
        w,
        const ['ar', 'er', 'or'],
        isKnownWord: isKnownWord,
      );
    case 'pl':
      return _stripSuffixes(w, const ['ów', 'y', 'i'], isKnownWord: isKnownWord);
    default:
      return _lemmatizeEnglish(w, isKnownWord: isKnownWord);
  }
}

/// Lemmatisation vérifiée (Issue 48) : garantit qu'aucune troncature invalide
/// n'est produite lorsque [isKnownWord] est fourni, tout en appliquant les
/// règles sûres (restauration du `-e` muet, `-ied → -y`, doublets lexicaux).
String lemmatizeVerified(
  String token, {
  String language = 'en',
  bool Function(String)? isKnownWord,
}) =>
    lemmatize(token, language: language, isKnownWord: isKnownWord);

String _lemmatizeEnglish(String w, {bool Function(String)? isKnownWord}) {
  // Possessif : « dog’s » / « dog's » -> « dog ».
  if (w.endsWith("'s") || w.endsWith('’s')) {
    final stem = w.substring(0, w.length - 2);
    if (stem.length >= 2 && (isKnownWord == null || isKnownWord(stem))) {
      return stem;
    }
    return w;
  }

  final irregular = _englishIrregulars[w];
  if (irregular != null) return irregular;

  if (_englishInvariants.contains(w)) return w;

  // Pluriels / 3e personne : -ies -> -y (studies -> study).
  if (w.endsWith('ies') && w.length >= 5) {
    final candidate = '${w.substring(0, w.length - 3)}y';
    if (isKnownWord == null || isKnownWord(candidate)) return candidate;
    return w;
  }

  // Sifflantes : -es après ch/sh/x/z/ss (boxes -> box, kisses -> kiss).
  if (w.length >= 5 &&
      (w.endsWith('ches') ||
          w.endsWith('shes') ||
          w.endsWith('xes') ||
          w.endsWith('zes') ||
          w.endsWith('sses'))) {
    final stemEs = w.substring(0, w.length - 2);
    final stemS = w.substring(0, w.length - 1);
    if (isKnownWord != null) {
      if (isKnownWord(stemEs)) return stemEs;
      if (isKnownWord(stemS)) return stemS;
      return w;
    }
    return stemEs;
  }

  // Formes verbales : -ied/-ying/-eed/-ing/-ed avec restauration du -e muet.
  final verbal = _lemmatizeEnglishVerbal(w, isKnownWord: isKnownWord);
  if (verbal != null) return verbal;

  // Pluriel simple -s (hors mots invariables et terminaisons déjà traitées).
  if (w.endsWith('s') &&
      !w.endsWith('ss') &&
      !w.endsWith('us') &&
      !w.endsWith('is')) {
    final stem = w.substring(0, w.length - 1);
    if (stem.length >= 3 && (isKnownWord == null || isKnownWord(stem))) {
      return stem;
    }
  }

  return w;
}

String? _lemmatizeEnglishVerbal(
  String w, {
  bool Function(String)? isKnownWord,
}) {
  // -ied -> -ie (4 lettres : died -> die) ou -y (tried -> try, studied -> study).
  if (w.endsWith('ied')) {
    if (w.length == 4) {
      final candidate = w.substring(0, 3);
      if (isKnownWord == null || isKnownWord(candidate)) return candidate;
      return null;
    }
    if (w.length >= 5) {
      final candidate = '${w.substring(0, w.length - 3)}y';
      if (isKnownWord == null || isKnownWord(candidate)) return candidate;
      return null;
    }
  }

  // -ying court : dying -> die, lying -> lie, tying -> tie.
  if (w.endsWith('ying') && w.length == 5) {
    final candidate = '${w.substring(0, 1)}ie';
    if (isKnownWord == null || isKnownWord(candidate)) return candidate;
    return null;
  }

  // -eed : ne jamais tronquer en -e (speed, indeed, hundred -> non -eed) ;
  // seuls les verbes -ee + d (agreed -> agree) sont réduits.
  if (w.endsWith('eed')) {
    if (w.length >= 5) {
      final candidate = w.substring(0, w.length - 1);
      if (isKnownWord != null) {
        return isKnownWord(candidate) ? candidate : null;
      }
      if (_englishEedVerbs.contains(w)) return candidate;
    }
    return null;
  }

  for (final suffix in const ['ing', 'ed']) {
    if (!w.endsWith(suffix)) continue;
    final stem = w.substring(0, w.length - suffix.length);
    if (stem.length < 3) return null;

    final candidates = _verbalStemCandidates(
      stem,
      hasVerifier: isKnownWord != null,
    );
    if (isKnownWord == null) {
      return candidates.first;
    }
    for (final candidate in candidates) {
      if (isKnownWord(candidate)) return candidate;
    }
    return null;
  }

  return null;
}

List<String> _verbalStemCandidates(String stem, {required bool hasVerifier}) {
  // Gémination : consonne finale doublée précédée d'une voyelle.
  if (stem.length >= 4) {
    final last = stem[stem.length - 1];
    final prev = stem[stem.length - 2];
    final before = stem[stem.length - 3];
    if (last == prev && !_isVowel(last) && _isVowel(before)) {
      final simplified = stem.substring(0, stem.length - 1);
      if (_lexicalDoubletConsonants.contains(last)) {
        // Doublets lexicaux (call, tell, kill, miss, fill, pass, stuff, buzz) :
        // conserver la double consonne en priorité ; dégéminer seulement si
        // le doublet est inconnu et le simple connu (ex. travelling -> travel).
        return [stem, simplified];
      }
      return [simplified, stem];
    }
  }

  // Motif CVC (voyelle simple + consonne simple hors w/x/y) : le -e muet
  // élidé devant -ing/-ed est prioritaire (making -> make, coming -> come,
  // tired -> tire, united -> unite).
  if (_endsWithSingleVowelSingleConsonant(stem)) {
    final withE = '${stem}e';
    if (hasVerifier) {
      return [withE, stem];
    }
    if (stem.length == 3 || !_hasUnstressedNonSilentEEnding(stem)) {
      return [withE, stem];
    }
  }

  return [stem, '${stem}e'];
}

bool _isVowel(String ch) => 'aeiouy'.contains(ch);

bool _endsWithSingleVowelSingleConsonant(String stem) {
  if (stem.length < 3) return false;
  final c = stem[stem.length - 1];
  final v = stem[stem.length - 2];
  final prev = stem[stem.length - 3];
  if (_isVowel(c) || c == 'w' || c == 'x') return false;
  if (!_isVowel(v)) return false;
  if ('aeiou'.contains(prev)) {
    // Cas « qu » + voyelle + consonne (ex. quoting -> quot -> quote).
    return prev == 'u' && stem.length >= 4 && stem[stem.length - 4] == 'q';
  }
  return true;
}

bool _hasUnstressedNonSilentEEnding(String stem) {
  if (_nonSilentEEndings.contains(stem)) return true;
  return stem.endsWith('en') ||
      stem.endsWith('er') ||
      stem.endsWith('el') ||
      stem.endsWith('on') ||
      stem.endsWith('or');
}

/// Règles Romance/germaniques simplifiées : retire les suffixes de pluriel
/// usuels (jamais de transformation si le radical résultant est trop court).
String _stripSuffixes(
  String w,
  List<String> suffixes, {
  bool Function(String)? isKnownWord,
}) {
  for (final suffix in suffixes) {
    if (!w.endsWith(suffix) || w.length <= suffix.length) continue;
    final stem = w.substring(0, w.length - suffix.length);
    if (stem.length >= 3 && (isKnownWord == null || isKnownWord(stem))) {
      return stem;
    }
  }
  return w;
}

/// Variantes avec substitution (pluriels italiens -i/-e, portugais -ões).
String _replaceSuffixes(
  String w,
  Map<String, String> replacements, {
  bool Function(String)? isKnownWord,
}) {
  final entries = replacements.entries.toList()
    ..sort((a, b) => b.key.length.compareTo(a.key.length));
  for (final entry in entries) {
    if (!w.endsWith(entry.key) || w.length <= entry.key.length) continue;
    final stem = w.substring(0, w.length - entry.key.length) + entry.value;
    if (stem.length >= 3 && (isKnownWord == null || isKnownWord(stem))) {
      return stem;
    }
  }
  return w;
}
