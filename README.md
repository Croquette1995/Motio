# Motio

[![Build Flutter Android](https://github.com/Croquette1995/Motio/actions/workflows/build-android.yml/badge.svg)](https://github.com/Croquette1995/Motio/actions/workflows/build-android.yml)
![Flutter](https://img.shields.io/badge/Flutter-3-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%3E%3D3.11-0175C2?logo=dart&logoColor=white)
![Riverpod](https://img.shields.io/badge/Riverpod-2-00B4AB)
![Drift](https://img.shields.io/badge/Drift-SQLite-4479A1?logo=sqlite&logoColor=white)

> **FR** — **Motio** est une application d'apprentissage du vocabulaire (niveaux CECRL A1 à B2) multi-langues : anglais, français, allemand et roumain. Elle associe répétition espacée, exercices d'écriture manuscrite, phrases à trous, association de paires, consultation de définitions et exploration de phrases bilingues.
>
> **EN** — **Motio** is a multi-language vocabulary learning application (CEFR levels A1 to B2): English, French, German and Romanian. It combines spaced repetition, handwriting practice, fill-in-the-blank exercises, pair matching, dictionary definitions, and bilingual sentence exploration.

---

## Fonctionnalités / Features

| Fonctionnalité / Feature | Description (FR) | Description (EN) |
| :--- | :--- | :--- |
| **Répétition espacée (SRS)** | Planification des révisions selon les réussites et échecs (`Nouveau`, `En apprentissage`, `En révision`, `Maîtrisé`). | Review scheduling based on recall success and failure (`New`, `Learning`, `Review`, `Mastered`). |
| **Trois modes d'exercice** | Écriture manuscrite sur zone de dessin (avec reconnaissance embarquée sur mobile), phrases à trous en contexte et association anglais/français. | Handwriting canvas (with on-device mobile recognition), fill-in-the-blank sentences, and English/French pair matching. |
| **Niveaux CECRL & Domaines** | Sélection du niveau actif (A1 à B2) et suivi de la progression par domaine thématique (9 catégories). | Active level selection (A1 to B2) and progress tracking across 9 thematic domains. |
| **Vocabulaire & Définitions** | Catalogue filtrable (catégorie, niveau, statut, recherche) avec définitions, synonymes et étymologie via Wiktionnaire. | Filterable word catalogue (category, level, status, search) with Wiktionary definitions, synonyms, and etymology. |
| **Explorateur Tatoeba** | Recherche de phrases bilingues anglais/français et ajout de mots extraits à la base locale sans doublon. | Bilingual English/French sentence search with duplicate-free addition of extracted words to the local database. |
| **Synthèse vocale (TTS)** | Prononciation des mots et phrases d'exemple avec choix de voix, vitesse, tonalité et volume. | Text-to-speech playback for words and example sentences with configurable voice, rate, pitch, and volume. |

---

## Langues d'apprentissage / Learning languages

La langue apprise est choisie à l'onboarding et pilotée de bout en bout (Issue 74) : onboarding, test de positionnement, corpus servi, verrouillage et montée en niveau CECRL, reset d'apprentissage — le tout scopé par langue.

The learning language is selected at onboarding and drives the whole experience (Issue 74): onboarding, placement quiz, served corpus, CEFR level locking and level-up, learning reset — all scoped per language.

| Langue / Language | Code | Vocabulaire embarqué (A1→B2) | Grammaire & référentiel (v1.3) | TTS | Wordlist Zipf | Test de positionnement | Reconnaissance manuscrite |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Anglais / English 🇬🇧 | `en` | 160 mots | ✅ Complet / Full | ✅ | ✅ | ✅ | ✅ (ML Kit) |
| Français / French 🇫🇷 | `fr` | 40 mots | ✅ Complet / Full | ✅ | ✅ | ✅ | ✅ (ML Kit) |
| Allemand / German 🇩🇪 | `de` | 40 mots | ✅ Complet / Full | ✅ | ✅ | ✅ | ✅ (ML Kit, `de-DE`) |
| Roumain / Romanian 🇷🇴 | `ro` | 40 mots | ✅ Complet / Full | ✅ | ✅ | ✅ | ✅ (ML Kit, `ro-RO`) |

Notes :

- L'interface de l'application est localisée en français et en anglais (indépendante de la langue apprise, Issue 70/73).
- La progression SRS, le niveau CECRL actif, les déblocages et la couverture de niveau sont stockés **par langue** (migration Drift v4 → v5).

---

## Captures d'écran / Screenshots

| Accueil / Dashboard | Domaines / Domains | Vocabulaire / Vocabulary | Exercice / Practice |
| :---: | :---: | :---: | :---: |
| ![Motio Dashboard](docs/screenshots/dashboard.png) | ![Motio Domains](docs/screenshots/domains.png) | ![Motio Vocabulary](docs/screenshots/vocabulary.png) | ![Motio Canvas Session](docs/screenshots/session-canvas.png) |

---

## Technologies

- **Flutter & Dart** : base de code unique pour Android, iOS, Linux et Web.
- **Riverpod & GoRouter** : gestion d'état réactive et navigation déclarative.
- **Drift (SQLite)** : stockage local hors-ligne typé sur mobile et Web (WASM).
- **Google ML Kit (Digital Ink)** : reconnaissance d'écriture manuscrite embarquée sur mobile.
- **Dio** : requêtes HTTP vers les API publiques Wiktionnaire et Tatoeba (sans clé API).
- **Flutter TTS** : lecture vocale des mots et phrases d'exemple.

---

## Sources & Crédits / Data Sources & Credits

Les contenus embarqués ou consommés proviennent de sources ouvertes :

- **Wiktionnaire** (CC BY-SA 4.0) · wiktionary.org
- **Tatoeba** (CC BY 2.0 FR) · tatoeba.org
- **UniMorph** (CC BY-SA 4.0) · unimorph.github.io
- **Wordlists de fréquence [wordfreq](https://github.com/rspeer/wordfreq)** — © Robyn Speer (2022), wordfreq v3.0.2, données **CC BY-SA 4.0**, Zenodo DOI [10.5281/zenodo.7199437](https://doi.org/10.5281/zenodo.7199437). Wordlists embarquées `assets/wordlists/wordlist_<lang>.json` (en, fr, de, es, it, pt, nl, sv, pl, ro), régénérables via `python3 tool/generate_wordlists.py`.

---


## Installation & Commandes / Setup & Commands

### Prérequis / Prerequisites

- **Flutter SDK** (stable) et **Dart SDK** (`>= 3.11.0 < 4.0.0`)

### Lancer en local / Run Locally

```bash
git clone https://github.com/Croquette1995/Motio.git
cd Motio
flutter pub get

# Mobile / Desktop
flutter run

# Web
flutter run -d chrome
```

### Tests, Analyse & Build / Tests, Analysis & Build

```bash
# Analyse statique
flutter analyze

# Tests unitaires et widgets
flutter test

# Build APK Android
flutter build apk --split-per-abi
```
