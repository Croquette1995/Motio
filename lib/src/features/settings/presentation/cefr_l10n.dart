import '../domain/cefr_level.dart';
import '../../../../l10n/generated/app_localizations.dart';

String cefrLevelLabel(AppLocalizations l10n, CefrLevel level) {
  return switch (level) {
    CefrLevel.a1 => l10n.cefrA1Label,
    CefrLevel.a2 => l10n.cefrA2Label,
    CefrLevel.b1 => l10n.cefrB1Label,
    CefrLevel.b2 => l10n.cefrB2Label,
  };
}

String cefrLevelShortLabel(AppLocalizations l10n, CefrLevel level) {
  return switch (level) {
    CefrLevel.a1 => l10n.cefrA1ShortLabel,
    CefrLevel.a2 => l10n.cefrA2ShortLabel,
    CefrLevel.b1 => l10n.cefrB1ShortLabel,
    CefrLevel.b2 => l10n.cefrB2ShortLabel,
  };
}

String cefrLevelDescription(AppLocalizations l10n, CefrLevel level) {
  return switch (level) {
    CefrLevel.a1 => l10n.cefrA1Description,
    CefrLevel.a2 => l10n.cefrA2Description,
    CefrLevel.b1 => l10n.cefrB1Description,
    CefrLevel.b2 => l10n.cefrB2Description,
  };
}

String learningLanguageName(AppLocalizations l10n, String code) {
  return switch (code) {
    'en' => l10n.learningLanguageEn,
    'fr' => l10n.learningLanguageFr,
    'de' => l10n.learningLanguageDe,
    'ro' => l10n.learningLanguageRo,
    _ => l10n.learningLanguageEn,
  };
}
