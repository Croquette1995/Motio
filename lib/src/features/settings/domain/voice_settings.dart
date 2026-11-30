/// Voix de synthèse disponible sur l'appareil.
class TtsVoice {
  final String name;
  final String locale;

  const TtsVoice({required this.name, required this.locale});

  /// Déduction approximative du genre à partir du nom (non fiable selon les moteurs).
  VoiceGender get gender {
    final n = name.toLowerCase();
    const female = ['female', 'woman', 'fem', 'zira', 'samantha', 'karen', 'victoria', 'susan', 'hazel', 'serena', 'moira', 'tessa', 'fiona', 'allison', 'ava', 'jenny', 'aria', '-sfg', '-iob', '-iog', '-tpc', '-tpf'];
    const male = ['male', 'man', 'david', 'mark', 'alex', 'daniel', 'fred', 'tom', 'oliver', 'george', 'guy', 'ryan', '-iom', '-tpd', '-rjs', '-sfg'];
    if (female.any((k) => n.contains(k)) && !n.contains('male') || n.contains('female')) {
      return VoiceGender.female;
    }
    if (male.any((k) => n.contains(k))) return VoiceGender.male;
    return VoiceGender.unknown;
  }

  Map<String, String> toMap() => {'name': name, 'locale': locale};
}

enum VoiceGender { female, male, unknown }

/// Locales TTS par défaut des langues apprenables (codes des wordlists Zipf,
/// Issue 31). L'ouverture de l'onboarding à ces langues reste le sujet de #74 ;
/// la table permet dès maintenant au TTS de suivre toute langue apprise.
const Map<String, String> learningLanguageDefaultLocales = {
  'en': 'en-US',
  'fr': 'fr-FR',
  'es': 'es-ES',
  'de': 'de-DE',
  'it': 'it-IT',
  'pt': 'pt-PT',
  'nl': 'nl-NL',
  'sv': 'sv-SE',
  'ro': 'ro-RO',
  'pl': 'pl-PL',
};

/// Libellés natifs des langues apprenables.
const Map<String, String> learningLanguageLabels = {
  'en': 'Anglais',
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

class LearningLanguage {
  final String code; // ex: 'en'
  final String label;
  final String defaultLocale; // ex: 'en-US'

  /// Drapeau (emoji) affiché à l'onboarding et dans les Paramètres.
  final String flag;

  const LearningLanguage(this.code, this.label, this.defaultLocale,
      {this.flag = '🌐'});

  /// Langues d'apprentissage ouvertes de bout en bout (Issue 74) : seed
  /// vocabulaire, référentiel, TTS, CECRL, test de positionnement.
  static const english = LearningLanguage('en', 'Anglais', 'en-US',
      flag: '🇬🇧');
  static const french = LearningLanguage('fr', 'Français', 'fr-FR',
      flag: '🇫🇷');
  static const german = LearningLanguage('de', 'Allemand', 'de-DE',
      flag: '🇩🇪');
  static const romanian = LearningLanguage('ro', 'Roumain', 'ro-RO',
      flag: '🇷🇴');
  static const all = [english, french, german, romanian];

  /// Langue apprise par son code : proposée à l'onboarding si présente dans
  /// [all], sinon reconstruite depuis les tables ci-dessus (Issue 73) afin que
  /// TTS, ponts et services suivent la langue choisie sans autre configuration.
  factory LearningLanguage.forCode(String code) {
    final clean = code.trim().toLowerCase().split('-').first;
    for (final l in all) {
      if (l.code == clean) return l;
    }
    final locale = learningLanguageDefaultLocales[clean];
    if (locale == null) return english;
    return LearningLanguage(clean, learningLanguageLabels[clean] ?? clean, locale);
  }
}

class VoiceSettings {
  final bool autoPlay;
  final String languageCode;
  final String? voiceName;
  final String? voiceLocale;
  final double rate; // 0.1 - 1.0
  final double pitch; // 0.5 - 2.0
  final double volume; // 0.0 - 1.0

  const VoiceSettings({
    this.autoPlay = true,
    this.languageCode = 'en',
    this.voiceName,
    this.voiceLocale,
    this.rate = 0.5,
    this.pitch = 1.0,
    this.volume = 1.0,
  });

  LearningLanguage get language => LearningLanguage.forCode(languageCode);

  VoiceSettings copyWith({
    bool? autoPlay,
    String? languageCode,
    String? voiceName,
    String? voiceLocale,
    bool clearVoice = false,
    double? rate,
    double? pitch,
    double? volume,
  }) {
    return VoiceSettings(
      autoPlay: autoPlay ?? this.autoPlay,
      languageCode: languageCode ?? this.languageCode,
      voiceName: clearVoice ? null : (voiceName ?? this.voiceName),
      voiceLocale: clearVoice ? null : (voiceLocale ?? this.voiceLocale),
      rate: rate ?? this.rate,
      pitch: pitch ?? this.pitch,
      volume: volume ?? this.volume,
    );
  }
}
