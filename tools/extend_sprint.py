#!/usr/bin/env python3
"""Mini Sprint bankasını mevcut tahtalara dokunmadan büyütür (URUN_SPEC K-2).

    python tools/extend_sprint.py [hedef tahta sayısı]
"""

import json
import random
import sys

from daily_words import DAILY_WORDS
from editorial import EXCLUDED, EXTRA_SHORT
from extra_word_banks import (
    EXTRA_GENEL_KULTUR, EXTRA_INGILIZCE, EXTRA_TURKIYE, EXTRA_YESILCAM,
)
from generate_firebase_dailies import ROOT, bundled_answers
from generate_puzzles import (
    GENEL_KULTUR_WORDS, INGILIZCE_WORDS, TURKIYE_WORDS, YESILCAM_WORDS,
    assign_numbers_and_format, build_dense, dedupe_pool, validate_puzzle,
)
from more_words import MORE_GENEL, MORE_TURKIYE, MORE_YESILCAM
from sprint_words import SPRINT_EN, SPRINT_TR

SPRINT_FILE = ROOT / "assets/puzzles/sprint.json"
COLORS = {
    "tr": ("#EA580C", "#9A3412", "#FFF7ED"),
    "en": ("#1D4ED8", "#1E3A8A", "#EFF6FF"),
}


def short_words(raw, lang, tag):
    return [
        (w, f"[{tag}] {c}")
        for w, c, tier in dedupe_pool(raw, lang)
        if tier <= 2 and 3 <= len(w) <= 5
    ]


def main() -> None:
    target = int(sys.argv[1]) if len(sys.argv) > 1 else 40
    bank = json.loads(SPRINT_FILE.read_text(encoding="utf-8"))
    items = bank["items"]

    used = bundled_answers() | EXCLUDED
    for path in ("assets/puzzles/anagram.json", "assets/puzzles/calendar.json"):
        data = json.loads((ROOT / path).read_text(encoding="utf-8"))
        for board in data.get("levels") or data.values():
            used.update(e["answer"] for e in board["entries"])

    pools = {
        "tr": [(w, f"[Günlük Yaşam] {c}") for w, c in SPRINT_TR.items()]
        + short_words(GENEL_KULTUR_WORDS + EXTRA_GENEL_KULTUR + EXTRA_SHORT + MORE_GENEL,
                      "tr", "Genel Kültür")
        + short_words(TURKIYE_WORDS + EXTRA_TURKIYE + MORE_TURKIYE, "tr", "Türkiye")
        + short_words(YESILCAM_WORDS + EXTRA_YESILCAM + MORE_YESILCAM, "tr", "Yeşilçam")
        + [(w, f"[{tag}] {c}") for tag, words in DAILY_WORDS.items()
           for w, c in words.items() if 3 <= len(w) <= 5],
        "en": [(w, f"[İngilizce] {c}") for w, c in SPRINT_EN.items()]
        + short_words(INGILIZCE_WORDS + EXTRA_INGILIZCE, "en", "İngilizce"),
    }

    rng = random.Random(202740)
    for number in range(len(items) + 1, target + 1):
        fresh = {
            lang: [(w, c) for w, c in dict(reversed(pool)).items() if w not in used]
            for lang, pool in pools.items()
        }
        # Kelimesi daha bol olan dilden devam et; havuzlar birlikte tükensin.
        lang = max(fresh, key=lambda key: len(fresh[key]))
        placements = build_dense(5, 5, 4, 5, [fresh[lang]], rng, use_topics=False)
        puzzle = assign_numbers_and_format(
            puzzle_id=f"sprint_{number:02d}", level=number,
            title=f"Mini Sprint #{number}", difficulty="Hız Turu",
            rows=5, cols=5, placements=placements, initial_reveals=2, rng=rng,
        )
        validate_puzzle(puzzle)
        used.update(e["answer"] for e in puzzle["entries"])
        primary, secondary, surface = COLORS[lang]
        items.append({
            "language": lang, "primaryColor": primary, "secondaryColor": secondary,
            "surfaceColor": surface, "puzzle": puzzle,
        })
        print(number, lang, " ".join(e["answer"] for e in puzzle["entries"]), flush=True)

    SPRINT_FILE.write_text(json.dumps(bank, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"[OK] {len(items)} Mini Sprint tahtası")


if __name__ == "__main__":
    main()
