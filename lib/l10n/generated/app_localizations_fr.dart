// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Motio';

  @override
  String get commonEnrichTooltip => 'Enrichir mon niveau';

  @override
  String get commonSettingsTooltip => 'Paramètres';

  @override
  String get vocabularyTitle => 'VOCABULAIRE';

  @override
  String get vocabularySearchHint => 'Rechercher un mot ou une traduction...';

  @override
  String get vocabularyAllCategories => 'TOUTES';

  @override
  String vocabularyReviewLevelChip(String code) {
    return 'RÉVISION $code';
  }

  @override
  String vocabularyLevelChip(String code) {
    return 'NIVEAU $code';
  }

  @override
  String get vocabularyAllStatuses => 'TOUS STATUTS';

  @override
  String get vocabularyStatusDue => 'À réviser';

  @override
  String get vocabularyStatusLearning => 'En apprentissage';

  @override
  String get vocabularyStatusReview => 'En révision';

  @override
  String get vocabularyStatusMastered => 'Maîtrisé';

  @override
  String get vocabularyStatusNew => 'Nouveau';

  @override
  String get vocabularyEmptySearch =>
      'Aucun mot ne correspond à votre recherche.';

  @override
  String vocabularyLoadError(String error) {
    return 'Erreur : $error';
  }

  @override
  String get vocabularyOtherTatoebaSentences => 'Autres phrases Tatoeba';

  @override
  String get vocabularySeeConjugation => 'Voir la conjugaison';

  @override
  String vocabularySeeDeclension(String pos) {
    return 'Voir la déclinaison ($pos)';
  }

  @override
  String get dashboardCurrentLevel => 'NIVEAU ACTUEL';

  @override
  String dashboardQuota(int count) {
    return 'Quota : $count mots';
  }

  @override
  String dashboardCoverage(String lang) {
    return 'COUVERTURE $lang';
  }

  @override
  String dashboardCoverageDetails(int wordCount, int quota, int remaining) {
    return '$wordCount / $quota mots · reste $remaining';
  }

  @override
  String dashboardCoverageUnavailable(String error) {
    return 'Couverture indisponible : $error';
  }

  @override
  String get dashboardDueTitle => 'À réviser';

  @override
  String get dashboardNewTitle => 'Nouveaux';

  @override
  String dashboardLevelCardTitle(String code) {
    return 'Niveau $code';
  }

  @override
  String get dashboardDomainsProgression => 'DOMAINES & PROGRESSION';

  @override
  String dashboardExploreCategories(String code) {
    return 'Explorer les catégories du niveau $code';
  }

  @override
  String get dashboardView => 'VOIR';

  @override
  String get dashboardExercises => 'EXERCICES';

  @override
  String get dashboardChooseMode => 'Choisissez un mode d\'exercice';

  @override
  String get dashboardModeCanvasDesc => 'Écrire le mot à la main et vérifier';

  @override
  String get dashboardModeClozeDesc => 'Compléter une phrase avec le bon mot';

  @override
  String get dashboardModeMatchingDesc =>
      'Associer chaque mot anglais à sa traduction';

  @override
  String get dashboardStartSession => 'LANCER UNE SÉANCE';

  @override
  String dashboardStartSessionDue(int count) {
    return 'LANCER LA SÉANCE ($count À RÉVISER)';
  }

  @override
  String get cefrA1Label => 'Niveau A1 · Débutant';

  @override
  String get cefrA2Label => 'Niveau A2 · Élémentaire';

  @override
  String get cefrB1Label => 'Niveau B1 · Intermédiaire';

  @override
  String get cefrB2Label => 'Niveau B2 · Avancé';

  @override
  String get cefrA1ShortLabel => 'A1 Débutant';

  @override
  String get cefrA2ShortLabel => 'A2 Élémentaire';

  @override
  String get cefrB1ShortLabel => 'B1 Intermédiaire';

  @override
  String get cefrB2ShortLabel => 'B2 Avancé';

  @override
  String get cefrA1Description =>
      'Vocabulaire de base du quotidien (salutations, chiffres, nourriture, verbes courants).';

  @override
  String get cefrA2Description =>
      'Situations courantes (routine, achats, météo, passé simple).';

  @override
  String get cefrB1Description =>
      'Autonomie et expression (voyages, travail, opinions).';

  @override
  String get cefrB2Description =>
      'Maîtrise avancée (nuances, discussions techniques).';

  @override
  String get learningLanguageEn => 'Anglais';

  @override
  String get learningLanguageFr => 'Français';

  @override
  String get learningLanguageDe => 'Allemand';

  @override
  String get learningLanguageRo => 'Roumain';

  @override
  String get practiceModeCanvas => 'Écriture manuscrite';

  @override
  String get practiceModeCloze => 'Phrases à trous';

  @override
  String get practiceModeMatching => 'Association';

  @override
  String get sessionPreparing => 'Préparation de votre séance...';

  @override
  String get sessionFinishedTitle => 'SÉANCE TERMINÉE';

  @override
  String get sessionCongratulations => 'FÉLICITATIONS !';

  @override
  String get sessionCompletedAllWords =>
      'Vous avez complété tous les mots prévus pour cette session.';

  @override
  String get sessionValidated => 'VALIDÉS';

  @override
  String get sessionToReview => 'À REVOIR';

  @override
  String get sessionBackHome => 'RETOUR À L\'ACCUEIL';

  @override
  String sessionCardCounter(int current, int total) {
    return 'CARTE $current / $total';
  }

  @override
  String get sessionDisableTts => 'Désactiver la lecture vocale';

  @override
  String get sessionEnableTts => 'Activer la lecture vocale';

  @override
  String get sessionModeCanvasShort => 'ÉCRITURE';

  @override
  String get sessionModeClozeShort => 'PHRASES À TROUS';

  @override
  String get sessionModeMatchingShort => 'ASSOCIATION';

  @override
  String get sessionLoadError => 'Erreur de chargement';

  @override
  String get dockTabHome => 'Accueil';

  @override
  String get dockTabVocabulary => 'Vocabulaire';

  @override
  String get dockTabReferentiel => 'Référentiel';

  @override
  String get dockTabDomains => 'Domaines';

  @override
  String onboardingLanguageComingSoon(String name) {
    return '$name · bientôt disponible';
  }

  @override
  String get onboardingWelcome => 'Bienvenue dans Motio';

  @override
  String get onboardingSubtitle =>
      'Apprends du vocabulaire grâce à la répétition espacée et à l\'écriture manuscrite.';

  @override
  String get onboardingLearnedLanguageSection => 'LANGUE APPRISE';

  @override
  String get onboardingOtherLanguage => 'Autre langue';

  @override
  String get onboardingStartingLevelSection => 'NIVEAU DE DÉPART';

  @override
  String onboardingRecommendedLevel(String code) {
    return 'Test de positionnement · niveau recommandé : $code';
  }

  @override
  String onboardingLearningSummary(String language, String code) {
    return 'Langue apprise : $language · niveau $code';
  }

  @override
  String get onboardingIDontKnow => 'JE NE SAIS PAS';

  @override
  String get onboardingStart => 'COMMENCER';

  @override
  String get placementRecommendedLevel => 'NIVEAU RECOMMANDÉ';

  @override
  String get placementUseLevel => 'UTILISER CE NIVEAU';

  @override
  String get placementChooseOtherLevel => 'CHOISIR UN AUTRE NIVEAU';

  @override
  String get placementTitle => 'TEST DE POSITIONNEMENT';

  @override
  String get placementSkip => 'PASSER';

  @override
  String placementProgress(String code, int index, int total) {
    return 'Niveau $code · mot $index/$total';
  }

  @override
  String get placementDoYouKnowWord => 'Connais-tu ce mot ?';

  @override
  String get placementDontKnow => 'JE NE CONNAIS PAS';

  @override
  String get placementKnow => 'JE CONNAIS';

  @override
  String get referentielTitle => 'RÉFÉRENTIEL';

  @override
  String referentielLearnedLanguageBanner(String lang) {
    return 'Langue apprise · $lang';
  }

  @override
  String get referentielStudioMode => 'STUDIO';

  @override
  String get referentielLearnerMode => 'APPRENANT';

  @override
  String get referentielLessonsTab => 'LEÇONS';

  @override
  String get referentielConjugationsTab => 'CONJUGAISONS';

  @override
  String get referentielDeclensionsTab => 'DÉCLINAISONS';

  @override
  String get referentielNewLesson => 'NOUVELLE LEÇON';

  @override
  String get referentielNewVerb => 'NOUVEAU VERBE';

  @override
  String get referentielNewDeclension => 'NOUVELLE DÉCLINAISON';

  @override
  String get referentielJsonAndAi => 'JSON & IA';

  @override
  String get referentielFilterHint => 'Filtrer...';

  @override
  String get referentielIrregularFilter => 'IRR.';

  @override
  String get referentielAllPos => 'TOUS POS';

  @override
  String referentielLoadError(String error) {
    return 'Erreur : $error';
  }

  @override
  String get referentielNoLessons =>
      'Aucune leçon disponible pour cette langue.';

  @override
  String referentielEmptyLessonsLearner(String lang) {
    return 'Aucune leçon publiée en $lang pour le moment.';
  }

  @override
  String get referentielEmptyLessonsBody =>
      'Le référentiel de cette langue est en cours de construction. Ouvre le Studio pour rédiger ou importer du contenu pédagogique.';

  @override
  String get referentielEmptyOpenStudio => 'OUVRIR LE STUDIO';

  @override
  String get referentielEmptyLessonsStudio =>
      'Aucune leçon pour cette langue. Importe un bundle JSON ou crée une leçon.';

  @override
  String referentielLessonSubtitle(
    String level,
    int order,
    int blocks,
    int exercises,
  ) {
    return '$level · Ordre $order · $blocks bloc(s) · $exercises exercice(s)';
  }

  @override
  String get referentielDraft => 'BROUILLON';

  @override
  String get referentielNoConjugations => 'Aucune conjugaison trouvée.';

  @override
  String referentielAuxiliaries(String aux) {
    return 'aux : $aux';
  }

  @override
  String referentielFormCount(int count) {
    return '$count forme(s)';
  }

  @override
  String get referentielIrregularBadge => 'IRR';

  @override
  String get referentielDefectiveBadge => 'DÉF';

  @override
  String get referentielPronominalBadge => 'PRON';

  @override
  String get referentielNeedsReviewBadge => 'À RELIRE';

  @override
  String get referentielInvariableBadge => 'INV';

  @override
  String get referentielNoDeclensions => 'Aucune déclinaison trouvée.';

  @override
  String get lessonTitle => 'LEÇON';

  @override
  String get lessonNotFound => 'Leçon introuvable.';

  @override
  String get lessonStudentPreview => 'APERÇU ÉLÈVE';

  @override
  String lessonLevelTitle(String level) {
    return 'LEÇON $level';
  }

  @override
  String get lessonEditInStudio => 'Éditer dans le Studio';

  @override
  String get lessonPreviewBadge => 'APERÇU';

  @override
  String get lessonLinkedConjugations => 'CONJUGAISONS LIÉES';

  @override
  String get lessonLinkedDeclensions => 'DÉCLINAISONS LIÉES';

  @override
  String get lessonPractice => 'S\'ENTRAÎNER';

  @override
  String get lessonBlockTypeRule => 'Règle';

  @override
  String get lessonBlockTypeException => 'Exception';

  @override
  String get lessonBlockTypeTip => 'Astuce';

  @override
  String get lessonBlockTypeTable => 'Tableau';

  @override
  String get exerciseTypeCloze => 'Texte à trou';

  @override
  String get exerciseTypeQcm => 'QCM';

  @override
  String get exerciseTypeTransformation => 'Transformation';

  @override
  String get exerciseTypeTranscription => 'Transcription';

  @override
  String get declensionPosNoun => 'Nom';

  @override
  String get declensionPosAdj => 'Adjectif';

  @override
  String get declensionPosDet => 'Déterminant';

  @override
  String get declensionTitle => 'DÉCLINAISON';

  @override
  String get declensionNotFound => 'Fiche de déclinaison introuvable.';

  @override
  String get declensionInvariable => 'Invariable';

  @override
  String get declensionWeak => 'Faible (DEF)';

  @override
  String get declensionMixed => 'Mixte (INDEF)';

  @override
  String get declensionStrong => 'Forte (ZERO)';

  @override
  String get conjugationTitle => 'CONJUGAISON';

  @override
  String get conjugationNotFound => 'Fiche de conjugaison introuvable.';

  @override
  String conjugationSeeInVocabulary(String term) {
    return 'Voir « $term » dans le Vocabulaire';
  }

  @override
  String get conjugationNotAttested => '— (non attesté pour ce verbe défectif)';

  @override
  String conjugationAuxiliaries(String aux) {
    return 'Aux : $aux';
  }

  @override
  String get conjugationPronominal => 'Pronominal';

  @override
  String conjugationPronominalWithCase(String reflexiveCase) {
    return 'Pronominal ($reflexiveCase)';
  }

  @override
  String get conjugationIrregular => 'Irrégulier';

  @override
  String get conjugationDefective => 'Défectif';

  @override
  String conjugationVariants(String variants) {
    return 'Variantes : $variants';
  }

  @override
  String get practiceTitle => 'ENTRAÎNEMENT';

  @override
  String get practiceNoExercises =>
      'Aucun exercice disponible pour cette leçon.';

  @override
  String get practiceResultsTitle => 'RÉSULTATS';

  @override
  String practiceScore(String points, int total) {
    return 'Score : $points / $total';
  }

  @override
  String get practiceFinish => 'TERMINER';

  @override
  String practiceExerciseCounter(int index, int total) {
    return 'EXERCICE $index/$total';
  }

  @override
  String get practiceDynamicQuiz => 'QUIZ DYNAMIQUE';

  @override
  String get practiceIrregularWord => 'IRRÉGULIER';

  @override
  String get practiceYourAnswer => 'Votre réponse';

  @override
  String get practiceTypeExactForm => 'Saisir la forme exacte...';

  @override
  String get practiceSubmit => 'VALIDER';

  @override
  String practiceExpectedAnswer(String answer) {
    return 'Réponse attendue : $answer';
  }

  @override
  String get practiceNext => 'SUIVANT';

  @override
  String get practiceSeeScore => 'VOIR LE SCORE';

  @override
  String get studioImportExportTitle => 'IMPORT / EXPORT & IA';

  @override
  String get studioNoActiveLanguage => 'Aucune langue active.';

  @override
  String studioBundleTitle(String code) {
    return 'BUNDLE $code · IMPORT / EXPORT';
  }

  @override
  String get studioCopyAiPrompt => 'COPIER LE PROMPT IA';

  @override
  String studioAiPromptCopied(String code) {
    return 'Prompt IA ($code) copié dans le presse-papiers.';
  }

  @override
  String get studioExportJson => 'EXPORTER JSON';

  @override
  String get studioBundleExported => 'Bundle JSON exporté et copié.';

  @override
  String get studioJsonBundleLabel => 'JSON Bundle v1.3 (coller ou éditer)';

  @override
  String get studioImporting => 'IMPORTATION...';

  @override
  String get studioImportUpsert => 'IMPORTER (UPSERT)';

  @override
  String get studioImportSuccess => 'IMPORT RÉUSSI (BROUILLONS)';

  @override
  String get studioImportErrors => 'ERREURS BLOQUANTES';

  @override
  String studioImportUpsertReport(
    int conjugations,
    int declensions,
    int lessons,
  ) {
    return 'Upsert : $conjugations conjugaison(s), $declensions déclinaison(s), $lessons leçon(s).';
  }

  @override
  String get studioCompletenessWarnings => 'Avertissements de complétude :';

  @override
  String studioCreatedSkeletons(String skeletons) {
    return 'Squelettes créés : $skeletons';
  }

  @override
  String studioBackToDrafts(String records) {
    return 'Repassés en brouillon : $records';
  }

  @override
  String get studioConjugationEditorTitle => 'ÉDITEUR CONJUGAISON';

  @override
  String get studioDeclensionEditorTitle => 'ÉDITEUR DÉCLINAISON';

  @override
  String get studioLessonEditorTitle => 'ÉDITEUR LEÇON';

  @override
  String studioEditRecord(String lemma) {
    return 'ÉDITER $lemma';
  }

  @override
  String get studioSave => 'ENREGISTRER';

  @override
  String get studioLemmaInfinitive => 'Lemme / Infinitif';

  @override
  String get studioVerbGroup => 'Groupe verbal';

  @override
  String get studioAuxiliaries => 'Auxiliaires';

  @override
  String get studioPronominalVerb => 'Verbe pronominal';

  @override
  String get studioReflexiveCase => 'Cas réfléchi';

  @override
  String get studioIrregularVerb => 'Verbe irrégulier';

  @override
  String get studioDefectiveVerb =>
      'Verbe défectif (cases absentes affichées —)';

  @override
  String get studioPublishedLocked => 'Publié (verrouillé : formes à relire)';

  @override
  String get studioPublishedVisible => 'Publié (visible aux apprenants)';

  @override
  String get studioTeachingNote => 'Note pédagogique (FR)';

  @override
  String get studioFormsByParadigm => 'FORMES PAR PARADIGME';

  @override
  String get studioFormSlotDefault => 'Forme';

  @override
  String get studioAdd => 'Ajouter';

  @override
  String get studioInflectedFormHint => 'Forme fléchie...';

  @override
  String get studioNeedsReviewTooltip => 'À relire (needs_review)';

  @override
  String get studioPronoun => 'Pronom';

  @override
  String get studioVerbPart => 'Partie verbale';

  @override
  String get studioExceptionNote => 'Note d\'exception (FR)';

  @override
  String get studioDeclensionsDisabled =>
      'Les déclinaisons ne sont pas activées pour cette langue.';

  @override
  String get studioLemma => 'Lemme';

  @override
  String get studioPos => 'Partie du discours (POS)';

  @override
  String get studioIntrinsicGender => 'Genre intrinsèque';

  @override
  String get studioDeclensionClass => 'Classe de déclinaison (NOUN)';

  @override
  String get studioIrregularWord => 'Mot irrégulier';

  @override
  String get studioInvariableWord => 'Mot invariable';

  @override
  String get studioFormsGrid => 'GRILLE DES FORMES';

  @override
  String get studioCompleteFormHint => 'Forme complète...';

  @override
  String get studioNeedsReviewShort => 'À relire';

  @override
  String get studioArticle => 'Article';

  @override
  String get studioBareWord => 'Mot nu';

  @override
  String get studioLessonTitleFr => 'Titre (FR)';

  @override
  String get studioLessonSlug => 'Slug ASCII (ex: subjonctif-present)';

  @override
  String get studioLevel => 'Niveau';

  @override
  String get studioOrder => 'Ordre';

  @override
  String studioLinkedVerbs(int count) {
    return 'Verbes liés ($count) & Temps cibles';
  }

  @override
  String studioLinkedDeclensions(int count) {
    return 'Déclinaisons liées ($count) & Cas cibles';
  }

  @override
  String get studioTeachingBlocks => 'BLOCS PÉDAGOGIQUES';

  @override
  String get studioAddBlock => 'AJOUTER BLOC';

  @override
  String get studioAddExercise => 'AJOUTER EXERCICE';

  @override
  String get studioNewBlock => 'Nouveau bloc';

  @override
  String get studioNewExercise => 'Nouvel exercice';

  @override
  String get studioType => 'Type';

  @override
  String get studioTitle => 'Titre';

  @override
  String get studioContent => 'Contenu';

  @override
  String get studioHeadersCsv => 'En-têtes (séparés par virgule)';

  @override
  String get studioRowsCsv => 'Lignes (1 par ligne, colonnes par virgule)';

  @override
  String get studioCancel => 'ANNULER';

  @override
  String get studioPrompt => 'Consigne';

  @override
  String get studioBeforeGap => 'Avant le trou';

  @override
  String get studioAfterGap => 'Après le trou';

  @override
  String get practiceExpectedAnswerLabel => 'Réponse attendue';

  @override
  String get studioDistractorsCsv => 'Distracteurs (séparés par virgule)';

  @override
  String get studioExplanation => 'Explication';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonBack => 'Retour';

  @override
  String get settingsTitle => 'PARAMÈTRES';

  @override
  String get settingsSectionLearning => 'APPRENTISSAGE';

  @override
  String get settingsLearnedLanguage => 'Langue apprise';

  @override
  String settingsLearnedLanguageSubtitle(String lang) {
    return '$lang · source de vérité pour la voix de synthèse et le contenu.';
  }

  @override
  String get settingsChangeLanguageWarning =>
      'La progression SRS et les leçons sont enregistrées par langue. Changer de langue apprise bascule le vocabulaire, les leçons et les révisions sur la nouvelle langue.';

  @override
  String get settingsChangeLanguageConfirm => 'Changer de langue';

  @override
  String get settingsRechooseOnboarding => 'RECHOISIR VIA L’ONBOARDING';

  @override
  String settingsActiveCecrLevel(String code) {
    return 'NIVEAU CECRL ACTIF : $code';
  }

  @override
  String get settingsReviewableView => 'Consultable en révision.';

  @override
  String get settingsSectionLevelUp => 'MONTÉE EN NIVEAU';

  @override
  String settingsLevelUpAccept(String code) {
    return 'PASSER AU $code';
  }

  @override
  String get settingsLevelUpLater => 'PLUS TARD';

  @override
  String get settingsSectionInterfaceLanguage => 'LANGUE DE L’INTERFACE';

  @override
  String get settingsInterfaceLanguageFr => 'Français';

  @override
  String get settingsInterfaceLanguageEn => 'English';

  @override
  String get settingsSectionTts => 'VOIX & LECTURE (TTS)';

  @override
  String get settingsAutoPlayTitle => 'Lecture vocale des phrases';

  @override
  String get settingsAutoPlaySubtitle =>
      'Lit la phrase une fois le mot validé (réussi ou échoué).';

  @override
  String get settingsAvailableVoices => 'VOIX DISPONIBLES';

  @override
  String get settingsVoicesLoadError => 'Impossible de charger les voix.';

  @override
  String get settingsNoVoices =>
      'Aucune voix détectée pour cette langue. La voix par défaut du système sera utilisée.';

  @override
  String get settingsDefaultVoice => 'Voix par défaut du système';

  @override
  String get settingsVoiceFemale => 'voix féminine';

  @override
  String get settingsVoiceMale => 'voix masculine';

  @override
  String get settingsVoiceUnknownGender => 'genre non précisé';

  @override
  String get settingsListenToVoice => 'Écouter cette voix';

  @override
  String get settingsSpeed => 'Vitesse';

  @override
  String get settingsPitch => 'Tonalité';

  @override
  String get settingsVolume => 'Volume';

  @override
  String get settingsListenExample => 'ÉCOUTER UN EXEMPLE';

  @override
  String get settingsSectionData => 'DONNÉES';

  @override
  String get settingsResetEntryTitle => 'Recommencer';

  @override
  String get settingsResetEntrySubtitle =>
      'Réinitialiser la progression SRS, supprimer les mots ajoutés depuis Tatoeba ou relancer l’onboarding.';

  @override
  String get settingsSectionAbout => 'À PROPOS';

  @override
  String settingsVersion(String version) {
    return 'Motio · version $version';
  }

  @override
  String get settingsContentSources => 'Sources des contenus embarqués :';

  @override
  String get settingsCredits =>
      'Wiktionnaire (CC BY-SA 4.0) · wiktionary.org\nTatoeba (CC BY 2.0 FR) · tatoeba.org\nUniMorph (CC BY-SA 4.0) · unimorph.github.io\nWordlists de fréquence wordfreq — © Robyn Speer 2022, rspeer/wordfreq v3.0.2 (CC BY-SA 4.0) · doi.org/10.5281/zenodo.7199437';

  @override
  String get settingsRestartOnboardingTitle => 'Relancer l’onboarding ?';

  @override
  String get settingsRestartOnboardingContent =>
      'Tu vas re-choisir la langue apprise et le niveau de départ. Ta progression n’est pas supprimée.';

  @override
  String get settingsRestartOnboardingConfirm => 'Relancer';

  @override
  String settingsSwitchLevelTitle(String code) {
    return 'Passer au $code ?';
  }

  @override
  String settingsSwitchLevelContent(String code) {
    return 'Le contenu du $code deviendra ton niveau actif. Les niveaux déjà couverts restent consultables en révision.';
  }

  @override
  String settingsSwitchLevelConfirm(String code) {
    return 'Passer au $code';
  }

  @override
  String get settingsResetDialogTitle => 'Recommencer ?';

  @override
  String get settingsResetFinalTitle => 'Tout recommencer ?';

  @override
  String get settingsResetIntro =>
      'Choisis ce que tu veux réinitialiser. Tu peux tout annuler jusqu’à l’étape finale. Le référentiel embarqué (vocabulaire intégré, grammaire, conjugaisons, déclinaisons) n’est jamais supprimé.';

  @override
  String get settingsResetProgressTitle => 'Réinitialiser la progression';

  @override
  String get settingsResetProgressSubtitle =>
      'Raz de la progression SRS (révisions, maîtrise) et des leçons.';

  @override
  String get settingsResetTatoebaTitle =>
      'Supprimer les mots ajoutés depuis Tatoeba';

  @override
  String get settingsResetTatoebaSubtitle =>
      'Les mots que tu as ajoutés toi-même ; le référentiel intégré est conservé.';

  @override
  String get settingsResetOnboardingTitle => 'Relancer l’onboarding';

  @override
  String get settingsResetOnboardingSubtitle =>
      'Re-choisir la langue apprise et le niveau de départ (A1→B2).';

  @override
  String get settingsResetRecapTitle => 'Récapitulatif de l’opération :';

  @override
  String get settingsResetRecapProgress => 'La progression SRS repart de zéro.';

  @override
  String get settingsResetRecapTatoeba =>
      'Les mots ajoutés depuis Tatoeba seront supprimés (le référentiel embarqué est conservé).';

  @override
  String get settingsResetRecapOnboarding =>
      'L’onboarding sera relancé : nouvelle langue et nouveau niveau de départ.';

  @override
  String get settingsResetIrreversible => 'Cette action est définitive.';

  @override
  String get settingsResetContinue => 'CONTINUER';

  @override
  String get settingsResetConfirm => 'RECOMMENCER';

  @override
  String settingsUnlockTitle(String code) {
    return 'Niveau $code verrouillé';
  }

  @override
  String settingsUnlockProgress(int masteredWords, int requiredWords) {
    return '$masteredWords/$requiredWords mots maîtrisés';
  }

  @override
  String get settingsUnlockLater => 'Plus tard';

  @override
  String get settingsUnlockManualConfirm => 'Je suis certain de mon niveau';

  @override
  String settingsUnlockNowTitle(String code) {
    return 'Débloquer le $code immédiatement ?';
  }

  @override
  String settingsUnlockNowContent(String code) {
    return 'Vous accéderez à tout le contenu du $code sans avoir atteint le critère de maîtrise. Cette action est définitive.';
  }

  @override
  String settingsUnlockNowConfirm(String code) {
    return 'Débloquer le $code';
  }

  @override
  String get levelUpBannerTitle => 'MONTÉE EN NIVEAU';

  @override
  String levelUpBannerAccept(String code) {
    return 'PASSER AU $code';
  }

  @override
  String get levelUpBannerLater => 'PLUS TARD';

  @override
  String levelUnlockRequirement(
    int percent,
    String prerequisite,
    int masteredWords,
    int requiredWords,
    String target,
  ) {
    return 'Maîtrisez $percent % du corpus $prerequisite ($masteredWords/$requiredWords mots) pour débloquer le $target.';
  }

  @override
  String levelUpSuggestionMessage(int percent, String current, String target) {
    return 'Bravo, tu maîtrises $percent % du niveau $current → passer au $target ?';
  }

  @override
  String get learningResetDone => 'Recommencement effectué.';

  @override
  String learningResetDoneDetails(String details) {
    return 'Recommencement effectué : $details.';
  }

  @override
  String learningResetProgressPart(int count) {
    return '$count états de révision réinitialisés';
  }

  @override
  String learningResetLessonsPart(int count) {
    return '$count leçons réinitialisées';
  }

  @override
  String learningResetWordsPart(int count) {
    return '$count mots ajoutés supprimés';
  }

  @override
  String get domainsTitle => 'DOMAINES & PROGRESSION';

  @override
  String domainsLevelRevision(String code) {
    return 'RÉVISION $code';
  }

  @override
  String domainsWordQuota(int count, int quota) {
    return '$count / $quota mots';
  }

  @override
  String domainsCoverage(String lang) {
    return 'COUVERTURE $lang';
  }

  @override
  String get domainsQuotaReached => 'Quota atteint';

  @override
  String domainsRemaining(int count) {
    return 'Reste $count mots';
  }

  @override
  String domainsCoverageError(String err) {
    return 'Couverture indisponible : $err';
  }

  @override
  String domainsMasteredBadge(int count) {
    return 'MAÎTRISÉS : $count';
  }

  @override
  String domainsReviewBadge(int count) {
    return 'RÉVISION : $count';
  }

  @override
  String domainsLearningBadge(int count) {
    return 'EN COURS : $count';
  }

  @override
  String domainsNewBadge(int count) {
    return 'NOUVEAUX : $count';
  }

  @override
  String domainsProgressError(String err) {
    return 'Erreur lors du calcul de la progression : $err';
  }

  @override
  String domainsCount(int count) {
    return 'DOMAINES ($count)';
  }

  @override
  String domainsLevelLabel(String code) {
    return 'Niveau $code';
  }

  @override
  String get domainsEmpty =>
      'Aucun mot répertorié dans ce niveau pour l\'instant.';

  @override
  String get domainsEnrichCta => 'Enrichir ce niveau en 1 clic';

  @override
  String get domainsEnrichExpandedCta => 'Enrichir mon niveau en 1 clic';

  @override
  String domainsCategorySubtitle(String name, int count) {
    return '$name · $count mot(s)';
  }

  @override
  String domainsMastery(int percent, int masteredCount, int totalCount) {
    return 'Maîtrise : $percent% ($masteredCount/$totalCount)';
  }

  @override
  String domainsStudied(int count) {
    return '$count étudié(s)';
  }

  @override
  String get domainsStatusEmpty => 'Vide';

  @override
  String get domainsStatusMastered => 'Maîtrisée';

  @override
  String get domainsStatusInProgress => 'En cours d\'exploration';

  @override
  String get domainsStatusNotStarted => 'Non commencée';

  @override
  String get domainsListenWord => 'Écouter le mot';

  @override
  String get domainsOtherTatoebaExamples => 'Autres exemples Tatoeba';

  @override
  String get domainsPracticeTooltip => 'S\'entraîner sur cette carte';

  @override
  String get enrichTitle => 'ENRICHISSEMENT';

  @override
  String get enrichDoneTitle => 'Enrichissement terminé';

  @override
  String get enrichCancelledTitle => 'Enrichissement interrompu';

  @override
  String get enrichCancelledMessage =>
      'Les mots déjà ajoutés sont conservés. Relance « Enrichir mon niveau » pour compléter.';

  @override
  String get enrichUnknownError => 'Erreur inconnue.';

  @override
  String enrichFailedMessage(String err) {
    return 'Erreur pendant l’enrichissement : $err';
  }

  @override
  String enrichIdleTitle(String code) {
    return 'ENRICHIR MON NIVEAU $code';
  }

  @override
  String enrichIdleDescription(String code) {
    return 'Motio récupère automatiquement des phrases Tatoeba, en extrait les mots du niveau $code, les traduit et les ajoute à ta collection — sans aucun choix à faire.';
  }

  @override
  String enrichCoverage(String code, int count, int quota) {
    return 'Couverture du $code : $count / $quota mots';
  }

  @override
  String enrichQuotaReached(String code) {
    return 'Quota du niveau $code déjà couvert : rien à enrichir pour le moment.';
  }

  @override
  String get enrichCta => 'ENRICHIR MON NIVEAU';

  @override
  String enrichProgressTitle(String code) {
    return 'ENRICHISSEMENT DU $code';
  }

  @override
  String get enrichProgressHint =>
      'L’opération peut prendre quelques minutes : elle est automatique.';

  @override
  String enrichProgressCounter(int covered, int target) {
    return '$covered / $target mots ajoutés';
  }

  @override
  String enrichSentences(int count) {
    return '$count phrases analysées';
  }

  @override
  String get enrichCancel => 'ANNULER';

  @override
  String enrichResultSummary(int added, String code, int sentences) {
    return '$added mots ajoutés au $code · $sentences phrases analysées';
  }

  @override
  String get enrichContinueCta => 'CONTINUER L’ENRICHISSEMENT';

  @override
  String get enrichSuspendedTitle => 'ENRICHISSEMENT SUSPENDU';

  @override
  String get enrichRetry => 'RÉESSAYER';

  @override
  String get wiktionaryDetailsTitle => 'Définitions et détails';

  @override
  String get wiktionaryNoData =>
      'Aucune donnée complémentaire disponible sur Wiktionnaire.';

  @override
  String get wiktionaryFrenchBridge => 'LIEN AVEC LE FRANÇAIS';

  @override
  String get wiktionaryDefinitions => 'Définitions :';

  @override
  String wiktionaryExample(String example) {
    return 'Ex. \"$example\"';
  }

  @override
  String get wiktionarySynonyms => 'Synonymes :';

  @override
  String get wiktionaryTranslations => 'Traductions :';

  @override
  String wiktionaryEtymology(String etymology) {
    return 'Étymologie : $etymology';
  }

  @override
  String get wiktionaryLoading => 'Chargement depuis Wiktionnaire...';

  @override
  String get wiktionaryLoadError =>
      'Erreur lors du chargement des données complémentaires.';

  @override
  String get tatoebaSheetTitle => 'EXEMPLES EN CONTEXTE TATOEBA';

  @override
  String get tatoebaReloadTooltip => 'Tirer d’autres phrases';

  @override
  String get tatoebaLoadError =>
      'Impossible de charger les exemples de phrases.\nVérifiez votre connexion internet.';

  @override
  String tatoebaNoExamples(String term) {
    return 'Aucun exemple supplémentaire trouvé sur Tatoeba pour \"$term\".';
  }

  @override
  String get tatoebaListenSentence => 'Écouter la phrase';

  @override
  String tatoebaSentenceLicense(int id, String license) {
    return 'Tatoeba #$id · $license';
  }

  @override
  String canvasTranslation(String translation) {
    return 'Sens en français : $translation';
  }

  @override
  String canvasTargetWord(String term) {
    return 'MOT CIBLE : $term';
  }

  @override
  String get canvasAnalyzing => 'Analyse de l\'écriture en cours...';

  @override
  String canvasRecognizedMatch(String recognized) {
    return 'Reconnu : \"$recognized\" ✓ Mot validé !';
  }

  @override
  String canvasRecognizedMismatch(String recognized) {
    return 'Reconnu : \"$recognized\" ✗';
  }

  @override
  String get canvasNotRecognized => 'Non reconnu';

  @override
  String get canvasAutoAdvance => 'Passage automatique à la suite...';

  @override
  String canvasExpected(String term) {
    return 'Attendu : \"$term\". Effacez pour réessayer ou cliquez sur RÉVÉLER.';
  }

  @override
  String canvasSuggestions(String candidates) {
    return 'Suggestions : [$candidates]';
  }

  @override
  String get canvasContinue => 'CONTINUER';

  @override
  String get canvasClear => 'EFFACER';

  @override
  String get canvasHide => 'MASQUER';

  @override
  String get canvasTracing => 'CALQUE';

  @override
  String get canvasAnalyzingShort => 'ANALYSE...';

  @override
  String get canvasCheck => 'VÉRIFIER';

  @override
  String get canvasReveal => 'RÉVÉLER';

  @override
  String get canvasToReview => 'À REVOIR';

  @override
  String get canvasMemorized => 'MÉMORISÉ';

  @override
  String clozeTranslation(String translation) {
    return 'Traduction : $translation';
  }

  @override
  String get clozeChooseExact => 'CHOISISSEZ LE TERME EXACT :';

  @override
  String get clozeCorrect => 'Excellent ! Le mot est validé en contexte.';

  @override
  String clozeRecall(String term, String translation) {
    return 'Rappel : \"$term\" = $translation';
  }

  @override
  String matchingPairsCounter(int matched, int total) {
    return 'PAIRES ASSOCIÉES : $matched / $total';
  }

  @override
  String get matchingReset => 'Réinitialiser';

  @override
  String get matchingEnglish => 'ANGLAIS';

  @override
  String get matchingFrench => 'FRANÇAIS';

  @override
  String get inkSubtitle => 'Reconnaissance d\'écriture manuscrite';

  @override
  String get inkChecking => 'Vérification des modèles de langue...';

  @override
  String inkDownloading(String lang) {
    return 'Téléchargement du modèle ($lang)...';
  }

  @override
  String get inkDownloadHint =>
      'Une connexion est requise pour initialiser la reconnaissance manuscrite (Anglais / Français).';

  @override
  String get inkDownloadError =>
      'Une erreur est survenue lors du téléchargement.';

  @override
  String get inkIgnore => 'IGNORER';

  @override
  String get inkRetry => 'RÉESSAYER';

  @override
  String get inkReady => 'Modèles de reconnaissance prêts !';

  @override
  String get inkContinue => 'CONTINUER';

  @override
  String get practiceFeedbackExact => 'Exact !';

  @override
  String get practiceFeedbackAlmost => 'Presque — attention aux accents';

  @override
  String get practiceFeedbackIncorrect => 'Incorrect.';

  @override
  String get responsiveSelectItemHint =>
      'Sélectionnez un élément pour afficher les détails.';

  @override
  String get dockUtilityEnrich => 'Enrichir';

  @override
  String get dockUtilitySettings => 'Paramètres';

  @override
  String get referentielOpenFullScreen => 'Plein écran';

  @override
  String get studioImportReportTitle => 'RAPPORT D\'IMPORT & VALIDATION';

  @override
  String get studioImportReportEmpty =>
      'Aucun import lancé pour le moment. Collez un bundle JSON ou exportez les données de la langue active pour consulter le rapport de validation ici.';

  @override
  String get practiceModeAdaptive => 'Adaptatif · Lingvist';

  @override
  String get dashboardModeAdaptiveDesc =>
      'Parcours progressif : guidé puis rappel actif selon votre maîtrise';

  @override
  String get sessionModeAdaptiveShort => 'ADAPTATIF';

  @override
  String get sessionCardStatusRelearning => 'À CONSOLIDER';

  @override
  String get sessionCardStatusNew => 'NOUVEAU';

  @override
  String sessionToConsolidateNext(int count) {
    return '$count mot(s) à consolider dès la prochaine séance.';
  }

  @override
  String get clozeTypeMissingWord => 'SAISIR LE MOT MANQUANT :';

  @override
  String get clozeAnswerHint => 'Votre réponse...';

  @override
  String get clozeSubmit => 'VALIDER';

  @override
  String get clozeShowHint => 'INDICE';

  @override
  String clozeHintPattern(String hint) {
    return 'Indice : $hint';
  }

  @override
  String get clozeCorrectWithHint =>
      'Trouvé avec indice : à consolider sans aide.';

  @override
  String get canvasUsedTracingHint =>
      'Rappel avec tracé : le mot reviendra sans aide.';

  @override
  String matchingMistakeWarning(int count) {
    return '$count erreur(s) sur la cible : ce mot reviendra en réapprentissage.';
  }
}
