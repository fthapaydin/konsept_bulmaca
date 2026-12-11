#!/usr/bin/env python3
"""
Anagram modülünün içeriğini üretir: assets/puzzles/anagram.json

Kullanım:
    python tools/generate_anagram.py

Kelimeler ve sorular kare bulmaca bankalarından (Yeşilçam, Türkiye,
Genel Kültür) gelir. Her bölümde 8 kelime vardır; harfler karıştırılmış
verilir, oyuncu soruya bakıp kelimeyi bulur. Bölümler kısa kelimelerden
uzun kelimelere doğru zorlaşır.

Seçim kuralları:
  - "..." boşluklu sorular (isim/soyad tamamlatan) alınmaz; anagramda
    karışık harften bir soyadı çıkarmak keyifsiz olur.
  - Aynı kelime iki kez çıkmaz.
  - Karışık hâl, kelimenin kendisi olamaz; harflerin en fazla üçte biri
    yerinde kalabilir. Karışık hâl bankadaki başka bir kelimeyi de
    oluşturamaz.
"""

from __future__ import annotations

import json
import random
from pathlib import Path
from typing import Dict, List, Set, Tuple

from extra_word_banks import EXTRA_GENEL_KULTUR, EXTRA_TURKIYE, EXTRA_YESILCAM
from generate_puzzles import (
    GENEL_KULTUR_WORDS,
    TURKIYE_WORDS,
    YESILCAM_WORDS,
    dedupe_pool,
)

ROOT = Path(__file__).resolve().parent.parent
OUT_PATH = ROOT / "assets" / "puzzles" / "anagram.json"

WORDS_PER_LEVEL = 8

# (bölüm aralığı, kelime uzunluğu aralığı, zorluk etiketi)
LEVEL_PLAN = [
    (range(1, 7), (4, 5), "Kolay"),
    (range(7, 16), (5, 6), "Orta"),
    (range(16, 25), (6, 7), "Zor"),
    (range(25, 31), (7, 9), "Usta"),
]

# Yeşilçam bankasında yer alıp filmle ilgisi olmayan kelimeler oyuncuya
# doğru kategoriyle gösterilsin.
CATEGORY_OVERRIDES = {
    "BOĞAZ": "Türkiye",
    "KÖPRÜ": "Türkiye",
    "DOMATES": "Türkiye",
    "EMİRGAN": "Türkiye",
    "TARABYA": "Türkiye",
    "GALATA": "Türkiye",
    "ÖMERCİK": "Genel Kültür",
}

SOURCES = [
    ("Yeşilçam", YESILCAM_WORDS + EXTRA_YESILCAM),
    ("Türkiye", TURKIYE_WORDS + EXTRA_TURKIYE),
    ("Genel Kültür", GENEL_KULTUR_WORDS + EXTRA_GENEL_KULTUR),
]


def build_pool() -> List[Tuple[str, str, str]]:
    pool: List[Tuple[str, str, str]] = []
    seen: Set[str] = set()
    for category, raw in SOURCES:
        for word, clue, tier in dedupe_pool(raw, "tr"):
            if tier == 99 or word in seen:
                continue
            if "..." in clue or "…" in clue:
                continue
            # Tek harfin tekrarından oluşan ya da çok kısa kelimeler anagram olmaz.
            if len(word) < 4 or len(set(word)) < 3:
                continue
            seen.add(word)
            pool.append((word, clue, CATEGORY_OVERRIDES.get(word, category)))
    return pool


def scramble(word: str, rng: random.Random, forbidden: Set[str]) -> str:
    letters = list(word)
    max_fixed = len(word) // 3
    for _ in range(500):
        rng.shuffle(letters)
        candidate = "".join(letters)
        fixed = sum(1 for a, b in zip(candidate, word) if a == b)
        if candidate != word and fixed <= max_fixed and candidate not in forbidden:
            return candidate
    raise ValueError(f"Karıştırılamadı: {word}")


def main() -> None:
    rng = random.Random(20261210)
    pool = build_pool()
    all_words = {w for w, _, _ in pool}
    used: Set[str] = set()
    levels: List[Dict] = []

    for level_range, (min_len, max_len), difficulty in LEVEL_PLAN:
        for level in level_range:
            candidates = [
                p for p in pool
                if p[0] not in used and min_len <= len(p[0]) <= max_len
            ]
            rng.shuffle(candidates)
            # Bir bölümde kategoriler karışık gelsin: önce her kategoriden
            # sırayla al, kalan yerleri doldur.
            by_cat: Dict[str, List[Tuple[str, str, str]]] = {}
            for c in candidates:
                by_cat.setdefault(c[2], []).append(c)
            picked: List[Tuple[str, str, str]] = []
            while len(picked) < WORDS_PER_LEVEL and any(by_cat.values()):
                for cat in list(by_cat):
                    if by_cat[cat] and len(picked) < WORDS_PER_LEVEL:
                        picked.append(by_cat[cat].pop())
            if len(picked) < WORDS_PER_LEVEL:
                raise ValueError(f"Bölüm {level} için yeterli kelime yok")
            picked.sort(key=lambda p: (len(p[0]), p[0]))

            words = []
            for answer, clue, category in picked:
                used.add(answer)
                words.append({
                    "answer": answer,
                    "letters": scramble(answer, rng, all_words),
                    "clue": clue,
                    "category": category,
                })
            levels.append({
                "id": f"anagram_{level:02d}",
                "level": level,
                "difficulty": difficulty,
                "words": words,
            })

    data = {
        "id": "anagram",
        "name": "Anagram",
        "description": "Karışık harfleri sıraya koyup sorudaki kelimeyi bul.",
        "language": "tr",
        "module": "anagram",
        "levels": levels,
    }
    OUT_PATH.write_text(
        json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    total = sum(len(l["words"]) for l in levels)
    print(f"[OK] anagram -> {len(levels)} bölüm, {total} kelime "
          f"(havuz: {len(pool)})")


if __name__ == "__main__":
    main()
