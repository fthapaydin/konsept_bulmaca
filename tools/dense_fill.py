"""Verilen havuzdan bir tahtaya sığabildiği kadar çok kelime yerleştirir.

Yöntem: rastgele doldur, kelimelerin bir kısmını sök, boşlukları yeniden doldur;
kelime sayısı azalmıyorsa yeni hâli tut. Sonuç yalnızca tohuma bağlıdır.
"""
import random

ACROSS, DOWN = "across", "down"


def _cells(word, r, c, d):
    return [(r, c + i) if d == ACROSS else (r + i, c) for i in range(len(word))]


def _fits(grid, rows, cols, word, r, c, d):
    """Kelime en az bir harfte kesişiyor ve komşularına bitişmiyorsa True."""
    n = len(word)
    if r < 0 or c < 0:
        return False
    if d == ACROSS:
        if c + n > cols or (r, c - 1) in grid or (r, c + n) in grid:
            return False
        path = [(r, c + i) for i in range(n)]
    else:
        if r + n > rows or (r - 1, c) in grid or (r + n, c) in grid:
            return False
        path = [(r + i, c) for i in range(n)]
    crossed = new = False
    last_filled = False
    for ch, (y, x) in zip(word, path):
        cur = grid.get((y, x))
        if cur is not None:
            # Art arda iki dolu kare, aynı yönde başka bir kelimedir.
            if cur != ch or last_filled:
                return False
            crossed = last_filled = True
            continue
        last_filled = False
        new = True
        if d == ACROSS:
            if (y - 1, x) in grid or (y + 1, x) in grid:
                return False
        elif (y, x - 1) in grid or (y, x + 1) in grid:
            return False
    return crossed and new


def _grid_of(placed):
    return {
        cell: ch
        for word, r, c, d in placed
        for ch, cell in zip(word, _cells(word, r, c, d))
    }


def _connected(placed):
    """Söküm sonrası en büyük bağlı kelime kümesi."""
    owners = {}
    for i, p in enumerate(placed):
        for cell in _cells(*p):
            owners.setdefault(cell, []).append(i)
    links = {i: set() for i in range(len(placed))}
    for ids in owners.values():
        for i in ids:
            links[i].update(ids)
    best, seen = set(), set()
    for start in links:
        if start in seen:
            continue
        group, todo = {start}, [start]
        while todo:
            for j in links[todo.pop()] - group:
                group.add(j)
                todo.append(j)
        seen |= group
        if len(group) > len(best):
            best = group
    return [placed[i] for i in sorted(best)]


def _fill(placed, by_letter, topics, rows, cols, limit, rng):
    grid = _grid_of(placed)
    used = {p[0] for p in placed}
    busy = set().union(*(topics.get(w, ()) for w in used))
    queue = list(grid)
    rng.shuffle(queue)
    # Kısa kelimeler daha çok yer bırakır; ağırlık her turda değişir.
    weight = rng.choice((-1.0, 0.0, 0.5, 1.0, 2.0))
    while queue and len(placed) < limit:
        y, x = queue.pop()
        options = by_letter.get(grid[(y, x)], ())
        options = sorted(options, key=lambda o: rng.random() * 3 + weight * len(o[0]))
        horizontal = (y, x - 1) in grid or (y, x + 1) in grid
        vertical = (y - 1, x) in grid or (y + 1, x) in grid
        if horizontal and vertical:
            continue
        d = DOWN if horizontal else ACROSS
        for word, i in options:
            if word in used or topics.get(word, frozenset()) & busy:
                continue
            r, c = (y, x - i) if d == ACROSS else (y - i, x)
            if _fits(grid, rows, cols, word, r, c, d):
                placed.append((word, r, c, d))
                used.add(word)
                busy |= topics.get(word, frozenset())
                for ch, cell in zip(word, _cells(word, r, c, d)):
                    if cell not in grid:
                        grid[cell] = ch
                        queue.insert(rng.randrange(len(queue) + 1), cell)
                break
    return placed


def _score(placed, limit):
    letters = sum(len(p[0]) for p in placed)
    if len(placed) >= limit:
        # Hedef dolunca uzun kelimeleri yeğle; kısalar sonraki tahtalara kalsın.
        return len(placed), 1000 + letters
    return len(placed), letters - len(_grid_of(placed))


def dense_fill(rows, cols, words, topics, limit, seed, rounds, must_have=None):
    rng = random.Random(seed)
    words = [w for w in words if 3 <= len(w) <= max(rows, cols)]
    by_letter = {}
    for w in words:
        for i, ch in enumerate(w):
            by_letter.setdefault(ch, []).append((w, i))
    seeds = [must_have] if must_have else [w for w in words if len(w) >= 4] or words

    def fresh():
        w = rng.choice(seeds)
        if rng.random() < 0.5:
            first = (w, rng.randrange(rows), rng.randrange(cols - len(w) + 1), ACROSS)
        else:
            first = (w, rng.randrange(rows - len(w) + 1), rng.randrange(cols), DOWN)
        return _fill([first], by_letter, topics, rows, cols, limit, rng)

    starts = max(1, rounds // 5)
    current = max((fresh() for _ in range(starts)), key=lambda p: _score(p, limit))
    for _ in range(rounds - starts):
        keep = 1 - rng.uniform(0.15, 0.6)
        kept = [p for p in current if p[0] == must_have or rng.random() < keep]
        kept = _connected(kept) if kept else []
        if not kept or (must_have and all(p[0] != must_have for p in kept)):
            continue
        candidate = _fill(kept, by_letter, topics, rows, cols, limit, rng)
        if _score(candidate, limit) >= _score(current, limit):
            current = candidate
    return _score(current, limit), current
