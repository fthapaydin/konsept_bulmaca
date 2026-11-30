#!/usr/bin/env python3
"""
Kareli — Firebase Firestore (`daily_puzzles/{YYYY-MM-DD}`) Canlı Günlük Bulmaca Üreteci.

Kullanım:
    python tools/generate_firebase_dailies.py
    python tools/generate_firebase_dailies.py --start 2026-11-16 --days 60

5 konsept havuzunun (Yeşilçam, Türkiye & Mutfak, Genel Kültür, Atasözleri & Deyimler)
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

from atasozleri_word_bank import ATASOZLERI_WORDS
from extra_word_banks import (
    EXTRA_GENEL_KULTUR,
    EXTRA_TURKIYE,
    EXTRA_YESILCAM,
)
from generate_puzzles import (
    GENEL_KULTUR_WORDS,
    TURKIYE_WORDS,
    YESILCAM_WORDS,
    assign_numbers_and_format,
    build_single_puzzle,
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


def build_dated_dailies(start_date: dt.date, days: int) -> Dict[str, dict]:
    labeled_pools: List[Tuple[str, List[Tuple[str, str, int]]]] = [
        ("Yeşilçam", YESILCAM_WORDS + EXTRA_YESILCAM),
        ("Türkiye", TURKIYE_WORDS + EXTRA_TURKIYE),
        ("Genel Kültür", GENEL_KULTUR_WORDS + EXTRA_GENEL_KULTUR),
        ("Atasözü", ATASOZLERI_WORDS),
    ]

    combined: List[Tuple[str, str]] = []
    seen = set()
    for label, pool in labeled_pools:
        for w, clue, _tier in pool:
            nw = normalize_word(w, "tr")
            if nw in seen or not (3 <= len(nw) <= 7):
                continue
            seen.add(nw)
            combined.append((nw, f"[{label}] {clue}"))

    rng = random.Random(20261130)
    result: Dict[str, dict] = {}
    recent_words: List[str] = []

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

        # Son 5 günde kullanılan kelimeleri öncelikten düşürerek yüksek çeşitlilik sağla
        recent_set = set(recent_words[-45:])
        fresh_pool = [item for item in combined if item[0] not in recent_set]
        if len(fresh_pool) < 80:
            fresh_pool = combined

        _, placements = build_single_puzzle(
            rows=rows,
            cols=cols,
            min_words=min_w,
            max_words=max_w,
            primary_pool=fresh_pool,
            fallback_pool=combined,
            rng=rng,
            trials=140,
        )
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
        for entry in puzzle["entries"]:
            recent_words.append(entry["answer"])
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
    args = parser.parse_args()
    start_date = dt.date.fromisoformat(args.start)
    puzzles = build_dated_dailies(start_date, args.days)

    OUT_FILE.write_text(
        json.dumps(puzzles, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    keys = sorted(puzzles.keys())
    print(f"[OK] {len(keys)} canlı günlük bulmaca üretildi: {keys[0]} .. {keys[-1]}")
    print(f"     Çıktı: {OUT_FILE}")


if __name__ == "__main__":
    main()
