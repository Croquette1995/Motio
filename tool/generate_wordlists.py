#!/usr/bin/env python3
"""Génère les wordlists de fréquence Zipf embarquées (Issue 31 / Issue 51).

One-off, hors app : requiert Python 3 + le paquet `wordfreq` (pip install wordfreq==3.0.2).

    python3 tool/generate_wordlists.py

Exporte par langue `assets/wordlists/wordlist_<lang>.json` : un objet JSON
`word -> zipf` (2 décimales), formes de surface TELLES QUELLES (pas de
lemmatisation à la génération : le lemme est résolu au lookup, Issue 32),
triées par fréquence décroissante :
  - toute la bande A1/A2/B1 (`zipf >= 3.5`) issue du top N ;
  - un pool B2 maîtrisé (`2.5 <= zipf < 3.5`, jusqu'à `MAX_B2 = 3 500` entrées/langue).

Filtrage strict (Issue 51 / #97) : mots >= 2 caractères, aucune contraction
(`'`, `’`, `‘`, `ʼ`), aucun caractère non alphabétique (hors tirets internes).

Attribution des données (obligatoire, CC BY-SA 4.0) :
  Word frequency data par Robyn Speer (2022), rspeer/wordfreq v3.0.2,
  Zenodo DOI 10.5281/zenodo.7199437 — redistribution CC BY-SA 4.0.
"""

import json
import os
import re

from wordfreq import top_n_list, zipf_frequency

LANGS = ["en", "fr", "de", "es", "it", "pt", "nl", "sv", "pl", "ro"]
TOP_N = 60_000
A1_MIN_ZIPF = 5.1
A2_MIN_ZIPF = 4.5
B1_MIN_ZIPF = 3.5
B2_MIN_ZIPF = 2.5
MAX_B2 = 3_500
MIN_REQUIRED_B2 = 1_300
# Aligné avec TatoebaService._alphabeticTokenRegex (lettres latines + tirets internes).
VALID_WORD_RE = re.compile(
    r"^[A-Za-z\u00c0-\u00d6\u00d8-\u00f6\u00f8-\u024f]+(?:-[A-Za-z\u00c0-\u00d6\u00d8-\u00f6\u00f8-\u024f]+)*$"
)
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "wordlists")


def is_valid_token(word: str) -> bool:
    if len(word) < 2:
        return False
    if not VALID_WORD_RE.match(word):
        return False
    return all(c.isalpha() or c == "-" for c in word)


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    total_bytes = 0
    for lang in LANGS:
        above_b2 = {}
        b2_candidates = []
        for word in top_n_list(lang, TOP_N):
            clean = word.strip().lower()
            if not is_valid_token(clean):
                continue
            zipf = round(zipf_frequency(clean, lang), 2)
            if zipf >= B1_MIN_ZIPF:
                above_b2.setdefault(clean, zipf)
            elif zipf >= B2_MIN_ZIPF and clean not in above_b2:
                b2_candidates.append((clean, zipf))

        b2_candidates.sort(key=lambda kv: kv[1], reverse=True)
        entries = dict(above_b2)
        b2_count = 0
        for clean, zipf in b2_candidates:
            if b2_count >= MAX_B2:
                break
            if clean not in entries:
                entries[clean] = zipf
                b2_count += 1

        if b2_count < MIN_REQUIRED_B2:
            raise RuntimeError(
                f"{lang}: seulement {b2_count} mots B2 (< {MIN_REQUIRED_B2})"
            )

        ordered = dict(sorted(entries.items(), key=lambda kv: kv[1], reverse=True))
        out_path = os.path.join(OUT_DIR, f"wordlist_{lang}.json")
        with open(out_path, "w", encoding="utf-8") as f:
            json.dump(ordered, f, ensure_ascii=False, separators=(",", ":"))

        size_bytes = os.path.getsize(out_path)
        total_bytes += size_bytes
        a1 = sum(1 for v in ordered.values() if v >= A1_MIN_ZIPF)
        a2 = sum(1 for v in ordered.values() if A2_MIN_ZIPF <= v < A1_MIN_ZIPF)
        b1 = sum(1 for v in ordered.values() if B1_MIN_ZIPF <= v < A2_MIN_ZIPF)
        b2 = sum(1 for v in ordered.values() if B2_MIN_ZIPF <= v < B1_MIN_ZIPF)
        print(
            f"{lang}: {len(ordered)} entrées "
            f"(A1={a1}, A2={a2}, B1={b1}, B2={b2}), "
            f"{size_bytes / 1024:.0f} Ko"
        )
    print(f"Total: {total_bytes / (1024 * 1024):.2f} Mo")


if __name__ == "__main__":
    main()

