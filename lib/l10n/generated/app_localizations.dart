import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In fr, this message translates to:
  /// **'Motio'**
  String get appTitle;

  /// No description provided for @commonEnrichTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Enrichir mon niveau'**
  String get commonEnrichTooltip;

  /// No description provided for @commonSettingsTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get commonSettingsTooltip;

  /// No description provided for @vocabularyTitle.
  ///
  /// In fr, this message translates to:
  /// **'VOCABULAIRE'**
  String get vocabularyTitle;

  /// No description provided for @vocabularySearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un mot ou une traduction...'**
  String get vocabularySearchHint;

  /// No description provided for @vocabularyAllCategories.
  ///
  /// In fr, this message translates to:
  /// **'TOUTES'**
  String get vocabularyAllCategories;

  /// No description provided for @vocabularyReviewLevelChip.
  ///
  /// In fr, this message translates to:
  /// **'RÉVISION {code}'**
  String vocabularyReviewLevelChip(String code);

  /// No description provided for @vocabularyLevelChip.
  ///
  /// In fr, this message translates to:
  /// **'NIVEAU {code}'**
  String vocabularyLevelChip(String code);

  /// No description provided for @vocabularyAllStatuses.
  ///
  /// In fr, this message translates to:
  /// **'TOUS STATUTS'**
  String get vocabularyAllStatuses;

  /// No description provided for @vocabularyStatusDue.
  ///
  /// In fr, this message translates to:
  /// **'À réviser'**
  String get vocabularyStatusDue;

  /// No description provided for @vocabularyStatusLearning.
  ///
  /// In fr, this message translates to:
  /// **'En apprentissage'**
  String get vocabularyStatusLearning;

  /// No description provided for @vocabularyStatusReview.
  ///
  /// In fr, this message translates to:
  /// **'En révision'**
  String get vocabularyStatusReview;

  /// No description provided for @vocabularyStatusMastered.
  ///
  /// In fr, this message translates to:
  /// **'Maîtrisé'**
  String get vocabularyStatusMastered;

  /// No description provided for @vocabularyStatusNew.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau'**
  String get vocabularyStatusNew;

  /// No description provided for @vocabularyEmptySearch.
  ///
  /// In fr, this message translates to:
  /// **'Aucun mot ne correspond à votre recherche.'**
  String get vocabularyEmptySearch;

  /// No description provided for @vocabularyLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur : {error}'**
  String vocabularyLoadError(String error);

  /// No description provided for @vocabularyOtherTatoebaSentences.
  ///
  /// In fr, this message translates to:
  /// **'Autres phrases Tatoeba'**
  String get vocabularyOtherTatoebaSentences;

  /// No description provided for @vocabularySeeConjugation.
  ///
  /// In fr, this message translates to:
  /// **'Voir la conjugaison'**
  String get vocabularySeeConjugation;

  /// No description provided for @vocabularySeeDeclension.
  ///
  /// In fr, this message translates to:
  /// **'Voir la déclinaison ({pos})'**
  String vocabularySeeDeclension(String pos);

  /// No description provided for @dashboardCurrentLevel.
  ///
  /// In fr, this message translates to:
  /// **'NIVEAU ACTUEL'**
  String get dashboardCurrentLevel;

  /// No description provided for @dashboardQuota.
  ///
  /// In fr, this message translates to:
  /// **'Quota : {count} mots'**
  String dashboardQuota(int count);

  /// No description provided for @dashboardCoverage.
  ///
  /// In fr, this message translates to:
  /// **'COUVERTURE {lang}'**
  String dashboardCoverage(String lang);

  /// No description provided for @dashboardCoverageDetails.
  ///
  /// In fr, this message translates to:
  /// **'{wordCount} / {quota} mots · reste {remaining}'**
  String dashboardCoverageDetails(int wordCount, int quota, int remaining);

  /// No description provided for @dashboardCoverageUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Couverture indisponible : {error}'**
  String dashboardCoverageUnavailable(String error);

  /// No description provided for @dashboardDueTitle.
  ///
  /// In fr, this message translates to:
  /// **'À réviser'**
  String get dashboardDueTitle;

  /// No description provided for @dashboardNewTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouveaux'**
  String get dashboardNewTitle;

  /// No description provided for @dashboardLevelCardTitle.
  ///
  /// In fr, this message translates to:
  /// **'Niveau {code}'**
  String dashboardLevelCardTitle(String code);

  /// No description provided for @dashboardDomainsProgression.
  ///
  /// In fr, this message translates to:
  /// **'DOMAINES & PROGRESSION'**
  String get dashboardDomainsProgression;

  /// No description provided for @dashboardExploreCategories.
  ///
  /// In fr, this message translates to:
  /// **'Explorer les catégories du niveau {code}'**
  String dashboardExploreCategories(String code);

  /// No description provided for @dashboardView.
  ///
  /// In fr, this message translates to:
  /// **'VOIR'**
  String get dashboardView;

  /// No description provided for @dashboardExercises.
  ///
  /// In fr, this message translates to:
  /// **'EXERCICES'**
  String get dashboardExercises;

  /// No description provided for @dashboardChooseMode.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un mode d\'exercice'**
  String get dashboardChooseMode;

  /// No description provided for @dashboardModeCanvasDesc.
  ///
  /// In fr, this message translates to:
  /// **'Écrire le mot à la main et vérifier'**
  String get dashboardModeCanvasDesc;

  /// No description provided for @dashboardModeClozeDesc.
  ///
  /// In fr, this message translates to:
  /// **'Compléter une phrase avec le bon mot'**
  String get dashboardModeClozeDesc;

  /// No description provided for @dashboardModeMatchingDesc.
  ///
  /// In fr, this message translates to:
  /// **'Associer chaque mot anglais à sa traduction'**
  String get dashboardModeMatchingDesc;

  /// No description provided for @dashboardStartSession.
  ///
  /// In fr, this message translates to:
  /// **'LANCER UNE SÉANCE'**
  String get dashboardStartSession;

  /// No description provided for @dashboardStartSessionDue.
  ///
  /// In fr, this message translates to:
  /// **'LANCER LA SÉANCE ({count} À RÉVISER)'**
  String dashboardStartSessionDue(int count);

  /// No description provided for @cefrA1Label.
  ///
  /// In fr, this message translates to:
  /// **'Niveau A1 · Débutant'**
  String get cefrA1Label;

  /// No description provided for @cefrA2Label.
  ///
  /// In fr, this message translates to:
  /// **'Niveau A2 · Élémentaire'**
  String get cefrA2Label;

  /// No description provided for @cefrB1Label.
  ///
  /// In fr, this message translates to:
  /// **'Niveau B1 · Intermédiaire'**
  String get cefrB1Label;

  /// No description provided for @cefrB2Label.
  ///
  /// In fr, this message translates to:
  /// **'Niveau B2 · Avancé'**
  String get cefrB2Label;

  /// No description provided for @cefrA1ShortLabel.
  ///
  /// In fr, this message translates to:
  /// **'A1 Débutant'**
  String get cefrA1ShortLabel;

  /// No description provided for @cefrA2ShortLabel.
  ///
  /// In fr, this message translates to:
  /// **'A2 Élémentaire'**
  String get cefrA2ShortLabel;

  /// No description provided for @cefrB1ShortLabel.
  ///
  /// In fr, this message translates to:
  /// **'B1 Intermédiaire'**
  String get cefrB1ShortLabel;

  /// No description provided for @cefrB2ShortLabel.
  ///
  /// In fr, this message translates to:
  /// **'B2 Avancé'**
  String get cefrB2ShortLabel;

  /// No description provided for @cefrA1Description.
  ///
  /// In fr, this message translates to:
  /// **'Vocabulaire de base du quotidien (salutations, chiffres, nourriture, verbes courants).'**
  String get cefrA1Description;

  /// No description provided for @cefrA2Description.
  ///
  /// In fr, this message translates to:
  /// **'Situations courantes (routine, achats, météo, passé simple).'**
  String get cefrA2Description;

  /// No description provided for @cefrB1Description.
  ///
  /// In fr, this message translates to:
  /// **'Autonomie et expression (voyages, travail, opinions).'**
  String get cefrB1Description;

  /// No description provided for @cefrB2Description.
  ///
  /// In fr, this message translates to:
  /// **'Maîtrise avancée (nuances, discussions techniques).'**
  String get cefrB2Description;

  /// No description provided for @learningLanguageEn.
  ///
  /// In fr, this message translates to:
  /// **'Anglais'**
  String get learningLanguageEn;

  /// No description provided for @learningLanguageFr.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get learningLanguageFr;

  /// No description provided for @learningLanguageDe.
  ///
  /// In fr, this message translates to:
  /// **'Allemand'**
  String get learningLanguageDe;

  /// No description provided for @learningLanguageRo.
  ///
  /// In fr, this message translates to:
  /// **'Roumain'**
  String get learningLanguageRo;

  /// No description provided for @practiceModeCanvas.
  ///
  /// In fr, this message translates to:
  /// **'Écriture manuscrite'**
  String get practiceModeCanvas;

  /// No description provided for @practiceModeCloze.
  ///
  /// In fr, this message translates to:
  /// **'Phrases à trous'**
  String get practiceModeCloze;

  /// No description provided for @practiceModeMatching.
  ///
  /// In fr, this message translates to:
  /// **'Association'**
  String get practiceModeMatching;

  /// No description provided for @sessionPreparing.
  ///
  /// In fr, this message translates to:
  /// **'Préparation de votre séance...'**
  String get sessionPreparing;

  /// No description provided for @sessionFinishedTitle.
  ///
  /// In fr, this message translates to:
  /// **'SÉANCE TERMINÉE'**
  String get sessionFinishedTitle;

  /// No description provided for @sessionCongratulations.
  ///
  /// In fr, this message translates to:
  /// **'FÉLICITATIONS !'**
  String get sessionCongratulations;

  /// No description provided for @sessionCompletedAllWords.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez complété tous les mots prévus pour cette session.'**
  String get sessionCompletedAllWords;

  /// No description provided for @sessionValidated.
  ///
  /// In fr, this message translates to:
  /// **'VALIDÉS'**
  String get sessionValidated;

  /// No description provided for @sessionToReview.
  ///
  /// In fr, this message translates to:
  /// **'À REVOIR'**
  String get sessionToReview;

  /// No description provided for @sessionBackHome.
  ///
  /// In fr, this message translates to:
  /// **'RETOUR À L\'ACCUEIL'**
  String get sessionBackHome;

  /// No description provided for @sessionCardCounter.
  ///
  /// In fr, this message translates to:
  /// **'CARTE {current} / {total}'**
  String sessionCardCounter(int current, int total);

  /// No description provided for @sessionDisableTts.
  ///
  /// In fr, this message translates to:
  /// **'Désactiver la lecture vocale'**
  String get sessionDisableTts;

  /// No description provided for @sessionEnableTts.
  ///
  /// In fr, this message translates to:
  /// **'Activer la lecture vocale'**
  String get sessionEnableTts;

  /// No description provided for @sessionModeCanvasShort.
  ///
  /// In fr, this message translates to:
  /// **'ÉCRITURE'**
  String get sessionModeCanvasShort;

  /// No description provided for @sessionModeClozeShort.
  ///
  /// In fr, this message translates to:
  /// **'PHRASES À TROUS'**
  String get sessionModeClozeShort;

  /// No description provided for @sessionModeMatchingShort.
  ///
  /// In fr, this message translates to:
  /// **'ASSOCIATION'**
  String get sessionModeMatchingShort;

  /// No description provided for @sessionLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur de chargement'**
  String get sessionLoadError;

  /// No description provided for @dockTabHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get dockTabHome;

  /// No description provided for @dockTabVocabulary.
  ///
  /// In fr, this message translates to:
  /// **'Vocabulaire'**
  String get dockTabVocabulary;

  /// No description provided for @dockTabReferentiel.
  ///
  /// In fr, this message translates to:
  /// **'Référentiel'**
  String get dockTabReferentiel;

  /// No description provided for @dockTabDomains.
  ///
  /// In fr, this message translates to:
  /// **'Domaines'**
  String get dockTabDomains;

  /// No description provided for @onboardingLanguageComingSoon.
  ///
  /// In fr, this message translates to:
  /// **'{name} · bientôt disponible'**
  String onboardingLanguageComingSoon(String name);

  /// No description provided for @onboardingWelcome.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue dans Motio'**
  String get onboardingWelcome;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Apprends du vocabulaire grâce à la répétition espacée et à l\'écriture manuscrite.'**
  String get onboardingSubtitle;

  /// No description provided for @onboardingLearnedLanguageSection.
  ///
  /// In fr, this message translates to:
  /// **'LANGUE APPRISE'**
  String get onboardingLearnedLanguageSection;

  /// No description provided for @onboardingOtherLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Autre langue'**
  String get onboardingOtherLanguage;

  /// No description provided for @onboardingStartingLevelSection.
  ///
  /// In fr, this message translates to:
  /// **'NIVEAU DE DÉPART'**
  String get onboardingStartingLevelSection;

  /// No description provided for @onboardingRecommendedLevel.
  ///
  /// In fr, this message translates to:
  /// **'Test de positionnement · niveau recommandé : {code}'**
  String onboardingRecommendedLevel(String code);

  /// No description provided for @onboardingLearningSummary.
  ///
  /// In fr, this message translates to:
  /// **'Langue apprise : {language} · niveau {code}'**
  String onboardingLearningSummary(String language, String code);

  /// No description provided for @onboardingIDontKnow.
  ///
  /// In fr, this message translates to:
  /// **'JE NE SAIS PAS'**
  String get onboardingIDontKnow;

  /// No description provided for @onboardingStart.
  ///
  /// In fr, this message translates to:
  /// **'COMMENCER'**
  String get onboardingStart;

  /// No description provided for @placementRecommendedLevel.
  ///
  /// In fr, this message translates to:
  /// **'NIVEAU RECOMMANDÉ'**
  String get placementRecommendedLevel;

  /// No description provided for @placementUseLevel.
  ///
  /// In fr, this message translates to:
  /// **'UTILISER CE NIVEAU'**
  String get placementUseLevel;

  /// No description provided for @placementChooseOtherLevel.
  ///
  /// In fr, this message translates to:
  /// **'CHOISIR UN AUTRE NIVEAU'**
  String get placementChooseOtherLevel;

  /// No description provided for @placementTitle.
  ///
  /// In fr, this message translates to:
  /// **'TEST DE POSITIONNEMENT'**
  String get placementTitle;

  /// No description provided for @placementSkip.
  ///
  /// In fr, this message translates to:
  /// **'PASSER'**
  String get placementSkip;

  /// No description provided for @placementProgress.
  ///
  /// In fr, this message translates to:
  /// **'Niveau {code} · mot {index}/{total}'**
  String placementProgress(String code, int index, int total);

  /// No description provided for @placementDoYouKnowWord.
  ///
  /// In fr, this message translates to:
  /// **'Connais-tu ce mot ?'**
  String get placementDoYouKnowWord;

  /// No description provided for @placementDontKnow.
  ///
  /// In fr, this message translates to:
  /// **'JE NE CONNAIS PAS'**
  String get placementDontKnow;

  /// No description provided for @placementKnow.
  ///
  /// In fr, this message translates to:
  /// **'JE CONNAIS'**
  String get placementKnow;

  /// No description provided for @referentielTitle.
  ///
  /// In fr, this message translates to:
  /// **'RÉFÉRENTIEL'**
  String get referentielTitle;

  /// No description provided for @referentielLearnedLanguageBanner.
  ///
  /// In fr, this message translates to:
  /// **'Langue apprise · {lang}'**
  String referentielLearnedLanguageBanner(String lang);

  /// No description provided for @referentielStudioMode.
  ///
  /// In fr, this message translates to:
  /// **'STUDIO'**
  String get referentielStudioMode;

  /// No description provided for @referentielLearnerMode.
  ///
  /// In fr, this message translates to:
  /// **'APPRENANT'**
  String get referentielLearnerMode;

  /// No description provided for @referentielLessonsTab.
  ///
  /// In fr, this message translates to:
  /// **'LEÇONS'**
  String get referentielLessonsTab;

  /// No description provided for @referentielConjugationsTab.
  ///
  /// In fr, this message translates to:
  /// **'CONJUGAISONS'**
  String get referentielConjugationsTab;

  /// No description provided for @referentielDeclensionsTab.
  ///
  /// In fr, this message translates to:
  /// **'DÉCLINAISONS'**
  String get referentielDeclensionsTab;

  /// No description provided for @referentielNewLesson.
  ///
  /// In fr, this message translates to:
  /// **'NOUVELLE LEÇON'**
  String get referentielNewLesson;

  /// No description provided for @referentielNewVerb.
  ///
  /// In fr, this message translates to:
  /// **'NOUVEAU VERBE'**
  String get referentielNewVerb;

  /// No description provided for @referentielNewDeclension.
  ///
  /// In fr, this message translates to:
  /// **'NOUVELLE DÉCLINAISON'**
  String get referentielNewDeclension;

  /// No description provided for @referentielJsonAndAi.
  ///
  /// In fr, this message translates to:
  /// **'JSON & IA'**
  String get referentielJsonAndAi;

  /// No description provided for @referentielFilterHint.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer...'**
  String get referentielFilterHint;

  /// No description provided for @referentielIrregularFilter.
  ///
  /// In fr, this message translates to:
  /// **'IRR.'**
  String get referentielIrregularFilter;

  /// No description provided for @referentielAllPos.
  ///
  /// In fr, this message translates to:
  /// **'TOUS POS'**
  String get referentielAllPos;

  /// No description provided for @referentielLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur : {error}'**
  String referentielLoadError(String error);

  /// No description provided for @referentielNoLessons.
  ///
  /// In fr, this message translates to:
  /// **'Aucune leçon disponible pour cette langue.'**
  String get referentielNoLessons;

  /// No description provided for @referentielEmptyLessonsLearner.
  ///
  /// In fr, this message translates to:
  /// **'Aucune leçon publiée en {lang} pour le moment.'**
  String referentielEmptyLessonsLearner(String lang);

  /// No description provided for @referentielEmptyLessonsBody.
  ///
  /// In fr, this message translates to:
  /// **'Le référentiel de cette langue est en cours de construction. Ouvre le Studio pour rédiger ou importer du contenu pédagogique.'**
  String get referentielEmptyLessonsBody;

  /// No description provided for @referentielEmptyOpenStudio.
  ///
  /// In fr, this message translates to:
  /// **'OUVRIR LE STUDIO'**
  String get referentielEmptyOpenStudio;

  /// No description provided for @referentielEmptyLessonsStudio.
  ///
  /// In fr, this message translates to:
  /// **'Aucune leçon pour cette langue. Importe un bundle JSON ou crée une leçon.'**
  String get referentielEmptyLessonsStudio;

  /// No description provided for @referentielLessonSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'{level} · Ordre {order} · {blocks} bloc(s) · {exercises} exercice(s)'**
  String referentielLessonSubtitle(
    String level,
    int order,
    int blocks,
    int exercises,
  );

  /// No description provided for @referentielDraft.
  ///
  /// In fr, this message translates to:
  /// **'BROUILLON'**
  String get referentielDraft;

  /// No description provided for @referentielNoConjugations.
  ///
  /// In fr, this message translates to:
  /// **'Aucune conjugaison trouvée.'**
  String get referentielNoConjugations;

  /// No description provided for @referentielAuxiliaries.
  ///
  /// In fr, this message translates to:
  /// **'aux : {aux}'**
  String referentielAuxiliaries(String aux);

  /// No description provided for @referentielFormCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} forme(s)'**
  String referentielFormCount(int count);

  /// No description provided for @referentielIrregularBadge.
  ///
  /// In fr, this message translates to:
  /// **'IRR'**
  String get referentielIrregularBadge;

  /// No description provided for @referentielDefectiveBadge.
  ///
  /// In fr, this message translates to:
  /// **'DÉF'**
  String get referentielDefectiveBadge;

  /// No description provided for @referentielPronominalBadge.
  ///
  /// In fr, this message translates to:
  /// **'PRON'**
  String get referentielPronominalBadge;

  /// No description provided for @referentielNeedsReviewBadge.
  ///
  /// In fr, this message translates to:
  /// **'À RELIRE'**
  String get referentielNeedsReviewBadge;

  /// No description provided for @referentielInvariableBadge.
  ///
  /// In fr, this message translates to:
  /// **'INV'**
  String get referentielInvariableBadge;

  /// No description provided for @referentielNoDeclensions.
  ///
  /// In fr, this message translates to:
  /// **'Aucune déclinaison trouvée.'**
  String get referentielNoDeclensions;

  /// No description provided for @lessonTitle.
  ///
  /// In fr, this message translates to:
  /// **'LEÇON'**
  String get lessonTitle;

  /// No description provided for @lessonNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Leçon introuvable.'**
  String get lessonNotFound;

  /// No description provided for @lessonStudentPreview.
  ///
  /// In fr, this message translates to:
  /// **'APERÇU ÉLÈVE'**
  String get lessonStudentPreview;

  /// No description provided for @lessonLevelTitle.
  ///
  /// In fr, this message translates to:
  /// **'LEÇON {level}'**
  String lessonLevelTitle(String level);

  /// No description provided for @lessonEditInStudio.
  ///
  /// In fr, this message translates to:
  /// **'Éditer dans le Studio'**
  String get lessonEditInStudio;

  /// No description provided for @lessonPreviewBadge.
  ///
  /// In fr, this message translates to:
  /// **'APERÇU'**
  String get lessonPreviewBadge;

  /// No description provided for @lessonLinkedConjugations.
  ///
  /// In fr, this message translates to:
  /// **'CONJUGAISONS LIÉES'**
  String get lessonLinkedConjugations;

  /// No description provided for @lessonLinkedDeclensions.
  ///
  /// In fr, this message translates to:
  /// **'DÉCLINAISONS LIÉES'**
  String get lessonLinkedDeclensions;

  /// No description provided for @lessonPractice.
  ///
  /// In fr, this message translates to:
  /// **'S\'ENTRAÎNER'**
  String get lessonPractice;

  /// No description provided for @lessonBlockTypeRule.
  ///
  /// In fr, this message translates to:
  /// **'Règle'**
  String get lessonBlockTypeRule;

  /// No description provided for @lessonBlockTypeException.
  ///
  /// In fr, this message translates to:
  /// **'Exception'**
  String get lessonBlockTypeException;

  /// No description provided for @lessonBlockTypeTip.
  ///
  /// In fr, this message translates to:
  /// **'Astuce'**
  String get lessonBlockTypeTip;

  /// No description provided for @lessonBlockTypeTable.
  ///
  /// In fr, this message translates to:
  /// **'Tableau'**
  String get lessonBlockTypeTable;

  /// No description provided for @exerciseTypeCloze.
  ///
  /// In fr, this message translates to:
  /// **'Texte à trou'**
  String get exerciseTypeCloze;

  /// No description provided for @exerciseTypeQcm.
  ///
  /// In fr, this message translates to:
  /// **'QCM'**
  String get exerciseTypeQcm;

  /// No description provided for @exerciseTypeTransformation.
  ///
  /// In fr, this message translates to:
  /// **'Transformation'**
  String get exerciseTypeTransformation;

  /// No description provided for @exerciseTypeTranscription.
  ///
  /// In fr, this message translates to:
  /// **'Transcription'**
  String get exerciseTypeTranscription;

  /// No description provided for @declensionPosNoun.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get declensionPosNoun;

  /// No description provided for @declensionPosAdj.
  ///
  /// In fr, this message translates to:
  /// **'Adjectif'**
  String get declensionPosAdj;

  /// No description provided for @declensionPosDet.
  ///
  /// In fr, this message translates to:
  /// **'Déterminant'**
  String get declensionPosDet;

  /// No description provided for @declensionTitle.
  ///
  /// In fr, this message translates to:
  /// **'DÉCLINAISON'**
  String get declensionTitle;

  /// No description provided for @declensionNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Fiche de déclinaison introuvable.'**
  String get declensionNotFound;

  /// No description provided for @declensionInvariable.
  ///
  /// In fr, this message translates to:
  /// **'Invariable'**
  String get declensionInvariable;

  /// No description provided for @declensionWeak.
  ///
  /// In fr, this message translates to:
  /// **'Faible (DEF)'**
  String get declensionWeak;

  /// No description provided for @declensionMixed.
  ///
  /// In fr, this message translates to:
  /// **'Mixte (INDEF)'**
  String get declensionMixed;

  /// No description provided for @declensionStrong.
  ///
  /// In fr, this message translates to:
  /// **'Forte (ZERO)'**
  String get declensionStrong;

  /// No description provided for @conjugationTitle.
  ///
  /// In fr, this message translates to:
  /// **'CONJUGAISON'**
  String get conjugationTitle;

  /// No description provided for @conjugationNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Fiche de conjugaison introuvable.'**
  String get conjugationNotFound;

  /// No description provided for @conjugationSeeInVocabulary.
  ///
  /// In fr, this message translates to:
  /// **'Voir « {term} » dans le Vocabulaire'**
  String conjugationSeeInVocabulary(String term);

  /// No description provided for @conjugationNotAttested.
  ///
  /// In fr, this message translates to:
  /// **'— (non attesté pour ce verbe défectif)'**
  String get conjugationNotAttested;

  /// No description provided for @conjugationAuxiliaries.
  ///
  /// In fr, this message translates to:
  /// **'Aux : {aux}'**
  String conjugationAuxiliaries(String aux);

  /// No description provided for @conjugationPronominal.
  ///
  /// In fr, this message translates to:
  /// **'Pronominal'**
  String get conjugationPronominal;

  /// No description provided for @conjugationPronominalWithCase.
  ///
  /// In fr, this message translates to:
  /// **'Pronominal ({reflexiveCase})'**
  String conjugationPronominalWithCase(String reflexiveCase);

  /// No description provided for @conjugationIrregular.
  ///
  /// In fr, this message translates to:
  /// **'Irrégulier'**
  String get conjugationIrregular;

  /// No description provided for @conjugationDefective.
  ///
  /// In fr, this message translates to:
  /// **'Défectif'**
  String get conjugationDefective;

  /// No description provided for @conjugationVariants.
  ///
  /// In fr, this message translates to:
  /// **'Variantes : {variants}'**
  String conjugationVariants(String variants);

  /// No description provided for @practiceTitle.
  ///
  /// In fr, this message translates to:
  /// **'ENTRAÎNEMENT'**
  String get practiceTitle;

  /// No description provided for @practiceNoExercises.
  ///
  /// In fr, this message translates to:
  /// **'Aucun exercice disponible pour cette leçon.'**
  String get practiceNoExercises;

  /// No description provided for @practiceResultsTitle.
  ///
  /// In fr, this message translates to:
  /// **'RÉSULTATS'**
  String get practiceResultsTitle;

  /// No description provided for @practiceScore.
  ///
  /// In fr, this message translates to:
  /// **'Score : {points} / {total}'**
  String practiceScore(String points, int total);

  /// No description provided for @practiceFinish.
  ///
  /// In fr, this message translates to:
  /// **'TERMINER'**
  String get practiceFinish;

  /// No description provided for @practiceExerciseCounter.
  ///
  /// In fr, this message translates to:
  /// **'EXERCICE {index}/{total}'**
  String practiceExerciseCounter(int index, int total);

  /// No description provided for @practiceDynamicQuiz.
  ///
  /// In fr, this message translates to:
  /// **'QUIZ DYNAMIQUE'**
  String get practiceDynamicQuiz;

  /// No description provided for @practiceIrregularWord.
  ///
  /// In fr, this message translates to:
  /// **'IRRÉGULIER'**
  String get practiceIrregularWord;

  /// No description provided for @practiceYourAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Votre réponse'**
  String get practiceYourAnswer;

  /// No description provided for @practiceTypeExactForm.
  ///
  /// In fr, this message translates to:
  /// **'Saisir la forme exacte...'**
  String get practiceTypeExactForm;

  /// No description provided for @practiceSubmit.
  ///
  /// In fr, this message translates to:
  /// **'VALIDER'**
  String get practiceSubmit;

  /// No description provided for @practiceExpectedAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Réponse attendue : {answer}'**
  String practiceExpectedAnswer(String answer);

  /// No description provided for @practiceNext.
  ///
  /// In fr, this message translates to:
  /// **'SUIVANT'**
  String get practiceNext;

  /// No description provided for @practiceSeeScore.
  ///
  /// In fr, this message translates to:
  /// **'VOIR LE SCORE'**
  String get practiceSeeScore;

  /// No description provided for @studioImportExportTitle.
  ///
  /// In fr, this message translates to:
  /// **'IMPORT / EXPORT & IA'**
  String get studioImportExportTitle;

  /// No description provided for @studioNoActiveLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Aucune langue active.'**
  String get studioNoActiveLanguage;

  /// No description provided for @studioBundleTitle.
  ///
  /// In fr, this message translates to:
  /// **'BUNDLE {code} · IMPORT / EXPORT'**
  String studioBundleTitle(String code);

  /// No description provided for @studioCopyAiPrompt.
  ///
  /// In fr, this message translates to:
  /// **'COPIER LE PROMPT IA'**
  String get studioCopyAiPrompt;

  /// No description provided for @studioAiPromptCopied.
  ///
  /// In fr, this message translates to:
  /// **'Prompt IA ({code}) copié dans le presse-papiers.'**
  String studioAiPromptCopied(String code);

  /// No description provided for @studioExportJson.
  ///
  /// In fr, this message translates to:
  /// **'EXPORTER JSON'**
  String get studioExportJson;

  /// No description provided for @studioBundleExported.
  ///
  /// In fr, this message translates to:
  /// **'Bundle JSON exporté et copié.'**
  String get studioBundleExported;

  /// No description provided for @studioJsonBundleLabel.
  ///
  /// In fr, this message translates to:
  /// **'JSON Bundle v1.3 (coller ou éditer)'**
  String get studioJsonBundleLabel;

  /// No description provided for @studioImporting.
  ///
  /// In fr, this message translates to:
  /// **'IMPORTATION...'**
  String get studioImporting;

  /// No description provided for @studioImportUpsert.
  ///
  /// In fr, this message translates to:
  /// **'IMPORTER (UPSERT)'**
  String get studioImportUpsert;

  /// No description provided for @studioImportSuccess.
  ///
  /// In fr, this message translates to:
  /// **'IMPORT RÉUSSI (BROUILLONS)'**
  String get studioImportSuccess;

  /// No description provided for @studioImportErrors.
  ///
  /// In fr, this message translates to:
  /// **'ERREURS BLOQUANTES'**
  String get studioImportErrors;

  /// No description provided for @studioImportUpsertReport.
  ///
  /// In fr, this message translates to:
  /// **'Upsert : {conjugations} conjugaison(s), {declensions} déclinaison(s), {lessons} leçon(s).'**
  String studioImportUpsertReport(
    int conjugations,
    int declensions,
    int lessons,
  );

  /// No description provided for @studioCompletenessWarnings.
  ///
  /// In fr, this message translates to:
  /// **'Avertissements de complétude :'**
  String get studioCompletenessWarnings;

  /// No description provided for @studioCreatedSkeletons.
  ///
  /// In fr, this message translates to:
  /// **'Squelettes créés : {skeletons}'**
  String studioCreatedSkeletons(String skeletons);

  /// No description provided for @studioBackToDrafts.
  ///
  /// In fr, this message translates to:
  /// **'Repassés en brouillon : {records}'**
  String studioBackToDrafts(String records);

  /// No description provided for @studioConjugationEditorTitle.
  ///
  /// In fr, this message translates to:
  /// **'ÉDITEUR CONJUGAISON'**
  String get studioConjugationEditorTitle;

  /// No description provided for @studioDeclensionEditorTitle.
  ///
  /// In fr, this message translates to:
  /// **'ÉDITEUR DÉCLINAISON'**
  String get studioDeclensionEditorTitle;

  /// No description provided for @studioLessonEditorTitle.
  ///
  /// In fr, this message translates to:
  /// **'ÉDITEUR LEÇON'**
  String get studioLessonEditorTitle;

  /// No description provided for @studioEditRecord.
  ///
  /// In fr, this message translates to:
  /// **'ÉDITER {lemma}'**
  String studioEditRecord(String lemma);

  /// No description provided for @studioSave.
  ///
  /// In fr, this message translates to:
  /// **'ENREGISTRER'**
  String get studioSave;

  /// No description provided for @studioLemmaInfinitive.
  ///
  /// In fr, this message translates to:
  /// **'Lemme / Infinitif'**
  String get studioLemmaInfinitive;

  /// No description provided for @studioVerbGroup.
  ///
  /// In fr, this message translates to:
  /// **'Groupe verbal'**
  String get studioVerbGroup;

  /// No description provided for @studioAuxiliaries.
  ///
  /// In fr, this message translates to:
  /// **'Auxiliaires'**
  String get studioAuxiliaries;

  /// No description provided for @studioPronominalVerb.
  ///
  /// In fr, this message translates to:
  /// **'Verbe pronominal'**
  String get studioPronominalVerb;

  /// No description provided for @studioReflexiveCase.
  ///
  /// In fr, this message translates to:
  /// **'Cas réfléchi'**
  String get studioReflexiveCase;

  /// No description provided for @studioIrregularVerb.
  ///
  /// In fr, this message translates to:
  /// **'Verbe irrégulier'**
  String get studioIrregularVerb;

  /// No description provided for @studioDefectiveVerb.
  ///
  /// In fr, this message translates to:
  /// **'Verbe défectif (cases absentes affichées —)'**
  String get studioDefectiveVerb;

  /// No description provided for @studioPublishedLocked.
  ///
  /// In fr, this message translates to:
  /// **'Publié (verrouillé : formes à relire)'**
  String get studioPublishedLocked;

  /// No description provided for @studioPublishedVisible.
  ///
  /// In fr, this message translates to:
  /// **'Publié (visible aux apprenants)'**
  String get studioPublishedVisible;

  /// No description provided for @studioTeachingNote.
  ///
  /// In fr, this message translates to:
  /// **'Note pédagogique (FR)'**
  String get studioTeachingNote;

  /// No description provided for @studioFormsByParadigm.
  ///
  /// In fr, this message translates to:
  /// **'FORMES PAR PARADIGME'**
  String get studioFormsByParadigm;

  /// No description provided for @studioFormSlotDefault.
  ///
  /// In fr, this message translates to:
  /// **'Forme'**
  String get studioFormSlotDefault;

  /// No description provided for @studioAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get studioAdd;

  /// No description provided for @studioInflectedFormHint.
  ///
  /// In fr, this message translates to:
  /// **'Forme fléchie...'**
  String get studioInflectedFormHint;

  /// No description provided for @studioNeedsReviewTooltip.
  ///
  /// In fr, this message translates to:
  /// **'À relire (needs_review)'**
  String get studioNeedsReviewTooltip;

  /// No description provided for @studioPronoun.
  ///
  /// In fr, this message translates to:
  /// **'Pronom'**
  String get studioPronoun;

  /// No description provided for @studioVerbPart.
  ///
  /// In fr, this message translates to:
  /// **'Partie verbale'**
  String get studioVerbPart;

  /// No description provided for @studioExceptionNote.
  ///
  /// In fr, this message translates to:
  /// **'Note d\'exception (FR)'**
  String get studioExceptionNote;

  /// No description provided for @studioDeclensionsDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Les déclinaisons ne sont pas activées pour cette langue.'**
  String get studioDeclensionsDisabled;

  /// No description provided for @studioLemma.
  ///
  /// In fr, this message translates to:
  /// **'Lemme'**
  String get studioLemma;

  /// No description provided for @studioPos.
  ///
  /// In fr, this message translates to:
  /// **'Partie du discours (POS)'**
  String get studioPos;

  /// No description provided for @studioIntrinsicGender.
  ///
  /// In fr, this message translates to:
  /// **'Genre intrinsèque'**
  String get studioIntrinsicGender;

  /// No description provided for @studioDeclensionClass.
  ///
  /// In fr, this message translates to:
  /// **'Classe de déclinaison (NOUN)'**
  String get studioDeclensionClass;

  /// No description provided for @studioIrregularWord.
  ///
  /// In fr, this message translates to:
  /// **'Mot irrégulier'**
  String get studioIrregularWord;

  /// No description provided for @studioInvariableWord.
  ///
  /// In fr, this message translates to:
  /// **'Mot invariable'**
  String get studioInvariableWord;

  /// No description provided for @studioFormsGrid.
  ///
  /// In fr, this message translates to:
  /// **'GRILLE DES FORMES'**
  String get studioFormsGrid;

  /// No description provided for @studioCompleteFormHint.
  ///
  /// In fr, this message translates to:
  /// **'Forme complète...'**
  String get studioCompleteFormHint;

  /// No description provided for @studioNeedsReviewShort.
  ///
  /// In fr, this message translates to:
  /// **'À relire'**
  String get studioNeedsReviewShort;

  /// No description provided for @studioArticle.
  ///
  /// In fr, this message translates to:
  /// **'Article'**
  String get studioArticle;

  /// No description provided for @studioBareWord.
  ///
  /// In fr, this message translates to:
  /// **'Mot nu'**
  String get studioBareWord;

  /// No description provided for @studioLessonTitleFr.
  ///
  /// In fr, this message translates to:
  /// **'Titre (FR)'**
  String get studioLessonTitleFr;

  /// No description provided for @studioLessonSlug.
  ///
  /// In fr, this message translates to:
  /// **'Slug ASCII (ex: subjonctif-present)'**
  String get studioLessonSlug;

  /// No description provided for @studioLevel.
  ///
  /// In fr, this message translates to:
  /// **'Niveau'**
  String get studioLevel;

  /// No description provided for @studioOrder.
  ///
  /// In fr, this message translates to:
  /// **'Ordre'**
  String get studioOrder;

  /// No description provided for @studioLinkedVerbs.
  ///
  /// In fr, this message translates to:
  /// **'Verbes liés ({count}) & Temps cibles'**
  String studioLinkedVerbs(int count);

  /// No description provided for @studioLinkedDeclensions.
  ///
  /// In fr, this message translates to:
  /// **'Déclinaisons liées ({count}) & Cas cibles'**
  String studioLinkedDeclensions(int count);

  /// No description provided for @studioTeachingBlocks.
  ///
  /// In fr, this message translates to:
  /// **'BLOCS PÉDAGOGIQUES'**
  String get studioTeachingBlocks;

  /// No description provided for @studioAddBlock.
  ///
  /// In fr, this message translates to:
  /// **'AJOUTER BLOC'**
  String get studioAddBlock;

  /// No description provided for @studioAddExercise.
  ///
  /// In fr, this message translates to:
  /// **'AJOUTER EXERCICE'**
  String get studioAddExercise;

  /// No description provided for @studioNewBlock.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau bloc'**
  String get studioNewBlock;

  /// No description provided for @studioNewExercise.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel exercice'**
  String get studioNewExercise;

  /// No description provided for @studioType.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get studioType;

  /// No description provided for @studioTitle.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get studioTitle;

  /// No description provided for @studioContent.
  ///
  /// In fr, this message translates to:
  /// **'Contenu'**
  String get studioContent;

  /// No description provided for @studioHeadersCsv.
  ///
  /// In fr, this message translates to:
  /// **'En-têtes (séparés par virgule)'**
  String get studioHeadersCsv;

  /// No description provided for @studioRowsCsv.
  ///
  /// In fr, this message translates to:
  /// **'Lignes (1 par ligne, colonnes par virgule)'**
  String get studioRowsCsv;

  /// No description provided for @studioCancel.
  ///
  /// In fr, this message translates to:
  /// **'ANNULER'**
  String get studioCancel;

  /// No description provided for @studioPrompt.
  ///
  /// In fr, this message translates to:
  /// **'Consigne'**
  String get studioPrompt;

  /// No description provided for @studioBeforeGap.
  ///
  /// In fr, this message translates to:
  /// **'Avant le trou'**
  String get studioBeforeGap;

  /// No description provided for @studioAfterGap.
  ///
  /// In fr, this message translates to:
  /// **'Après le trou'**
  String get studioAfterGap;

  /// No description provided for @practiceExpectedAnswerLabel.
  ///
  /// In fr, this message translates to:
  /// **'Réponse attendue'**
  String get practiceExpectedAnswerLabel;

  /// No description provided for @studioDistractorsCsv.
  ///
  /// In fr, this message translates to:
  /// **'Distracteurs (séparés par virgule)'**
  String get studioDistractorsCsv;

  /// No description provided for @studioExplanation.
  ///
  /// In fr, this message translates to:
  /// **'Explication'**
  String get studioExplanation;

  /// No description provided for @commonCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get commonCancel;

  /// No description provided for @commonBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get commonBack;

  /// No description provided for @settingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'PARAMÈTRES'**
  String get settingsTitle;

  /// No description provided for @settingsSectionLearning.
  ///
  /// In fr, this message translates to:
  /// **'APPRENTISSAGE'**
  String get settingsSectionLearning;

  /// No description provided for @settingsLearnedLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Langue apprise'**
  String get settingsLearnedLanguage;

  /// No description provided for @settingsLearnedLanguageSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'{lang} · source de vérité pour la voix de synthèse et le contenu.'**
  String settingsLearnedLanguageSubtitle(String lang);

  /// No description provided for @settingsChangeLanguageWarning.
  ///
  /// In fr, this message translates to:
  /// **'La progression SRS et les leçons sont enregistrées par langue. Changer de langue apprise bascule le vocabulaire, les leçons et les révisions sur la nouvelle langue.'**
  String get settingsChangeLanguageWarning;

  /// No description provided for @settingsChangeLanguageConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Changer de langue'**
  String get settingsChangeLanguageConfirm;

  /// No description provided for @settingsRechooseOnboarding.
  ///
  /// In fr, this message translates to:
  /// **'RECHOISIR VIA L’ONBOARDING'**
  String get settingsRechooseOnboarding;

  /// No description provided for @settingsActiveCecrLevel.
  ///
  /// In fr, this message translates to:
  /// **'NIVEAU CECRL ACTIF : {code}'**
  String settingsActiveCecrLevel(String code);

  /// No description provided for @settingsReviewableView.
  ///
  /// In fr, this message translates to:
  /// **'Consultable en révision.'**
  String get settingsReviewableView;

  /// No description provided for @settingsSectionLevelUp.
  ///
  /// In fr, this message translates to:
  /// **'MONTÉE EN NIVEAU'**
  String get settingsSectionLevelUp;

  /// No description provided for @settingsLevelUpAccept.
  ///
  /// In fr, this message translates to:
  /// **'PASSER AU {code}'**
  String settingsLevelUpAccept(String code);

  /// No description provided for @settingsLevelUpLater.
  ///
  /// In fr, this message translates to:
  /// **'PLUS TARD'**
  String get settingsLevelUpLater;

  /// No description provided for @settingsSectionInterfaceLanguage.
  ///
  /// In fr, this message translates to:
  /// **'LANGUE DE L’INTERFACE'**
  String get settingsSectionInterfaceLanguage;

  /// No description provided for @settingsInterfaceLanguageFr.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get settingsInterfaceLanguageFr;

  /// No description provided for @settingsInterfaceLanguageEn.
  ///
  /// In fr, this message translates to:
  /// **'English'**
  String get settingsInterfaceLanguageEn;

  /// No description provided for @settingsSectionTts.
  ///
  /// In fr, this message translates to:
  /// **'VOIX & LECTURE (TTS)'**
  String get settingsSectionTts;

  /// No description provided for @settingsAutoPlayTitle.
  ///
  /// In fr, this message translates to:
  /// **'Lecture vocale des phrases'**
  String get settingsAutoPlayTitle;

  /// No description provided for @settingsAutoPlaySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Lit la phrase une fois le mot validé (réussi ou échoué).'**
  String get settingsAutoPlaySubtitle;

  /// No description provided for @settingsAvailableVoices.
  ///
  /// In fr, this message translates to:
  /// **'VOIX DISPONIBLES'**
  String get settingsAvailableVoices;

  /// No description provided for @settingsVoicesLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les voix.'**
  String get settingsVoicesLoadError;

  /// No description provided for @settingsNoVoices.
  ///
  /// In fr, this message translates to:
  /// **'Aucune voix détectée pour cette langue. La voix par défaut du système sera utilisée.'**
  String get settingsNoVoices;

  /// No description provided for @settingsDefaultVoice.
  ///
  /// In fr, this message translates to:
  /// **'Voix par défaut du système'**
  String get settingsDefaultVoice;

  /// No description provided for @settingsVoiceFemale.
  ///
  /// In fr, this message translates to:
  /// **'voix féminine'**
  String get settingsVoiceFemale;

  /// No description provided for @settingsVoiceMale.
  ///
  /// In fr, this message translates to:
  /// **'voix masculine'**
  String get settingsVoiceMale;

  /// No description provided for @settingsVoiceUnknownGender.
  ///
  /// In fr, this message translates to:
  /// **'genre non précisé'**
  String get settingsVoiceUnknownGender;

  /// No description provided for @settingsListenToVoice.
  ///
  /// In fr, this message translates to:
  /// **'Écouter cette voix'**
  String get settingsListenToVoice;

  /// No description provided for @settingsSpeed.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse'**
  String get settingsSpeed;

  /// No description provided for @settingsPitch.
  ///
  /// In fr, this message translates to:
  /// **'Tonalité'**
  String get settingsPitch;

  /// No description provided for @settingsVolume.
  ///
  /// In fr, this message translates to:
  /// **'Volume'**
  String get settingsVolume;

  /// No description provided for @settingsListenExample.
  ///
  /// In fr, this message translates to:
  /// **'ÉCOUTER UN EXEMPLE'**
  String get settingsListenExample;

  /// No description provided for @settingsSectionData.
  ///
  /// In fr, this message translates to:
  /// **'DONNÉES'**
  String get settingsSectionData;

  /// No description provided for @settingsResetEntryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Recommencer'**
  String get settingsResetEntryTitle;

  /// No description provided for @settingsResetEntrySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser la progression SRS, supprimer les mots ajoutés depuis Tatoeba ou relancer l’onboarding.'**
  String get settingsResetEntrySubtitle;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In fr, this message translates to:
  /// **'À PROPOS'**
  String get settingsSectionAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In fr, this message translates to:
  /// **'Motio · version {version}'**
  String settingsVersion(String version);

  /// No description provided for @settingsContentSources.
  ///
  /// In fr, this message translates to:
  /// **'Sources des contenus embarqués :'**
  String get settingsContentSources;

  /// No description provided for @settingsCredits.
  ///
  /// In fr, this message translates to:
  /// **'Wiktionnaire (CC BY-SA 4.0) · wiktionary.org\nTatoeba (CC BY 2.0 FR) · tatoeba.org\nUniMorph (CC BY-SA 4.0) · unimorph.github.io\nWordlists de fréquence wordfreq — © Robyn Speer 2022, rspeer/wordfreq v3.0.2 (CC BY-SA 4.0) · doi.org/10.5281/zenodo.7199437'**
  String get settingsCredits;

  /// No description provided for @settingsRestartOnboardingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Relancer l’onboarding ?'**
  String get settingsRestartOnboardingTitle;

  /// No description provided for @settingsRestartOnboardingContent.
  ///
  /// In fr, this message translates to:
  /// **'Tu vas re-choisir la langue apprise et le niveau de départ. Ta progression n’est pas supprimée.'**
  String get settingsRestartOnboardingContent;

  /// No description provided for @settingsRestartOnboardingConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Relancer'**
  String get settingsRestartOnboardingConfirm;

  /// No description provided for @settingsSwitchLevelTitle.
  ///
  /// In fr, this message translates to:
  /// **'Passer au {code} ?'**
  String settingsSwitchLevelTitle(String code);

  /// No description provided for @settingsSwitchLevelContent.
  ///
  /// In fr, this message translates to:
  /// **'Le contenu du {code} deviendra ton niveau actif. Les niveaux déjà couverts restent consultables en révision.'**
  String settingsSwitchLevelContent(String code);

  /// No description provided for @settingsSwitchLevelConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Passer au {code}'**
  String settingsSwitchLevelConfirm(String code);

  /// No description provided for @settingsResetDialogTitle.
  ///
  /// In fr, this message translates to:
  /// **'Recommencer ?'**
  String get settingsResetDialogTitle;

  /// No description provided for @settingsResetFinalTitle.
  ///
  /// In fr, this message translates to:
  /// **'Tout recommencer ?'**
  String get settingsResetFinalTitle;

  /// No description provided for @settingsResetIntro.
  ///
  /// In fr, this message translates to:
  /// **'Choisis ce que tu veux réinitialiser. Tu peux tout annuler jusqu’à l’étape finale. Le référentiel embarqué (vocabulaire intégré, grammaire, conjugaisons, déclinaisons) n’est jamais supprimé.'**
  String get settingsResetIntro;

  /// No description provided for @settingsResetProgressTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser la progression'**
  String get settingsResetProgressTitle;

  /// No description provided for @settingsResetProgressSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Raz de la progression SRS (révisions, maîtrise) et des leçons.'**
  String get settingsResetProgressSubtitle;

  /// No description provided for @settingsResetTatoebaTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer les mots ajoutés depuis Tatoeba'**
  String get settingsResetTatoebaTitle;

  /// No description provided for @settingsResetTatoebaSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les mots que tu as ajoutés toi-même ; le référentiel intégré est conservé.'**
  String get settingsResetTatoebaSubtitle;

  /// No description provided for @settingsResetOnboardingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Relancer l’onboarding'**
  String get settingsResetOnboardingTitle;

  /// No description provided for @settingsResetOnboardingSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Re-choisir la langue apprise et le niveau de départ (A1→B2).'**
  String get settingsResetOnboardingSubtitle;

  /// No description provided for @settingsResetRecapTitle.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif de l’opération :'**
  String get settingsResetRecapTitle;

  /// No description provided for @settingsResetRecapProgress.
  ///
  /// In fr, this message translates to:
  /// **'La progression SRS repart de zéro.'**
  String get settingsResetRecapProgress;

  /// No description provided for @settingsResetRecapTatoeba.
  ///
  /// In fr, this message translates to:
  /// **'Les mots ajoutés depuis Tatoeba seront supprimés (le référentiel embarqué est conservé).'**
  String get settingsResetRecapTatoeba;

  /// No description provided for @settingsResetRecapOnboarding.
  ///
  /// In fr, this message translates to:
  /// **'L’onboarding sera relancé : nouvelle langue et nouveau niveau de départ.'**
  String get settingsResetRecapOnboarding;

  /// No description provided for @settingsResetIrreversible.
  ///
  /// In fr, this message translates to:
  /// **'Cette action est définitive.'**
  String get settingsResetIrreversible;

  /// No description provided for @settingsResetContinue.
  ///
  /// In fr, this message translates to:
  /// **'CONTINUER'**
  String get settingsResetContinue;

  /// No description provided for @settingsResetConfirm.
  ///
  /// In fr, this message translates to:
  /// **'RECOMMENCER'**
  String get settingsResetConfirm;

  /// No description provided for @settingsUnlockTitle.
  ///
  /// In fr, this message translates to:
  /// **'Niveau {code} verrouillé'**
  String settingsUnlockTitle(String code);

  /// No description provided for @settingsUnlockProgress.
  ///
  /// In fr, this message translates to:
  /// **'{masteredWords}/{requiredWords} mots maîtrisés'**
  String settingsUnlockProgress(int masteredWords, int requiredWords);

  /// No description provided for @settingsUnlockLater.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get settingsUnlockLater;

  /// No description provided for @settingsUnlockManualConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Je suis certain de mon niveau'**
  String get settingsUnlockManualConfirm;

  /// No description provided for @settingsUnlockNowTitle.
  ///
  /// In fr, this message translates to:
  /// **'Débloquer le {code} immédiatement ?'**
  String settingsUnlockNowTitle(String code);

  /// No description provided for @settingsUnlockNowContent.
  ///
  /// In fr, this message translates to:
  /// **'Vous accéderez à tout le contenu du {code} sans avoir atteint le critère de maîtrise. Cette action est définitive.'**
  String settingsUnlockNowContent(String code);

  /// No description provided for @settingsUnlockNowConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Débloquer le {code}'**
  String settingsUnlockNowConfirm(String code);

  /// No description provided for @levelUpBannerTitle.
  ///
  /// In fr, this message translates to:
  /// **'MONTÉE EN NIVEAU'**
  String get levelUpBannerTitle;

  /// No description provided for @levelUpBannerAccept.
  ///
  /// In fr, this message translates to:
  /// **'PASSER AU {code}'**
  String levelUpBannerAccept(String code);

  /// No description provided for @levelUpBannerLater.
  ///
  /// In fr, this message translates to:
  /// **'PLUS TARD'**
  String get levelUpBannerLater;

  /// No description provided for @levelUnlockRequirement.
  ///
  /// In fr, this message translates to:
  /// **'Maîtrisez {percent} % du corpus {prerequisite} ({masteredWords}/{requiredWords} mots) pour débloquer le {target}.'**
  String levelUnlockRequirement(
    int percent,
    String prerequisite,
    int masteredWords,
    int requiredWords,
    String target,
  );

  /// No description provided for @levelUpSuggestionMessage.
  ///
  /// In fr, this message translates to:
  /// **'Bravo, tu maîtrises {percent} % du niveau {current} → passer au {target} ?'**
  String levelUpSuggestionMessage(int percent, String current, String target);

  /// No description provided for @learningResetDone.
  ///
  /// In fr, this message translates to:
  /// **'Recommencement effectué.'**
  String get learningResetDone;

  /// No description provided for @learningResetDoneDetails.
  ///
  /// In fr, this message translates to:
  /// **'Recommencement effectué : {details}.'**
  String learningResetDoneDetails(String details);

  /// No description provided for @learningResetProgressPart.
  ///
  /// In fr, this message translates to:
  /// **'{count} états de révision réinitialisés'**
  String learningResetProgressPart(int count);

  /// No description provided for @learningResetLessonsPart.
  ///
  /// In fr, this message translates to:
  /// **'{count} leçons réinitialisées'**
  String learningResetLessonsPart(int count);

  /// No description provided for @learningResetWordsPart.
  ///
  /// In fr, this message translates to:
  /// **'{count} mots ajoutés supprimés'**
  String learningResetWordsPart(int count);

  /// No description provided for @domainsTitle.
  ///
  /// In fr, this message translates to:
  /// **'DOMAINES & PROGRESSION'**
  String get domainsTitle;

  /// No description provided for @domainsLevelRevision.
  ///
  /// In fr, this message translates to:
  /// **'RÉVISION {code}'**
  String domainsLevelRevision(String code);

  /// No description provided for @domainsWordQuota.
  ///
  /// In fr, this message translates to:
  /// **'{count} / {quota} mots'**
  String domainsWordQuota(int count, int quota);

  /// No description provided for @domainsCoverage.
  ///
  /// In fr, this message translates to:
  /// **'COUVERTURE {lang}'**
  String domainsCoverage(String lang);

  /// No description provided for @domainsQuotaReached.
  ///
  /// In fr, this message translates to:
  /// **'Quota atteint'**
  String get domainsQuotaReached;

  /// No description provided for @domainsRemaining.
  ///
  /// In fr, this message translates to:
  /// **'Reste {count} mots'**
  String domainsRemaining(int count);

  /// No description provided for @domainsCoverageError.
  ///
  /// In fr, this message translates to:
  /// **'Couverture indisponible : {err}'**
  String domainsCoverageError(String err);

  /// No description provided for @domainsMasteredBadge.
  ///
  /// In fr, this message translates to:
  /// **'MAÎTRISÉS : {count}'**
  String domainsMasteredBadge(int count);

  /// No description provided for @domainsReviewBadge.
  ///
  /// In fr, this message translates to:
  /// **'RÉVISION : {count}'**
  String domainsReviewBadge(int count);

  /// No description provided for @domainsLearningBadge.
  ///
  /// In fr, this message translates to:
  /// **'EN COURS : {count}'**
  String domainsLearningBadge(int count);

  /// No description provided for @domainsNewBadge.
  ///
  /// In fr, this message translates to:
  /// **'NOUVEAUX : {count}'**
  String domainsNewBadge(int count);

  /// No description provided for @domainsProgressError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur lors du calcul de la progression : {err}'**
  String domainsProgressError(String err);

  /// No description provided for @domainsCount.
  ///
  /// In fr, this message translates to:
  /// **'DOMAINES ({count})'**
  String domainsCount(int count);

  /// No description provided for @domainsLevelLabel.
  ///
  /// In fr, this message translates to:
  /// **'Niveau {code}'**
  String domainsLevelLabel(String code);

  /// No description provided for @domainsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun mot répertorié dans ce niveau pour l\'instant.'**
  String get domainsEmpty;

  /// No description provided for @domainsEnrichCta.
  ///
  /// In fr, this message translates to:
  /// **'Enrichir ce niveau en 1 clic'**
  String get domainsEnrichCta;

  /// No description provided for @domainsEnrichExpandedCta.
  ///
  /// In fr, this message translates to:
  /// **'Enrichir mon niveau en 1 clic'**
  String get domainsEnrichExpandedCta;

  /// No description provided for @domainsCategorySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'{name} · {count} mot(s)'**
  String domainsCategorySubtitle(String name, int count);

  /// No description provided for @domainsMastery.
  ///
  /// In fr, this message translates to:
  /// **'Maîtrise : {percent}% ({masteredCount}/{totalCount})'**
  String domainsMastery(int percent, int masteredCount, int totalCount);

  /// No description provided for @domainsStudied.
  ///
  /// In fr, this message translates to:
  /// **'{count} étudié(s)'**
  String domainsStudied(int count);

  /// No description provided for @domainsStatusEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Vide'**
  String get domainsStatusEmpty;

  /// No description provided for @domainsStatusMastered.
  ///
  /// In fr, this message translates to:
  /// **'Maîtrisée'**
  String get domainsStatusMastered;

  /// No description provided for @domainsStatusInProgress.
  ///
  /// In fr, this message translates to:
  /// **'En cours d\'exploration'**
  String get domainsStatusInProgress;

  /// No description provided for @domainsStatusNotStarted.
  ///
  /// In fr, this message translates to:
  /// **'Non commencée'**
  String get domainsStatusNotStarted;

  /// No description provided for @domainsListenWord.
  ///
  /// In fr, this message translates to:
  /// **'Écouter le mot'**
  String get domainsListenWord;

  /// No description provided for @domainsOtherTatoebaExamples.
  ///
  /// In fr, this message translates to:
  /// **'Autres exemples Tatoeba'**
  String get domainsOtherTatoebaExamples;

  /// No description provided for @domainsPracticeTooltip.
  ///
  /// In fr, this message translates to:
  /// **'S\'entraîner sur cette carte'**
  String get domainsPracticeTooltip;

  /// No description provided for @enrichTitle.
  ///
  /// In fr, this message translates to:
  /// **'ENRICHISSEMENT'**
  String get enrichTitle;

  /// No description provided for @enrichDoneTitle.
  ///
  /// In fr, this message translates to:
  /// **'Enrichissement terminé'**
  String get enrichDoneTitle;

  /// No description provided for @enrichCancelledTitle.
  ///
  /// In fr, this message translates to:
  /// **'Enrichissement interrompu'**
  String get enrichCancelledTitle;

  /// No description provided for @enrichCancelledMessage.
  ///
  /// In fr, this message translates to:
  /// **'Les mots déjà ajoutés sont conservés. Relance « Enrichir mon niveau » pour compléter.'**
  String get enrichCancelledMessage;

  /// No description provided for @enrichUnknownError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur inconnue.'**
  String get enrichUnknownError;

  /// No description provided for @enrichFailedMessage.
  ///
  /// In fr, this message translates to:
  /// **'Erreur pendant l’enrichissement : {err}'**
  String enrichFailedMessage(String err);

  /// No description provided for @enrichIdleTitle.
  ///
  /// In fr, this message translates to:
  /// **'ENRICHIR MON NIVEAU {code}'**
  String enrichIdleTitle(String code);

  /// No description provided for @enrichIdleDescription.
  ///
  /// In fr, this message translates to:
  /// **'Motio récupère automatiquement des phrases Tatoeba, en extrait les mots du niveau {code}, les traduit et les ajoute à ta collection — sans aucun choix à faire.'**
  String enrichIdleDescription(String code);

  /// No description provided for @enrichCoverage.
  ///
  /// In fr, this message translates to:
  /// **'Couverture du {code} : {count} / {quota} mots'**
  String enrichCoverage(String code, int count, int quota);

  /// No description provided for @enrichQuotaReached.
  ///
  /// In fr, this message translates to:
  /// **'Quota du niveau {code} déjà couvert : rien à enrichir pour le moment.'**
  String enrichQuotaReached(String code);

  /// No description provided for @enrichCta.
  ///
  /// In fr, this message translates to:
  /// **'ENRICHIR MON NIVEAU'**
  String get enrichCta;

  /// No description provided for @enrichProgressTitle.
  ///
  /// In fr, this message translates to:
  /// **'ENRICHISSEMENT DU {code}'**
  String enrichProgressTitle(String code);

  /// No description provided for @enrichProgressHint.
  ///
  /// In fr, this message translates to:
  /// **'L’opération peut prendre quelques minutes : elle est automatique.'**
  String get enrichProgressHint;

  /// No description provided for @enrichProgressCounter.
  ///
  /// In fr, this message translates to:
  /// **'{covered} / {target} mots ajoutés'**
  String enrichProgressCounter(int covered, int target);

  /// No description provided for @enrichSentences.
  ///
  /// In fr, this message translates to:
  /// **'{count} phrases analysées'**
  String enrichSentences(int count);

  /// No description provided for @enrichCancel.
  ///
  /// In fr, this message translates to:
  /// **'ANNULER'**
  String get enrichCancel;

  /// No description provided for @enrichResultSummary.
  ///
  /// In fr, this message translates to:
  /// **'{added} mots ajoutés au {code} · {sentences} phrases analysées'**
  String enrichResultSummary(int added, String code, int sentences);

  /// No description provided for @enrichContinueCta.
  ///
  /// In fr, this message translates to:
  /// **'CONTINUER L’ENRICHISSEMENT'**
  String get enrichContinueCta;

  /// No description provided for @enrichSuspendedTitle.
  ///
  /// In fr, this message translates to:
  /// **'ENRICHISSEMENT SUSPENDU'**
  String get enrichSuspendedTitle;

  /// No description provided for @enrichRetry.
  ///
  /// In fr, this message translates to:
  /// **'RÉESSAYER'**
  String get enrichRetry;

  /// No description provided for @wiktionaryDetailsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Définitions et détails'**
  String get wiktionaryDetailsTitle;

  /// No description provided for @wiktionaryNoData.
  ///
  /// In fr, this message translates to:
  /// **'Aucune donnée complémentaire disponible sur Wiktionnaire.'**
  String get wiktionaryNoData;

  /// No description provided for @wiktionaryFrenchBridge.
  ///
  /// In fr, this message translates to:
  /// **'LIEN AVEC LE FRANÇAIS'**
  String get wiktionaryFrenchBridge;

  /// No description provided for @wiktionaryDefinitions.
  ///
  /// In fr, this message translates to:
  /// **'Définitions :'**
  String get wiktionaryDefinitions;

  /// No description provided for @wiktionaryExample.
  ///
  /// In fr, this message translates to:
  /// **'Ex. \"{example}\"'**
  String wiktionaryExample(String example);

  /// No description provided for @wiktionarySynonyms.
  ///
  /// In fr, this message translates to:
  /// **'Synonymes :'**
  String get wiktionarySynonyms;

  /// No description provided for @wiktionaryTranslations.
  ///
  /// In fr, this message translates to:
  /// **'Traductions :'**
  String get wiktionaryTranslations;

  /// No description provided for @wiktionaryEtymology.
  ///
  /// In fr, this message translates to:
  /// **'Étymologie : {etymology}'**
  String wiktionaryEtymology(String etymology);

  /// No description provided for @wiktionaryLoading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement depuis Wiktionnaire...'**
  String get wiktionaryLoading;

  /// No description provided for @wiktionaryLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur lors du chargement des données complémentaires.'**
  String get wiktionaryLoadError;

  /// No description provided for @tatoebaSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'EXEMPLES EN CONTEXTE TATOEBA'**
  String get tatoebaSheetTitle;

  /// No description provided for @tatoebaReloadTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Tirer d’autres phrases'**
  String get tatoebaReloadTooltip;

  /// No description provided for @tatoebaLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les exemples de phrases.\nVérifiez votre connexion internet.'**
  String get tatoebaLoadError;

  /// No description provided for @tatoebaNoExamples.
  ///
  /// In fr, this message translates to:
  /// **'Aucun exemple supplémentaire trouvé sur Tatoeba pour \"{term}\".'**
  String tatoebaNoExamples(String term);

  /// No description provided for @tatoebaListenSentence.
  ///
  /// In fr, this message translates to:
  /// **'Écouter la phrase'**
  String get tatoebaListenSentence;

  /// No description provided for @tatoebaSentenceLicense.
  ///
  /// In fr, this message translates to:
  /// **'Tatoeba #{id} · {license}'**
  String tatoebaSentenceLicense(int id, String license);

  /// No description provided for @canvasTranslation.
  ///
  /// In fr, this message translates to:
  /// **'Sens en français : {translation}'**
  String canvasTranslation(String translation);

  /// No description provided for @canvasTargetWord.
  ///
  /// In fr, this message translates to:
  /// **'MOT CIBLE : {term}'**
  String canvasTargetWord(String term);

  /// No description provided for @canvasAnalyzing.
  ///
  /// In fr, this message translates to:
  /// **'Analyse de l\'écriture en cours...'**
  String get canvasAnalyzing;

  /// No description provided for @canvasRecognizedMatch.
  ///
  /// In fr, this message translates to:
  /// **'Reconnu : \"{recognized}\" ✓ Mot validé !'**
  String canvasRecognizedMatch(String recognized);

  /// No description provided for @canvasRecognizedMismatch.
  ///
  /// In fr, this message translates to:
  /// **'Reconnu : \"{recognized}\" ✗'**
  String canvasRecognizedMismatch(String recognized);

  /// No description provided for @canvasNotRecognized.
  ///
  /// In fr, this message translates to:
  /// **'Non reconnu'**
  String get canvasNotRecognized;

  /// No description provided for @canvasAutoAdvance.
  ///
  /// In fr, this message translates to:
  /// **'Passage automatique à la suite...'**
  String get canvasAutoAdvance;

  /// No description provided for @canvasExpected.
  ///
  /// In fr, this message translates to:
  /// **'Attendu : \"{term}\". Effacez pour réessayer ou cliquez sur RÉVÉLER.'**
  String canvasExpected(String term);

  /// No description provided for @canvasSuggestions.
  ///
  /// In fr, this message translates to:
  /// **'Suggestions : [{candidates}]'**
  String canvasSuggestions(String candidates);

  /// No description provided for @canvasContinue.
  ///
  /// In fr, this message translates to:
  /// **'CONTINUER'**
  String get canvasContinue;

  /// No description provided for @canvasClear.
  ///
  /// In fr, this message translates to:
  /// **'EFFACER'**
  String get canvasClear;

  /// No description provided for @canvasHide.
  ///
  /// In fr, this message translates to:
  /// **'MASQUER'**
  String get canvasHide;

  /// No description provided for @canvasTracing.
  ///
  /// In fr, this message translates to:
  /// **'CALQUE'**
  String get canvasTracing;

  /// No description provided for @canvasAnalyzingShort.
  ///
  /// In fr, this message translates to:
  /// **'ANALYSE...'**
  String get canvasAnalyzingShort;

  /// No description provided for @canvasCheck.
  ///
  /// In fr, this message translates to:
  /// **'VÉRIFIER'**
  String get canvasCheck;

  /// No description provided for @canvasReveal.
  ///
  /// In fr, this message translates to:
  /// **'RÉVÉLER'**
  String get canvasReveal;

  /// No description provided for @canvasToReview.
  ///
  /// In fr, this message translates to:
  /// **'À REVOIR'**
  String get canvasToReview;

  /// No description provided for @canvasMemorized.
  ///
  /// In fr, this message translates to:
  /// **'MÉMORISÉ'**
  String get canvasMemorized;

  /// No description provided for @clozeTranslation.
  ///
  /// In fr, this message translates to:
  /// **'Traduction : {translation}'**
  String clozeTranslation(String translation);

  /// No description provided for @clozeChooseExact.
  ///
  /// In fr, this message translates to:
  /// **'CHOISISSEZ LE TERME EXACT :'**
  String get clozeChooseExact;

  /// No description provided for @clozeCorrect.
  ///
  /// In fr, this message translates to:
  /// **'Excellent ! Le mot est validé en contexte.'**
  String get clozeCorrect;

  /// No description provided for @clozeRecall.
  ///
  /// In fr, this message translates to:
  /// **'Rappel : \"{term}\" = {translation}'**
  String clozeRecall(String term, String translation);

  /// No description provided for @matchingPairsCounter.
  ///
  /// In fr, this message translates to:
  /// **'PAIRES ASSOCIÉES : {matched} / {total}'**
  String matchingPairsCounter(int matched, int total);

  /// No description provided for @matchingReset.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser'**
  String get matchingReset;

  /// No description provided for @matchingEnglish.
  ///
  /// In fr, this message translates to:
  /// **'ANGLAIS'**
  String get matchingEnglish;

  /// No description provided for @matchingFrench.
  ///
  /// In fr, this message translates to:
  /// **'FRANÇAIS'**
  String get matchingFrench;

  /// No description provided for @inkSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Reconnaissance d\'écriture manuscrite'**
  String get inkSubtitle;

  /// No description provided for @inkChecking.
  ///
  /// In fr, this message translates to:
  /// **'Vérification des modèles de langue...'**
  String get inkChecking;

  /// No description provided for @inkDownloading.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargement du modèle ({lang})...'**
  String inkDownloading(String lang);

  /// No description provided for @inkDownloadHint.
  ///
  /// In fr, this message translates to:
  /// **'Une connexion est requise pour initialiser la reconnaissance manuscrite (Anglais / Français).'**
  String get inkDownloadHint;

  /// No description provided for @inkDownloadError.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue lors du téléchargement.'**
  String get inkDownloadError;

  /// No description provided for @inkIgnore.
  ///
  /// In fr, this message translates to:
  /// **'IGNORER'**
  String get inkIgnore;

  /// No description provided for @inkRetry.
  ///
  /// In fr, this message translates to:
  /// **'RÉESSAYER'**
  String get inkRetry;

  /// No description provided for @inkReady.
  ///
  /// In fr, this message translates to:
  /// **'Modèles de reconnaissance prêts !'**
  String get inkReady;

  /// No description provided for @inkContinue.
  ///
  /// In fr, this message translates to:
  /// **'CONTINUER'**
  String get inkContinue;

  /// No description provided for @practiceFeedbackExact.
  ///
  /// In fr, this message translates to:
  /// **'Exact !'**
  String get practiceFeedbackExact;

  /// No description provided for @practiceFeedbackAlmost.
  ///
  /// In fr, this message translates to:
  /// **'Presque — attention aux accents'**
  String get practiceFeedbackAlmost;

  /// No description provided for @practiceFeedbackIncorrect.
  ///
  /// In fr, this message translates to:
  /// **'Incorrect.'**
  String get practiceFeedbackIncorrect;

  /// No description provided for @responsiveSelectItemHint.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez un élément pour afficher les détails.'**
  String get responsiveSelectItemHint;

  /// No description provided for @dockUtilityEnrich.
  ///
  /// In fr, this message translates to:
  /// **'Enrichir'**
  String get dockUtilityEnrich;

  /// No description provided for @dockUtilitySettings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get dockUtilitySettings;

  /// No description provided for @referentielOpenFullScreen.
  ///
  /// In fr, this message translates to:
  /// **'Plein écran'**
  String get referentielOpenFullScreen;

  /// No description provided for @studioImportReportTitle.
  ///
  /// In fr, this message translates to:
  /// **'RAPPORT D\'IMPORT & VALIDATION'**
  String get studioImportReportTitle;

  /// No description provided for @studioImportReportEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun import lancé pour le moment. Collez un bundle JSON ou exportez les données de la langue active pour consulter le rapport de validation ici.'**
  String get studioImportReportEmpty;

  /// No description provided for @practiceModeAdaptive.
  ///
  /// In fr, this message translates to:
  /// **'Adaptatif · Lingvist'**
  String get practiceModeAdaptive;

  /// No description provided for @dashboardModeAdaptiveDesc.
  ///
  /// In fr, this message translates to:
  /// **'Parcours progressif : guidé puis rappel actif selon votre maîtrise'**
  String get dashboardModeAdaptiveDesc;

  /// No description provided for @sessionModeAdaptiveShort.
  ///
  /// In fr, this message translates to:
  /// **'ADAPTATIF'**
  String get sessionModeAdaptiveShort;

  /// No description provided for @sessionCardStatusRelearning.
  ///
  /// In fr, this message translates to:
  /// **'À CONSOLIDER'**
  String get sessionCardStatusRelearning;

  /// No description provided for @sessionCardStatusNew.
  ///
  /// In fr, this message translates to:
  /// **'NOUVEAU'**
  String get sessionCardStatusNew;

  /// No description provided for @sessionToConsolidateNext.
  ///
  /// In fr, this message translates to:
  /// **'{count} mot(s) à consolider dès la prochaine séance.'**
  String sessionToConsolidateNext(int count);

  /// No description provided for @clozeTypeMissingWord.
  ///
  /// In fr, this message translates to:
  /// **'SAISIR LE MOT MANQUANT :'**
  String get clozeTypeMissingWord;

  /// No description provided for @clozeAnswerHint.
  ///
  /// In fr, this message translates to:
  /// **'Votre réponse...'**
  String get clozeAnswerHint;

  /// No description provided for @clozeSubmit.
  ///
  /// In fr, this message translates to:
  /// **'VALIDER'**
  String get clozeSubmit;

  /// No description provided for @clozeShowHint.
  ///
  /// In fr, this message translates to:
  /// **'INDICE'**
  String get clozeShowHint;

  /// No description provided for @clozeHintPattern.
  ///
  /// In fr, this message translates to:
  /// **'Indice : {hint}'**
  String clozeHintPattern(String hint);

  /// No description provided for @clozeCorrectWithHint.
  ///
  /// In fr, this message translates to:
  /// **'Trouvé avec indice : à consolider sans aide.'**
  String get clozeCorrectWithHint;

  /// No description provided for @canvasUsedTracingHint.
  ///
  /// In fr, this message translates to:
  /// **'Rappel avec tracé : le mot reviendra sans aide.'**
  String get canvasUsedTracingHint;

  /// No description provided for @matchingMistakeWarning.
  ///
  /// In fr, this message translates to:
  /// **'{count} erreur(s) sur la cible : ce mot reviendra en réapprentissage.'**
  String matchingMistakeWarning(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
