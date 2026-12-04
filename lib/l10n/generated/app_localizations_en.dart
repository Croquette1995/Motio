// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Motio';

  @override
  String get commonEnrichTooltip => 'Enrich my level';

  @override
  String get commonSettingsTooltip => 'Settings';

  @override
  String get vocabularyTitle => 'VOCABULARY';

  @override
  String get vocabularySearchHint => 'Search a word or a translation...';

  @override
  String get vocabularyAllCategories => 'ALL';

  @override
  String vocabularyReviewLevelChip(String code) {
    return 'REVIEW $code';
  }

  @override
  String vocabularyLevelChip(String code) {
    return 'LEVEL $code';
  }

  @override
  String get vocabularyAllStatuses => 'ALL STATUSES';

  @override
  String get vocabularyStatusDue => 'To review';

  @override
  String get vocabularyStatusLearning => 'Learning';

  @override
  String get vocabularyStatusReview => 'Reviewing';

  @override
  String get vocabularyStatusMastered => 'Mastered';

  @override
  String get vocabularyStatusNew => 'New';

  @override
  String get vocabularyEmptySearch => 'No word matches your search.';

  @override
  String vocabularyLoadError(String error) {
    return 'Error: $error';
  }

  @override
  String get vocabularyOtherTatoebaSentences => 'More Tatoeba sentences';

  @override
  String get vocabularySeeConjugation => 'View conjugation';

  @override
  String vocabularySeeDeclension(String pos) {
    return 'View declension ($pos)';
  }

  @override
  String get dashboardCurrentLevel => 'CURRENT LEVEL';

  @override
  String dashboardQuota(int count) {
    return 'Quota: $count words';
  }

  @override
  String dashboardCoverage(String lang) {
    return 'COVERAGE $lang';
  }

  @override
  String dashboardCoverageDetails(int wordCount, int quota, int remaining) {
    return '$wordCount / $quota words · $remaining remaining';
  }

  @override
  String dashboardCoverageUnavailable(String error) {
    return 'Coverage unavailable: $error';
  }

  @override
  String get dashboardDueTitle => 'To review';

  @override
  String get dashboardNewTitle => 'New';

  @override
  String dashboardLevelCardTitle(String code) {
    return 'Level $code';
  }

  @override
  String get dashboardDomainsProgression => 'DOMAINS & PROGRESS';

  @override
  String dashboardExploreCategories(String code) {
    return 'Explore the categories of level $code';
  }

  @override
  String get dashboardView => 'VIEW';

  @override
  String get dashboardExercises => 'EXERCISES';

  @override
  String get dashboardChooseMode => 'Choose an exercise mode';

  @override
  String get dashboardModeCanvasDesc => 'Write the word by hand and check';

  @override
  String get dashboardModeClozeDesc =>
      'Complete a sentence with the right word';

  @override
  String get dashboardModeMatchingDesc =>
      'Match each English word to its translation';

  @override
  String get dashboardStartSession => 'START A SESSION';

  @override
  String dashboardStartSessionDue(int count) {
    return 'START SESSION ($count TO REVIEW)';
  }

  @override
  String get cefrA1Label => 'Level A1 · Beginner';

  @override
  String get cefrA2Label => 'Level A2 · Elementary';

  @override
  String get cefrB1Label => 'Level B1 · Intermediate';

  @override
  String get cefrB2Label => 'Level B2 · Advanced';

  @override
  String get cefrA1ShortLabel => 'A1 Beginner';

  @override
  String get cefrA2ShortLabel => 'A2 Elementary';

  @override
  String get cefrB1ShortLabel => 'B1 Intermediate';

  @override
  String get cefrB2ShortLabel => 'B2 Advanced';

  @override
  String get cefrA1Description =>
      'Everyday basic vocabulary (greetings, numbers, food, common verbs).';

  @override
  String get cefrA2Description =>
      'Common situations (routine, shopping, weather, past tense).';

  @override
  String get cefrB1Description =>
      'Independence and expression (travel, work, opinions).';

  @override
  String get cefrB2Description =>
      'Advanced mastery (nuances, technical discussions).';

  @override
  String get learningLanguageEn => 'English';

  @override
  String get learningLanguageFr => 'French';

  @override
  String get learningLanguageDe => 'German';

  @override
  String get learningLanguageRo => 'Romanian';

  @override
  String get practiceModeCanvas => 'Handwriting';

  @override
  String get practiceModeCloze => 'Fill in the blanks';

  @override
  String get practiceModeMatching => 'Matching';

  @override
  String get sessionPreparing => 'Preparing your session...';

  @override
  String get sessionFinishedTitle => 'SESSION FINISHED';

  @override
  String get sessionCongratulations => 'CONGRATULATIONS!';

  @override
  String get sessionCompletedAllWords =>
      'You completed all the words planned for this session.';

  @override
  String get sessionValidated => 'PASSED';

  @override
  String get sessionToReview => 'TO REVIEW';

  @override
  String get sessionBackHome => 'BACK HOME';

  @override
  String sessionCardCounter(int current, int total) {
    return 'CARD $current / $total';
  }

  @override
  String get sessionDisableTts => 'Disable text-to-speech';

  @override
  String get sessionEnableTts => 'Enable text-to-speech';

  @override
  String get sessionModeCanvasShort => 'WRITING';

  @override
  String get sessionModeClozeShort => 'CLOZE';

  @override
  String get sessionModeMatchingShort => 'MATCHING';

  @override
  String get sessionLoadError => 'Loading error';

  @override
  String get dockTabHome => 'Home';

  @override
  String get dockTabVocabulary => 'Vocabulary';

  @override
  String get dockTabReferentiel => 'Reference';

  @override
  String get dockTabDomains => 'Domains';

  @override
  String onboardingLanguageComingSoon(String name) {
    return '$name · coming soon';
  }

  @override
  String get onboardingWelcome => 'Welcome to Motio';

  @override
  String get onboardingSubtitle =>
      'Learn vocabulary with spaced repetition and handwriting.';

  @override
  String get onboardingLearnedLanguageSection => 'LEARNED LANGUAGE';

  @override
  String get onboardingOtherLanguage => 'Other language';

  @override
  String get onboardingStartingLevelSection => 'STARTING LEVEL';

  @override
  String onboardingRecommendedLevel(String code) {
    return 'Placement test · recommended level: $code';
  }

  @override
  String onboardingLearningSummary(String language, String code) {
    return 'Learning language: $language · level $code';
  }

  @override
  String get onboardingIDontKnow => 'I DON\'T KNOW';

  @override
  String get onboardingStart => 'START';

  @override
  String get placementRecommendedLevel => 'RECOMMENDED LEVEL';

  @override
  String get placementUseLevel => 'USE THIS LEVEL';

  @override
  String get placementChooseOtherLevel => 'CHOOSE ANOTHER LEVEL';

  @override
  String get placementTitle => 'PLACEMENT TEST';

  @override
  String get placementSkip => 'SKIP';

  @override
  String placementProgress(String code, int index, int total) {
    return 'Level $code · word $index/$total';
  }

  @override
  String get placementDoYouKnowWord => 'Do you know this word?';

  @override
  String get placementDontKnow => 'I DON\'T KNOW IT';

  @override
  String get placementKnow => 'I KNOW IT';

  @override
  String get referentielTitle => 'REFERENCE';

  @override
  String referentielLearnedLanguageBanner(String lang) {
    return 'Learned language · $lang';
  }

  @override
  String get referentielStudioMode => 'STUDIO';

  @override
  String get referentielLearnerMode => 'LEARNER';

  @override
  String get referentielLessonsTab => 'LESSONS';

  @override
  String get referentielConjugationsTab => 'CONJUGATIONS';

  @override
  String get referentielDeclensionsTab => 'DECLENSIONS';

  @override
  String get referentielNewLesson => 'NEW LESSON';

  @override
  String get referentielNewVerb => 'NEW VERB';

  @override
  String get referentielNewDeclension => 'NEW DECLENSION';

  @override
  String get referentielJsonAndAi => 'JSON & AI';

  @override
  String get referentielFilterHint => 'Filter...';

  @override
  String get referentielIrregularFilter => 'IRR.';

  @override
  String get referentielAllPos => 'ALL POS';

  @override
  String referentielLoadError(String error) {
    return 'Error: $error';
  }

  @override
  String get referentielNoLessons => 'No lessons available for this language.';

  @override
  String referentielEmptyLessonsLearner(String lang) {
    return 'No published lessons in $lang yet.';
  }

  @override
  String get referentielEmptyLessonsBody =>
      'The referential for this language is under construction. Open the Studio to write or import pedagogical content.';

  @override
  String get referentielEmptyOpenStudio => 'OPEN THE STUDIO';

  @override
  String get referentielEmptyLessonsStudio =>
      'No lessons for this language. Import a JSON bundle or create a lesson.';

  @override
  String referentielLessonSubtitle(
    String level,
    int order,
    int blocks,
    int exercises,
  ) {
    return '$level · Order $order · $blocks block(s) · $exercises exercise(s)';
  }

  @override
  String get referentielDraft => 'DRAFT';

  @override
  String get referentielNoConjugations => 'No conjugation found.';

  @override
  String referentielAuxiliaries(String aux) {
    return 'aux: $aux';
  }

  @override
  String referentielFormCount(int count) {
    return '$count form(s)';
  }

  @override
  String get referentielIrregularBadge => 'IRR';

  @override
  String get referentielDefectiveBadge => 'DEF';

  @override
  String get referentielPronominalBadge => 'PRON';

  @override
  String get referentielNeedsReviewBadge => 'NEEDS REVIEW';

  @override
  String get referentielInvariableBadge => 'INV';

  @override
  String get referentielNoDeclensions => 'No declension found.';

  @override
  String get lessonTitle => 'LESSON';

  @override
  String get lessonNotFound => 'Lesson not found.';

  @override
  String get lessonStudentPreview => 'STUDENT PREVIEW';

  @override
  String lessonLevelTitle(String level) {
    return 'LESSON $level';
  }

  @override
  String get lessonEditInStudio => 'Edit in Studio';

  @override
  String get lessonPreviewBadge => 'PREVIEW';

  @override
  String get lessonLinkedConjugations => 'LINKED CONJUGATIONS';

  @override
  String get lessonLinkedDeclensions => 'LINKED DECLENSIONS';

  @override
  String get lessonPractice => 'PRACTICE';

  @override
  String get lessonBlockTypeRule => 'Rule';

  @override
  String get lessonBlockTypeException => 'Exception';

  @override
  String get lessonBlockTypeTip => 'Tip';

  @override
  String get lessonBlockTypeTable => 'Table';

  @override
  String get exerciseTypeCloze => 'Cloze text';

  @override
  String get exerciseTypeQcm => 'Multiple choice';

  @override
  String get exerciseTypeTransformation => 'Transformation';

  @override
  String get exerciseTypeTranscription => 'Transcription';

  @override
  String get declensionPosNoun => 'Noun';

  @override
  String get declensionPosAdj => 'Adjective';

  @override
  String get declensionPosDet => 'Determiner';

  @override
  String get declensionTitle => 'DECLENSION';

  @override
  String get declensionNotFound => 'Declension card not found.';

  @override
  String get declensionInvariable => 'Invariable';

  @override
  String get declensionWeak => 'Weak (DEF)';

  @override
  String get declensionMixed => 'Mixed (INDEF)';

  @override
  String get declensionStrong => 'Strong (ZERO)';

  @override
  String get conjugationTitle => 'CONJUGATION';

  @override
  String get conjugationNotFound => 'Conjugation card not found.';

  @override
  String conjugationSeeInVocabulary(String term) {
    return 'See “$term” in Vocabulary';
  }

  @override
  String get conjugationNotAttested =>
      '— (not attested for this defective verb)';

  @override
  String conjugationAuxiliaries(String aux) {
    return 'Aux: $aux';
  }

  @override
  String get conjugationPronominal => 'Pronominal';

  @override
  String conjugationPronominalWithCase(String reflexiveCase) {
    return 'Pronominal ($reflexiveCase)';
  }

  @override
  String get conjugationIrregular => 'Irregular';

  @override
  String get conjugationDefective => 'Defective';

  @override
  String conjugationVariants(String variants) {
    return 'Variants: $variants';
  }

  @override
  String get practiceTitle => 'PRACTICE';

  @override
  String get practiceNoExercises => 'No exercise available for this lesson.';

  @override
  String get practiceResultsTitle => 'RESULTS';

  @override
  String practiceScore(String points, int total) {
    return 'Score: $points / $total';
  }

  @override
  String get practiceFinish => 'FINISH';

  @override
  String practiceExerciseCounter(int index, int total) {
    return 'EXERCISE $index/$total';
  }

  @override
  String get practiceDynamicQuiz => 'DYNAMIC QUIZ';

  @override
  String get practiceIrregularWord => 'IRREGULAR';

  @override
  String get practiceYourAnswer => 'Your answer';

  @override
  String get practiceTypeExactForm => 'Type the exact form...';

  @override
  String get practiceSubmit => 'SUBMIT';

  @override
  String practiceExpectedAnswer(String answer) {
    return 'Expected answer: $answer';
  }

  @override
  String get practiceNext => 'NEXT';

  @override
  String get practiceSeeScore => 'SEE SCORE';

  @override
  String get studioImportExportTitle => 'IMPORT / EXPORT & AI';

  @override
  String get studioNoActiveLanguage => 'No active language.';

  @override
  String studioBundleTitle(String code) {
    return 'BUNDLE $code · IMPORT / EXPORT';
  }

  @override
  String get studioCopyAiPrompt => 'COPY AI PROMPT';

  @override
  String studioAiPromptCopied(String code) {
    return 'AI prompt ($code) copied to clipboard.';
  }

  @override
  String get studioExportJson => 'EXPORT JSON';

  @override
  String get studioBundleExported => 'JSON bundle exported and copied.';

  @override
  String get studioJsonBundleLabel => 'JSON Bundle v1.3 (paste or edit)';

  @override
  String get studioImporting => 'IMPORTING...';

  @override
  String get studioImportUpsert => 'IMPORT (UPSERT)';

  @override
  String get studioImportSuccess => 'IMPORT SUCCESSFUL (DRAFTS)';

  @override
  String get studioImportErrors => 'BLOCKING ERRORS';

  @override
  String studioImportUpsertReport(
    int conjugations,
    int declensions,
    int lessons,
  ) {
    return 'Upsert: $conjugations conjugation(s), $declensions declension(s), $lessons lesson(s).';
  }

  @override
  String get studioCompletenessWarnings => 'Completeness warnings:';

  @override
  String studioCreatedSkeletons(String skeletons) {
    return 'Created skeletons: $skeletons';
  }

  @override
  String studioBackToDrafts(String records) {
    return 'Back to drafts: $records';
  }

  @override
  String get studioConjugationEditorTitle => 'CONJUGATION EDITOR';

  @override
  String get studioDeclensionEditorTitle => 'DECLENSION EDITOR';

  @override
  String get studioLessonEditorTitle => 'LESSON EDITOR';

  @override
  String studioEditRecord(String lemma) {
    return 'EDIT $lemma';
  }

  @override
  String get studioSave => 'SAVE';

  @override
  String get studioLemmaInfinitive => 'Lemma / Infinitive';

  @override
  String get studioVerbGroup => 'Verb group';

  @override
  String get studioAuxiliaries => 'Auxiliaries';

  @override
  String get studioPronominalVerb => 'Pronominal verb';

  @override
  String get studioReflexiveCase => 'Reflexive case';

  @override
  String get studioIrregularVerb => 'Irregular verb';

  @override
  String get studioDefectiveVerb => 'Defective verb (missing cells shown as —)';

  @override
  String get studioPublishedLocked => 'Published (locked: forms need review)';

  @override
  String get studioPublishedVisible => 'Published (visible to learners)';

  @override
  String get studioTeachingNote => 'Teaching note (FR)';

  @override
  String get studioFormsByParadigm => 'FORMS BY PARADIGM';

  @override
  String get studioFormSlotDefault => 'Form';

  @override
  String get studioAdd => 'Add';

  @override
  String get studioInflectedFormHint => 'Inflected form...';

  @override
  String get studioNeedsReviewTooltip => 'Needs review (needs_review)';

  @override
  String get studioPronoun => 'Pronoun';

  @override
  String get studioVerbPart => 'Verb part';

  @override
  String get studioExceptionNote => 'Exception note (FR)';

  @override
  String get studioDeclensionsDisabled =>
      'Declensions are not enabled for this language.';

  @override
  String get studioLemma => 'Lemma';

  @override
  String get studioPos => 'Part of speech (POS)';

  @override
  String get studioIntrinsicGender => 'Intrinsic gender';

  @override
  String get studioDeclensionClass => 'Declension class (NOUN)';

  @override
  String get studioIrregularWord => 'Irregular word';

  @override
  String get studioInvariableWord => 'Invariable word';

  @override
  String get studioFormsGrid => 'FORMS GRID';

  @override
  String get studioCompleteFormHint => 'Complete form...';

  @override
  String get studioNeedsReviewShort => 'Needs review';

  @override
  String get studioArticle => 'Article';

  @override
  String get studioBareWord => 'Bare word';

  @override
  String get studioLessonTitleFr => 'Title (FR)';

  @override
  String get studioLessonSlug => 'ASCII slug (e.g. subjunctive-present)';

  @override
  String get studioLevel => 'Level';

  @override
  String get studioOrder => 'Order';

  @override
  String studioLinkedVerbs(int count) {
    return 'Linked verbs ($count) & target tenses';
  }

  @override
  String studioLinkedDeclensions(int count) {
    return 'Linked declensions ($count) & target cases';
  }

  @override
  String get studioTeachingBlocks => 'TEACHING BLOCKS';

  @override
  String get studioAddBlock => 'ADD BLOCK';

  @override
  String get studioAddExercise => 'ADD EXERCISE';

  @override
  String get studioNewBlock => 'New block';

  @override
  String get studioNewExercise => 'New exercise';

  @override
  String get studioType => 'Type';

  @override
  String get studioTitle => 'Title';

  @override
  String get studioContent => 'Content';

  @override
  String get studioHeadersCsv => 'Headers (comma-separated)';

  @override
  String get studioRowsCsv => 'Rows (1 per line, comma-separated columns)';

  @override
  String get studioCancel => 'CANCEL';

  @override
  String get studioPrompt => 'Prompt';

  @override
  String get studioBeforeGap => 'Before the gap';

  @override
  String get studioAfterGap => 'After the gap';

  @override
  String get practiceExpectedAnswerLabel => 'Expected answer';

  @override
  String get studioDistractorsCsv => 'Distractors (comma-separated)';

  @override
  String get studioExplanation => 'Explanation';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonBack => 'Back';

  @override
  String get settingsTitle => 'SETTINGS';

  @override
  String get settingsSectionLearning => 'LEARNING';

  @override
  String get settingsLearnedLanguage => 'Learned language';

  @override
  String settingsLearnedLanguageSubtitle(String lang) {
    return '$lang · source of truth for speech synthesis and content.';
  }

  @override
  String get settingsChangeLanguageWarning =>
      'SRS progress and lessons are stored per language. Changing the learned language switches vocabulary, lessons and reviews to the new language.';

  @override
  String get settingsChangeLanguageConfirm => 'Change language';

  @override
  String get settingsRechooseOnboarding => 'RECHOOSE VIA ONBOARDING';

  @override
  String settingsActiveCecrLevel(String code) {
    return 'ACTIVE CEFR LEVEL: $code';
  }

  @override
  String get settingsReviewableView => 'Available for review.';

  @override
  String get settingsSectionLevelUp => 'LEVEL UP';

  @override
  String settingsLevelUpAccept(String code) {
    return 'SWITCH TO $code';
  }

  @override
  String get settingsLevelUpLater => 'LATER';

  @override
  String get settingsSectionInterfaceLanguage => 'INTERFACE LANGUAGE';

  @override
  String get settingsInterfaceLanguageFr => 'Français';

  @override
  String get settingsInterfaceLanguageEn => 'English';

  @override
  String get settingsSectionTts => 'VOICE & READING (TTS)';

  @override
  String get settingsAutoPlayTitle => 'Speak sentences aloud';

  @override
  String get settingsAutoPlaySubtitle =>
      'Reads the sentence once the word is validated (passed or failed).';

  @override
  String get settingsAvailableVoices => 'AVAILABLE VOICES';

  @override
  String get settingsVoicesLoadError => 'Unable to load voices.';

  @override
  String get settingsNoVoices =>
      'No voice detected for this language. The system default voice will be used.';

  @override
  String get settingsDefaultVoice => 'System default voice';

  @override
  String get settingsVoiceFemale => 'female voice';

  @override
  String get settingsVoiceMale => 'male voice';

  @override
  String get settingsVoiceUnknownGender => 'unknown gender';

  @override
  String get settingsListenToVoice => 'Listen to this voice';

  @override
  String get settingsSpeed => 'Speed';

  @override
  String get settingsPitch => 'Pitch';

  @override
  String get settingsVolume => 'Volume';

  @override
  String get settingsListenExample => 'LISTEN TO A SAMPLE';

  @override
  String get settingsSectionData => 'DATA';

  @override
  String get settingsResetEntryTitle => 'Start over';

  @override
  String get settingsResetEntrySubtitle =>
      'Reset SRS progress, delete words added from Tatoeba or restart onboarding.';

  @override
  String get settingsSectionAbout => 'ABOUT';

  @override
  String settingsVersion(String version) {
    return 'Motio · version $version';
  }

  @override
  String get settingsContentSources => 'Sources of embedded content:';

  @override
  String get settingsCredits =>
      'Wiktionary (CC BY-SA 4.0) · wiktionary.org\nTatoeba (CC BY 2.0 FR) · tatoeba.org\nUniMorph (CC BY-SA 4.0) · unimorph.github.io\nwordfreq frequency wordlists — © Robyn Speer 2022, rspeer/wordfreq v3.0.2 (CC BY-SA 4.0) · doi.org/10.5281/zenodo.7199437';

  @override
  String get settingsRestartOnboardingTitle => 'Restart onboarding?';

  @override
  String get settingsRestartOnboardingContent =>
      'You will re-choose the learned language and the starting level. Your progress is not deleted.';

  @override
  String get settingsRestartOnboardingConfirm => 'Restart';

  @override
  String settingsSwitchLevelTitle(String code) {
    return 'Switch to $code?';
  }

  @override
  String settingsSwitchLevelContent(String code) {
    return 'Content from $code will become your active level. Levels already covered remain available in review.';
  }

  @override
  String settingsSwitchLevelConfirm(String code) {
    return 'Switch to $code';
  }

  @override
  String get settingsResetDialogTitle => 'Start over?';

  @override
  String get settingsResetFinalTitle => 'Start everything over?';

  @override
  String get settingsResetIntro =>
      'Choose what you want to reset. You can cancel everything until the final step. The embedded referential (built-in vocabulary, grammar, conjugations, declensions) is never deleted.';

  @override
  String get settingsResetProgressTitle => 'Reset progress';

  @override
  String get settingsResetProgressSubtitle =>
      'Wipe SRS progress (reviews, mastery) and lessons.';

  @override
  String get settingsResetTatoebaTitle => 'Delete words added from Tatoeba';

  @override
  String get settingsResetTatoebaSubtitle =>
      'Words you added yourself; the built-in referential is kept.';

  @override
  String get settingsResetOnboardingTitle => 'Restart onboarding';

  @override
  String get settingsResetOnboardingSubtitle =>
      'Re-choose the learned language and the starting level (A1→B2).';

  @override
  String get settingsResetRecapTitle => 'Operation summary:';

  @override
  String get settingsResetRecapProgress => 'SRS progress starts from zero.';

  @override
  String get settingsResetRecapTatoeba =>
      'Words added from Tatoeba will be deleted (the embedded referential is kept).';

  @override
  String get settingsResetRecapOnboarding =>
      'Onboarding will restart: new language and new starting level.';

  @override
  String get settingsResetIrreversible => 'This action is final.';

  @override
  String get settingsResetContinue => 'CONTINUE';

  @override
  String get settingsResetConfirm => 'START OVER';

  @override
  String settingsUnlockTitle(String code) {
    return 'Level $code locked';
  }

  @override
  String settingsUnlockProgress(int masteredWords, int requiredWords) {
    return '$masteredWords/$requiredWords words mastered';
  }

  @override
  String get settingsUnlockLater => 'Later';

  @override
  String get settingsUnlockManualConfirm => 'I am sure of my level';

  @override
  String settingsUnlockNowTitle(String code) {
    return 'Unlock $code immediately?';
  }

  @override
  String settingsUnlockNowContent(String code) {
    return 'You will access all content from $code without having reached the mastery criterion. This action is final.';
  }

  @override
  String settingsUnlockNowConfirm(String code) {
    return 'Unlock $code';
  }

  @override
  String get levelUpBannerTitle => 'LEVEL UP';

  @override
  String levelUpBannerAccept(String code) {
    return 'SWITCH TO $code';
  }

  @override
  String get levelUpBannerLater => 'LATER';

  @override
  String levelUnlockRequirement(
    int percent,
    String prerequisite,
    int masteredWords,
    int requiredWords,
    String target,
  ) {
    return 'Master $percent% of the $prerequisite corpus ($masteredWords/$requiredWords words) to unlock $target.';
  }

  @override
  String levelUpSuggestionMessage(int percent, String current, String target) {
    return 'Well done, you have mastered $percent% of level $current → switch to $target?';
  }

  @override
  String get learningResetDone => 'Reset completed.';

  @override
  String learningResetDoneDetails(String details) {
    return 'Reset completed: $details.';
  }

  @override
  String learningResetProgressPart(int count) {
    return '$count review states reset';
  }

  @override
  String learningResetLessonsPart(int count) {
    return '$count lessons reset';
  }

  @override
  String learningResetWordsPart(int count) {
    return '$count added words deleted';
  }

  @override
  String get domainsTitle => 'DOMAINS & PROGRESS';

  @override
  String domainsLevelRevision(String code) {
    return 'REVIEW $code';
  }

  @override
  String domainsWordQuota(int count, int quota) {
    return '$count / $quota words';
  }

  @override
  String domainsCoverage(String lang) {
    return 'COVERAGE $lang';
  }

  @override
  String get domainsQuotaReached => 'Quota reached';

  @override
  String domainsRemaining(int count) {
    return '$count words remaining';
  }

  @override
  String domainsCoverageError(String err) {
    return 'Coverage unavailable: $err';
  }

  @override
  String domainsMasteredBadge(int count) {
    return 'MASTERED: $count';
  }

  @override
  String domainsReviewBadge(int count) {
    return 'REVIEW: $count';
  }

  @override
  String domainsLearningBadge(int count) {
    return 'IN PROGRESS: $count';
  }

  @override
  String domainsNewBadge(int count) {
    return 'NEW: $count';
  }

  @override
  String domainsProgressError(String err) {
    return 'Error computing progress: $err';
  }

  @override
  String domainsCount(int count) {
    return 'DOMAINS ($count)';
  }

  @override
  String domainsLevelLabel(String code) {
    return 'Level $code';
  }

  @override
  String get domainsEmpty => 'No words listed in this level yet.';

  @override
  String get domainsEnrichCta => 'Enrich this level in 1 click';

  @override
  String get domainsEnrichExpandedCta => 'Enrich my level in 1 click';

  @override
  String domainsCategorySubtitle(String name, int count) {
    return '$name · $count word(s)';
  }

  @override
  String domainsMastery(int percent, int masteredCount, int totalCount) {
    return 'Mastery: $percent% ($masteredCount/$totalCount)';
  }

  @override
  String domainsStudied(int count) {
    return '$count studied';
  }

  @override
  String get domainsStatusEmpty => 'Empty';

  @override
  String get domainsStatusMastered => 'Mastered';

  @override
  String get domainsStatusInProgress => 'In progress';

  @override
  String get domainsStatusNotStarted => 'Not started';

  @override
  String get domainsListenWord => 'Listen to the word';

  @override
  String get domainsOtherTatoebaExamples => 'More Tatoeba examples';

  @override
  String get domainsPracticeTooltip => 'Practice this card';

  @override
  String get enrichTitle => 'ENRICHMENT';

  @override
  String get enrichDoneTitle => 'Enrichment completed';

  @override
  String get enrichCancelledTitle => 'Enrichment interrupted';

  @override
  String get enrichCancelledMessage =>
      'Words already added are kept. Run “Enrich my level” again to complete.';

  @override
  String get enrichUnknownError => 'Unknown error.';

  @override
  String enrichFailedMessage(String err) {
    return 'Error during enrichment: $err';
  }

  @override
  String enrichIdleTitle(String code) {
    return 'ENRICH MY LEVEL $code';
  }

  @override
  String enrichIdleDescription(String code) {
    return 'Motio automatically fetches Tatoeba sentences, extracts the level $code words, translates them and adds them to your collection — with no choices to make.';
  }

  @override
  String enrichCoverage(String code, int count, int quota) {
    return '$code coverage: $count / $quota words';
  }

  @override
  String enrichQuotaReached(String code) {
    return 'Level $code quota already covered: nothing to enrich for now.';
  }

  @override
  String get enrichCta => 'ENRICH MY LEVEL';

  @override
  String enrichProgressTitle(String code) {
    return 'ENRICHING $code';
  }

  @override
  String get enrichProgressHint =>
      'The operation may take a few minutes: it is automatic.';

  @override
  String enrichProgressCounter(int covered, int target) {
    return '$covered / $target words added';
  }

  @override
  String enrichSentences(int count) {
    return '$count sentences analyzed';
  }

  @override
  String get enrichCancel => 'CANCEL';

  @override
  String enrichResultSummary(int added, String code, int sentences) {
    return '$added words added to $code · $sentences sentences analyzed';
  }

  @override
  String get enrichContinueCta => 'CONTINUE ENRICHMENT';

  @override
  String get enrichSuspendedTitle => 'ENRICHMENT SUSPENDED';

  @override
  String get enrichRetry => 'RETRY';

  @override
  String get wiktionaryDetailsTitle => 'Definitions and details';

  @override
  String get wiktionaryNoData => 'No additional data available on Wiktionary.';

  @override
  String get wiktionaryFrenchBridge => 'LINK WITH FRENCH';

  @override
  String get wiktionaryDefinitions => 'Definitions:';

  @override
  String wiktionaryExample(String example) {
    return 'E.g. \"$example\"';
  }

  @override
  String get wiktionarySynonyms => 'Synonyms:';

  @override
  String get wiktionaryTranslations => 'Translations:';

  @override
  String wiktionaryEtymology(String etymology) {
    return 'Etymology: $etymology';
  }

  @override
  String get wiktionaryLoading => 'Loading from Wiktionary...';

  @override
  String get wiktionaryLoadError => 'Error loading additional data.';

  @override
  String get tatoebaSheetTitle => 'TATOEBA SENTENCES IN CONTEXT';

  @override
  String get tatoebaReloadTooltip => 'Draw other sentences';

  @override
  String get tatoebaLoadError =>
      'Unable to load example sentences.\nCheck your internet connection.';

  @override
  String tatoebaNoExamples(String term) {
    return 'No additional examples found on Tatoeba for \"$term\".';
  }

  @override
  String get tatoebaListenSentence => 'Listen to the sentence';

  @override
  String tatoebaSentenceLicense(int id, String license) {
    return 'Tatoeba #$id · $license';
  }

  @override
  String canvasTranslation(String translation) {
    return 'Meaning in French: $translation';
  }

  @override
  String canvasTargetWord(String term) {
    return 'TARGET WORD: $term';
  }

  @override
  String get canvasAnalyzing => 'Analyzing handwriting...';

  @override
  String canvasRecognizedMatch(String recognized) {
    return 'Recognized: \"$recognized\" ✓ Word validated!';
  }

  @override
  String canvasRecognizedMismatch(String recognized) {
    return 'Recognized: \"$recognized\" ✗';
  }

  @override
  String get canvasNotRecognized => 'Not recognized';

  @override
  String get canvasAutoAdvance => 'Moving on automatically...';

  @override
  String canvasExpected(String term) {
    return 'Expected: \"$term\". Clear to try again or tap REVEAL.';
  }

  @override
  String canvasSuggestions(String candidates) {
    return 'Suggestions: [$candidates]';
  }

  @override
  String get canvasContinue => 'CONTINUE';

  @override
  String get canvasClear => 'CLEAR';

  @override
  String get canvasHide => 'HIDE';

  @override
  String get canvasTracing => 'TRACING';

  @override
  String get canvasAnalyzingShort => 'ANALYZING...';

  @override
  String get canvasCheck => 'CHECK';

  @override
  String get canvasReveal => 'REVEAL';

  @override
  String get canvasToReview => 'REVIEW AGAIN';

  @override
  String get canvasMemorized => 'MEMORIZED';

  @override
  String clozeTranslation(String translation) {
    return 'Translation: $translation';
  }

  @override
  String get clozeChooseExact => 'CHOOSE THE EXACT TERM:';

  @override
  String get clozeCorrect => 'Great! The word is validated in context.';

  @override
  String clozeRecall(String term, String translation) {
    return 'Reminder: \"$term\" = $translation';
  }

  @override
  String matchingPairsCounter(int matched, int total) {
    return 'MATCHED PAIRS: $matched / $total';
  }

  @override
  String get matchingReset => 'Reset';

  @override
  String get matchingEnglish => 'ENGLISH';

  @override
  String get matchingFrench => 'FRENCH';

  @override
  String get inkSubtitle => 'Handwriting recognition';

  @override
  String get inkChecking => 'Checking language models...';

  @override
  String inkDownloading(String lang) {
    return 'Downloading model ($lang)...';
  }

  @override
  String get inkDownloadHint =>
      'A connection is required to initialize handwriting recognition (English / French).';

  @override
  String get inkDownloadError => 'An error occurred during download.';

  @override
  String get inkIgnore => 'SKIP';

  @override
  String get inkRetry => 'RETRY';

  @override
  String get inkReady => 'Recognition models ready!';

  @override
  String get inkContinue => 'CONTINUE';

  @override
  String get practiceFeedbackExact => 'Correct!';

  @override
  String get practiceFeedbackAlmost => 'Almost — mind the accents';

  @override
  String get practiceFeedbackIncorrect => 'Incorrect.';

  @override
  String get responsiveSelectItemHint => 'Select an item to view its details.';

  @override
  String get dockUtilityEnrich => 'Enrich';

  @override
  String get dockUtilitySettings => 'Settings';

  @override
  String get referentielOpenFullScreen => 'Full screen';

  @override
  String get studioImportReportTitle => 'IMPORT & VALIDATION REPORT';

  @override
  String get studioImportReportEmpty =>
      'No import run yet. Paste a JSON bundle or export the active language data to inspect the validation report here.';

  @override
  String get practiceModeAdaptive => 'Adaptive · Lingvist';

  @override
  String get dashboardModeAdaptiveDesc =>
      'Progressive path: guided to active recall based on mastery';

  @override
  String get sessionModeAdaptiveShort => 'ADAPTIVE';

  @override
  String get sessionCardStatusRelearning => 'RELEARNING';

  @override
  String get sessionCardStatusNew => 'NEW';

  @override
  String sessionToConsolidateNext(int count) {
    return '$count word(s) scheduled for next session consolidation.';
  }

  @override
  String get clozeTypeMissingWord => 'TYPE THE MISSING WORD:';

  @override
  String get clozeAnswerHint => 'Your answer...';

  @override
  String get clozeSubmit => 'SUBMIT';

  @override
  String get clozeShowHint => 'HINT';

  @override
  String clozeHintPattern(String hint) {
    return 'Hint: $hint';
  }

  @override
  String get clozeCorrectWithHint => 'Found with hint: will return unassisted.';

  @override
  String get canvasUsedTracingHint =>
      'Tracing aid used: this word will return unassisted.';

  @override
  String matchingMistakeWarning(int count) {
    return '$count mistake(s) on target: this word will return for relearning.';
  }
}
