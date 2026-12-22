#!/usr/bin/env python3
"""
Kareli — Firebase Firestore (`daily_puzzles/{YYYY-MM-DD}`) Canlı Günlük Bulmaca Üreteci.

Kullanım:
    python tools/generate_firebase_dailies.py
    python tools/generate_firebase_dailies.py --start 2027-03-31 --days 45 --history assets/puzzles/calendar.json --output tools/yeni_takvim.json

Türkçe konsept havuzlarının (Yeşilçam, Türkiye & Mutfak, Genel Kültür)
tamamından karma, doğrulanmış 6x6 ve 7x7 günlük bulmacalar üretir ve
tools/firebase_daily_puzzles.json dosyasına yazar.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import random
from pathlib import Path
from typing import Dict, List, Tuple

from daily_words import DAILY_WORDS
from editorial import EXCLUDED, EXTRA_SHORT
from extra_word_banks import (
    EXTRA_GENEL_KULTUR,
    EXTRA_TURKIYE,
    EXTRA_YESILCAM,
)
from more_words import MORE_GENEL, MORE_TURKIYE, MORE_YESILCAM
from generate_puzzles import (
    GENEL_KULTUR_WORDS,
    TURKIYE_WORDS,
    YESILCAM_WORDS,
    assign_numbers_and_format,
    build_dense,
    normalize_word,
)

ROOT = Path(__file__).resolve().parent.parent
OUT_FILE = ROOT / "tools" / "firebase_daily_puzzles.json"

TR_MONTHS = [
    "Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran",
    "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık",
]


def format_tr_date(d: dt.date) -> str:
    return f"{d.day} {TR_MONTHS[d.month - 1]}"


def bundled_answers() -> set[str]:
    manifest = json.loads((ROOT / "assets/puzzles/manifest.json").read_text(encoding="utf-8"))
    paths = manifest["packs"] + [manifest[k] for k in ("sprint", "daily", "sunday", "mega")]
    answers = set()
    for path in paths:
        bank = json.loads((ROOT / path).read_text(encoding="utf-8"))
        puzzles = bank.get("levels") or bank.get("puzzles") or [
            item["puzzle"] for item in bank["items"]
        ]
        answers.update(entry["answer"] for p in puzzles for entry in p["entries"])
    return answers


def build_dated_dailies(
    start_date: dt.date, days: int, history_file: Path = OUT_FILE,
) -> Dict[str, dict]:
    if days < 1:
        raise ValueError("Gün sayısı pozitif olmalı.")
    labeled_pools: List[Tuple[str, List[Tuple[str, str, int]]]] = [
        ("Yeşilçam", YESILCAM_WORDS + EXTRA_YESILCAM + MORE_YESILCAM),
        ("Türkiye", TURKIYE_WORDS + EXTRA_TURKIYE + MORE_TURKIYE),
        ("Genel Kültür", GENEL_KULTUR_WORDS + EXTRA_GENEL_KULTUR + EXTRA_SHORT + MORE_GENEL),
    ]

    for category, pairs in DAILY_WORDS.items():
        labeled_pools.append((category, [(w, clue, 1) for w, clue in pairs.items()]))

    combined: List[Tuple[str, str]] = []
    seen = bundled_answers()
    for label, pool in labeled_pools:
        for w, clue, _tier in pool:
            nw = normalize_word(w, "tr")
            if nw in EXCLUDED or nw in seen or not (3 <= len(nw) <= 7):
                continue
            seen.add(nw)
            category = "Türkiye" if nw in {"BOĞAZ", "KÖPRÜ", "EMİRGAN", "TARABYA", "GALATA"} else label
            combined.append((nw, f"[{category}] {clue}"))

    rng = random.Random(start_date.toordinal())
    result: Dict[str, dict] = {}
    # 31 günlük arşivde hiçbir cevap iki kez görünmesin. Yeni üretimde
    # başlangıçtan önceki yayımlanmış günleri de hesaba kat.
    history = json.loads(history_file.read_text(encoding="utf-8")) if history_file.exists() else {}
    recent = []
    for offset in range(30, 0, -1):
        prev = (start_date - dt.timedelta(days=offset)).isoformat()
        recent.append({e["answer"] for e in history.get(prev, {}).get("entries", [])})
    # Önceki takvimde geçenler en son çare olarak kullanılır.
    used = {e["answer"] for board in history.values() for e in board["entries"]}

    for i in range(days):
        day = start_date + dt.timedelta(days=i)
        date_key = day.isoformat()
        # Hafta sonu biraz daha büyük 7x7 gazete bulmacası!
        is_weekend = day.weekday() >= 5
        rows = 7 if is_weekend else 6
        cols = 7 if is_weekend else 6
        min_w = 7 if is_weekend else 5
        max_w = 10 if is_weekend else 8
        diff = "Hafta Sonu Özel" if is_weekend else ("Orta" if i % 2 == 1 else "Kolay")

        blocked = set().union(*recent)
        fresh_pool = [item for item in combined if item[0] not in used]
        if sum(len(w) <= rows for w, _ in fresh_pool) < 30:
            used = blocked.copy()
            fresh_pool = [item for item in combined if item[0] not in blocked]

        # Taze kelimeler yetmezse 30 günden eski günlük cevaplar da kullanılır.
        older = [item for item in combined if item[0] not in blocked]
        placements = build_dense(rows, cols, min_w, max_w, [fresh_pool, older], rng)
        puzzle = assign_numbers_and_format(
            puzzle_id=f"daily_{date_key}",
            level=i + 1,
            title=f"{format_tr_date(day)} Bulmacası",
            difficulty=diff,
            rows=rows,
            cols=cols,
            placements=placements,
            initial_reveals=1,
            rng=rng,
        )
        answers = {entry["answer"] for entry in puzzle["entries"]}
        assert not (answers & blocked), date_key
        used.update(answers)
        recent.pop(0)
        recent.append(answers)
        result[date_key] = puzzle

    return result


def main() -> None:
    parser = argparse.ArgumentParser(description="Firebase daily_puzzles JSON üreteci")
    default_start = dt.date.today() - dt.timedelta(days=14)
    parser.add_argument(
        "--start",
        default=default_start.isoformat(),
        help="Başlangıç tarihi YYYY-MM-DD (varsayılan: 14 gün önce)",
    )
    parser.add_argument(
        "--days",
        type=int,
        default=45,
        help="Üretilecek gün sayısı (varsayılan: 45)",
    )
    parser.add_argument("--output", type=Path, default=OUT_FILE,
                        help="Eski takvimden ayrı bir JSON dosyası da yazılabilir")
    parser.add_argument("--history", type=Path, default=OUT_FILE,
                        help="Son 30 günün cevaplarını içeren önceki takvim")
    args = parser.parse_args()
    start_date = dt.date.fromisoformat(args.start)
    puzzles = build_dated_dailies(start_date, args.days, args.history)

    args.output.write_text(
        json.dumps(puzzles, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    keys = sorted(puzzles.keys())
    print(f"[OK] {len(keys)} canlı günlük bulmaca üretildi: {keys[0]} .. {keys[-1]}")
    print(f"     Çıktı: {args.output}")


if __name__ == "__main__":
    main()
