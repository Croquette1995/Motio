# AGENTS.md — Environnement sandbox (agents IA uniquement)

> Ce fichier s'adresse **exclusivement aux agents IA** (Claude, Codex, Copilot, Vibe, etc.) travaillant dans une sandbox vierge. Ce n'est pas de la documentation utilisateur.

## Clonage

Cloner le repo dans le répertoire conventionnel de la plateforme :

```bash
gh repo clone Croquette1995/Motio /workspace/github__Croquette1995__Motio -- --depth 1
```

## Installation du Flutter SDK (obligatoire)

`flutter` n'est **pas** préinstallé dans les sandboxes. `pubspec.yaml` exige Dart `>=3.11.0` : les vieilles versions de Flutter ne conviennent pas, il faut le SDK stable récent (**3.50.1-stable** ou plus récent de la même branche).

```bash
curl -LO https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.1-stable.tar.xz
mkdir -p "$HOME/flutter_sdk"
```

⚠️ `xz` n'est **pas** disponible dans la sandbox : ne pas utiliser `tar -xf`. Extraire via `python3` (`lzma` + `tarfile`) :

```bash
python3 - <<'EOF'
import lzma, os, tarfile
with lzma.open('flutter_linux_3.50.1-stable.tar.xz') as xz:
    with tarfile.open(fileobj=xz) as tar:
        tar.extractall(path=os.path.expanduser('~/flutter_sdk'))
EOF
export PATH="$HOME/flutter_sdk/flutter/bin:$PATH"
```

Puis :

```bash
flutter --version        # vérifier Dart >= 3.11.0
flutter pub get
```

## Fix `libsqlite3.so` (requis avant tout `flutter test`)

La bibliothèque **non versionnée** `libsqlite3.so` est absente du système (seule `libsqlite3.so.0` existe). Sans fix, **tous** les tests utilisant Drift/SQLite échouent avec `Failed to load dynamic library 'libsqlite3.so'` : `widget_test.dart`, `migration_v3_test.dart`, SRS, référentiel, etc. échouent tous pour cette seule raison.

Contournement : symlink `libsqlite3.so` → `libsqlite3.so.0` dans un répertoire accessible, puis `LD_LIBRARY_PATH` :

```bash
mkdir -p "$HOME/.local/lib"
ln -sf /usr/lib/x86_64-linux-gnu/libsqlite3.so.0 "$HOME/.local/lib/libsqlite3.so"
export LD_LIBRARY_PATH="$HOME/.local/lib:$LD_LIBRARY_PATH"
```

À faire **avant** de lancer les tests (rack à refaire si la sandbox recycle l'environnement).

## Règles de validation

Les checks de validation sont les mêmes que la CI (`.github/workflows/build-android.yml`) :

```bash
flutter analyze --no-fatal-infos
flutter test
```

Règles à respecter :

- **`pubspec.lock`** : ne **jamais committer** les modifications générées par le SDK local. Les restaurer avant le commit : `git checkout -- pubspec.lock`.
- **`flutter analyze`** : le SDK stable récent remonte des infos `deprecated_member_use` sur `package:flutter/material.dart` dans tout le repo. Elles sont **préexistantes et non fatales** (CI en `--no-fatal-infos`). Ne pas les corriger dans une PR qui n'a pas ce scope.
- **Tests widget** : la surface par défaut est 800×600. Pour tester des écrans plus hauts (ex. onboarding), redéfinir la surface dans le test :

  ```dart
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  ```

## Internationalisation (i18n)

Règles issues du milestone **« Internationalisation (i18n) & structuration par langue apprise »** (épique #69, « Issue 35 : Internationalisation (i18n) — UI multilingue & structuration par langue apprise »). Elles s'appliquent à toute PR touchant une chaîne affichée ou du contenu pédagogique.

### Framework i18n

- Mécanisme standard Flutter : `l10n.yaml` + fichiers `.arb` + `flutter gen-l10n` (+ `flutter_localizations`), FR langue de référence, EN traduit.
- Toute chaîne UI passe par les `.arb` : les littéraux de chaînes UI sont **interdits** dans `lib/` (vérifiable par grep, cf. critères d'acceptation de #69).
- Nommage des clés ARB en **camelCase**, préfixé **par écran** (ex. `referentielTitle`, `settingsVoiceSection`, `onboardingLevelQuestion`) pour éviter les collisions et retrouver la chaîne depuis l'écran.

### Deux langues à ne pas confondre

- **Langue apprise** (choisie à l'onboarding, modifiable dans les Paramètres) = **source de vérité unique du contenu** : référentiel (leçons, grammaire, conjugaisons, déclinaisons), vocabulaire, TTS, sources externes (Wiktionary, Tatoeba). Le contenu du référentiel est structuré **par langue cible** (mécanisme `has_declensions` déjà en place, à généraliser).
- **Langue d'interface** = `.arb` uniquement. Elle ne pilote jamais le contenu pédagogique ; les `.arb` ne contiennent que l'UI.

### Checks de validation i18n

En plus des checks généraux ci-dessus, toute PR i18n doit passer :

```bash
flutter gen-l10n
flutter analyze --no-fatal-infos
flutter test
```

## Responsivité & Design Pattern Adaptatif (Material Design 3)

Règles issues de l'épique #81 (« UI Adaptative : Mobile, Tablette & Desktop (Material Design 3) ») et du socle `lib/src/core/responsive/`. Toute nouvelle fonctionnalité ou refactorisation d'écran doit appliquer ce pattern dès la conception.

### Breakpoints & Métriques (`lib/src/core/responsive/breakpoints.dart`)

- **Largeur M3 (`WindowWidthClass`)** : `compact` (`< 600dp`), `medium` (`600–839dp`), `expanded` (`840–1199dp`), `large` (`1200–1599dp`), `extraLarge` (`>= 1600dp`).
- **Hauteur M3 (`WindowHeightClass`)** : `compact` (`< 480dp`, critique pour mobile paysage / split-screen), `medium` (`480–899dp`), `expanded` (`>= 900dp`).
- **Source unique** : `ResponsiveScope` est branché à la racine dans `lib/src/app.dart` (`MaterialApp.router` `builder`). Toujours lire les métriques via **`context.layout`** (`MotioLayoutMetrics` : `pageMargin` `16/24/32`, `gutter` `12/16/24`, `typographyScale`, `widthClass`, `heightClass`, `orientation`).

### Composants obligatoires (`lib/src/core/responsive/`)

- **`AdaptivePageContainer`** : enveloppe de corps d'écran appliquant les marges M3 (`16 / 24 / 32`) et un centrage borné par `maxWidth`.
- **`AdaptiveListDetail`** : layout canonique *List-Detail* M3 (1 pane en `compact`/`medium`, 2 panes côte à côte en `expanded`+ avec encadrement Bauhaus et placeholder localisé `responsiveSelectItemHint`).
- **`AdaptiveSupportingPane`** : layout canonique *Supporting Pane* M3 (1 pane vertical en `compact`/`medium`, principal + panneau secondaire latéral en `expanded`+).
- **`AdaptiveResponsiveGrid`** : grille de cartes calculée par `LayoutBuilder` à hauteur intrinsèque des lignes (sans `childAspectRatio` rigide).
- **`AdaptiveText`** (`AdaptiveText.metric`, `.headline`, `.title`, `.body`, `.label`) : typographie pilotée par `LayoutBuilder` selon les dimensions réelles du conteneur parent, bornée dans `[minFontSize, maxFontSize]`, en respectant impérativement `MediaQuery.textScalerOf(context)`.
- **`ReadableMeasureBox`** : contraint la mesure de lecture à **40–60 caractères par ligne** sur grands écrans.
- **`showAdaptiveBauhausModal<T>`** : modale adaptative Bauhaus Pastel (`showModalBottomSheet` en `compact`, `showDialog` dimensionné à bordure `1.5px` et ombre franche sans flou en `medium`+).

### Interdictions strictes

- **Interdiction des `MediaQuery.size` / `MediaQuery.sizeOf` ad-hoc dispersés** dans les écrans métier : passer par `context.layout` (et `LayoutBuilder` pour les contraintes locales).
- **Interdiction des `fontSize` figés** dans les nouveaux composants : utiliser `AdaptiveText` ou les rôles `Theme.of(context).textTheme` (police Jost).
- **Interdiction des `GridView` à `childAspectRatio` fixe** pour du contenu textuel : utiliser `AdaptiveResponsiveGrid` afin d'éviter toute troncature ou overflow avec `TextScaler`.
- **Préservation Bauhaus Pastel & i18n** : utiliser exclusivement `context.bauhaus`, `bauhausBorder`, ombres franches (`blurRadius: 0`), `NoSplash`, et zéro littéral de chaîne UI dans `lib/` (tout passe par `.arb` + `flutter gen-l10n`).

### Matrice de tests widget multi-gabarits obligatoire

Tout nouvel écran ou composant adaptatif doit être testé sans exception d'overflow ni troncature sur les **4 gabarits de référence** + accessibilité typographique :

| Profil | Dimensions logiques | Classe largeur / hauteur | `TextScaler` |
| --- | --- | --- | --- |
| Mobile portrait | `390×844` | `compact` / `medium` | `1.0` & `1.35` |
| Mobile paysage / split | `844×390` | `expanded` / `compact` | `1.0` & `1.35` |
| Tablette portrait | `768×1024` | `medium` / `expanded` | `1.0` & `1.35` |
| Desktop | `1280×800` | `large` / `medium` | `1.0` & `1.35` |

## Résumé quick-start (une session vierge fait un 100 % vert avec ça)

```bash
gh repo clone Croquette1995/Motio /workspace/github__Croquette1995__Motio -- --depth 1
cd /workspace/github__Croquette1995__Motio
curl -LO https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.1-stable.tar.xz
mkdir -p "$HOME/flutter_sdk"
python3 -c "import os,lzma,tarfile; f=lzma.open('flutter_linux_3.50.1-stable.tar.xz'); tarfile.open(fileobj=f).extractall(path=os.path.expanduser('~/flutter_sdk'))"
export PATH="$HOME/flutter_sdk/flutter/bin:$PATH"
mkdir -p "$HOME/.local/lib" && ln -sf /usr/lib/x86_64-linux-gnu/libsqlite3.so.0 "$HOME/.local/lib/libsqlite3.so"
export LD_LIBRARY_PATH="$HOME/.local/lib:$LD_LIBRARY_PATH"
flutter pub get
flutter analyze --no-fatal-infos && flutter test
```
