#!/usr/bin/env python3
"""Her tahtanın zorluğunu ölçer ve açık harflerle dengeler.

    python tools/difficulty_report.py            # yalnızca rapor
    python tools/difficulty_report.py --apply    # hedefi aşan tahtalara açık harf ekler

Ölçü "beklenen takılma"dır: ortalama bir oyuncu bulmacayı bitirmek için kaç kez
Harf ipucuna ihtiyaç duyar? Model her cevabı, kelimenin zorluk katmanına göre bir
olasılıkla bilinir sayar; kesişen ve açık harfler arttıkça bilme olasılığı artar.
Katsayılar varsayımdır, oyuncu verisi değildir. Gerçek çözüm verisi gelince
KNOWN ve TARGETS güncellenmelidir (bkz. URUN_SPEC.md, Z-1).
"""
from __future__ import annotations

import json
import random
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "puzzles"
LAYOUTS = ROOT / "tools" / "pack_layouts.json"
BANKS = ["yesilcam", "turkiye", "genel_kultur", "ingilizce", "daily", "sunday", "mega", "sprint"]
PACKS = BANKS[:4]

# Harf görmeden bilme olasılığı (katman: 1 kolay, 2 orta, 3 zor).
KNOWN = {1: 0.90, 2: 0.75, 3: 0.55}
# Zorluk etiketi -> (kabul edilen en çok beklenen takılma, en çok açık kare oranı).
TARGETS = {
    "Başlangıç": (0.5, 0.10),
    "Kolay": (0.8, 0.14),
    "Orta": (1.5, 0.10),
    "Zorlu": (2.4, 0.10),
}
# Usta bilerek zor kalır; açık harfi yoktur.
ORDER = ["Başlangıç", "Kolay", "Orta", "Zorlu", "Usta"]
RUNS = 400


def boards(bank):
    return bank.get("levels") or bank.get("puzzles") or [i["puzzle"] for i in bank["items"]]


def cells_of(entry):
    dr, dc = (0, 1) if entry["direction"] == "across" else (1, 0)
    return [(entry["row"] + i * dr, entry["col"] + i * dc) for i in range(len(entry["answer"]))]


def expected_stalls(board, revealed, tiers, runs=RUNS):
    """Bulmacayı bitirmek için gereken ortalama Harf ipucu sayısı."""
    words = [cells_of(e) for e in board["entries"]]
    base = [KNOWN[tiers.get(e["answer"], 2)] for e in board["entries"]]
    total = 0
    for run in range(runs):
        # Aynı tohumlar: iki açık harf seçimi aynı oyuncularla karşılaştırılır.
        rng = random.Random(run)
        luck = [rng.random() for _ in words]
        known = set(revealed)
        open_words = set(range(len(words)))
        while open_words:
            progress = False
            for i in list(open_words):
                share = sum(c in known for c in words[i]) / len(words[i])
                support = min(1.0, share / 0.75)
                if luck[i] <= base[i] + (1 - base[i]) * support:
                    known.update(words[i])
                    open_words.discard(i)
                    progress = True
            if open_words and not progress:
                # Oyuncu en az eksiği olan kelimeden bir harf açtırır.
                i = min(open_words, key=lambda j: (sum(c not in known for c in words[j]), j))
                known.add(next(c for c in words[i] if c not in known))
                total += 1
    return total / runs


def balance(job):
    """Hedef tutana kadar, takılmayı en çok azaltan kareyi açar."""
    name, board, tiers, apply = job
    revealed = [tuple(c) for c in board["revealed"]]
    before = expected_stalls(board, revealed, tiers)
    after = before
    goal = TARGETS.get(board["difficulty"]) if name in PACKS else None
    words = [cells_of(e) for e in board["entries"]]
    every = sorted({c for w in words for c in w})
    if apply and goal:
        while after > goal[0] and len(revealed) + 1 <= goal[1] * len(every):
            # Bir kelimede en çok bir açık harf; komşu kareler birlikte açılmaz.
            options = [
                c for c in every
                if all(abs(c[0] - x[0]) + abs(c[1] - x[1]) > 1 for x in revealed)
                and not any(c in w and any(x in w for x in revealed) for w in words)
            ]
            if not options:
                break
            best = min(options, key=lambda c: (expected_stalls(board, revealed + [c], tiers, 120), c))
            revealed.append(best)
            after = expected_stalls(board, revealed, tiers)
    return name, board["id"], before, after, [list(c) for c in revealed], len(every)


def tier_table():
    import generate_puzzles as g

    table = {}
    for lang, pools in {
        "tr": [g.YESILCAM_WORDS, g.EXTRA_YESILCAM, g.MORE_YESILCAM,
               g.TURKIYE_WORDS, g.EXTRA_TURKIYE, g.MORE_TURKIYE,
               g.GENEL_KULTUR_WORDS, g.EXTRA_GENEL_KULTUR, g.MORE_GENEL, g.EXTRA_SHORT],
        "en": [g.INGILIZCE_WORDS, g.EXTRA_INGILIZCE],
    }.items():
        for pool in pools:
            for word, _, tier in pool:
                table.setdefault(g.normalize_word(word, lang), min(max(tier, 1), 3))
    return table


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    apply = "--apply" in sys.argv
    tiers = tier_table()
    banks = {n: json.loads((OUT / f"{n}.json").read_text(encoding="utf-8")) for n in BANKS}
    jobs = [(n, b, {e["answer"]: tiers.get(e["answer"], 2) for e in b["entries"]}, apply)
            for n in BANKS for b in boards(banks[n])]
    with ProcessPoolExecutor(max_workers=6) as pool:
        results = list(pool.map(balance, jobs, chunksize=2))

    if apply:
        # Yedek günlüklerin etiketi ölçülen sıraya göredir: beşer beşer.
        ranked = sorted((r[3], j[1]["id"], j[1]) for r, j in zip(results, jobs) if j[0] == "daily")
        for i, (_, _, board) in enumerate(ranked):
            board["difficulty"] = ORDER[1 + i * 3 // len(ranked)]

    by_label = {}
    for (name, board, _, _), (_, _, before, after, revealed, size) in zip(jobs, results):
        key = (name if name not in PACKS else "paket", board["difficulty"])
        by_label.setdefault(key, []).append((before, after, len(board["revealed"]), len(revealed), size))
        board["revealed"] = revealed
    print(f"{'grup':8s} {'zorluk':12s} adet  takılma önce→sonra (en kötü)   açık harf önce→sonra")
    for (group, label), rows in by_label.items():
        n = len(rows)
        avg = [sum(r[i] for r in rows) / n for i in range(4)]
        print(f"{group:8s} {label:12s} {n:3d}   {avg[0]:.2f} → {avg[1]:.2f} "
              f"({max(r[0] for r in rows):.2f} → {max(r[1] for r in rows):.2f})   "
              f"{avg[2]:.1f} → {avg[3]:.1f}")
    for group, labels in (("paket", ORDER), ("daily", ORDER[1:4])):
        means = [sum(r[1] for r in by_label[group, x]) / len(by_label[group, x]) for x in labels]
        if means != sorted(means):
            sys.exit(f"{group}: zorluk sırası bozuk {means}")
    print("[OK] Zorluk etiketleri ölçülen sırayla uyumlu.")
    if not apply:
        return
    for name, bank in banks.items():
        (OUT / f"{name}.json").write_text(json.dumps(bank, ensure_ascii=False, indent=2), encoding="utf-8")
    layouts = json.loads(LAYOUTS.read_text(encoding="utf-8"))
    for name in PACKS:
        for board in boards(banks[name]):
            layouts[board["id"]]["revealed"] = board["revealed"]
    lines = [f"    {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}" for k, v in layouts.items()]
    LAYOUTS.write_text("{\n" + ",\n".join(lines) + "\n}\n", encoding="utf-8")


if __name__ == "__main__":
    main()
