#!/usr/bin/env python3
"""Deterministic generator for Compile Errors: The Night Camp.

Tents puzzle. A clearing is an n x n grid with pine trees fixed on some cells.
The solver must pitch exactly one tent orthogonally adjacent to every tree,
each tent paired with exactly one tree, no two tents touching even diagonally,
and every row/column tent count matched.
"""
import json
import random
import sys
from datetime import date, timedelta

SEED = 20261231
OUT = "data/levels.json"


def neigh4(r, c, n):
    for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        rr, cc = r + dr, c + dc
        if 0 <= rr < n and 0 <= cc < n:
            yield rr, cc


def touching(a, b):
    return max(abs(a[0] - b[0]), abs(a[1] - b[1])) <= 1 and a != b


def layout_ok(tents, trees, n):
    ts, tr = set(tents), set(trees)
    if ts & tr:
        return False
    for i, a in enumerate(tents):
        for b in tents[i + 1:]:
            if touching(a, b):
                return False
        adj = [q for q in neigh4(*a, n) if q in tr]
        if len(adj) != 1:
            return False
    for t in trees:
        adj = [q for q in neigh4(*t, n) if q in ts]
        if len(adj) != 1:
            return False
    return True


def solve_count(size, trees, rows, cols, cap=2):
    """Count solutions up to cap with a row-mask DFS. Returns list of solutions."""
    n = size
    tree_set = set(trees)
    row_opts = []
    for r in range(n):
        opts = []
        for m in range(1 << n):
            if m.bit_count() != rows[r] or (m & (m << 1)):
                continue
            if any(((m >> c) & 1) and (r, c) in tree_set for c in range(n)):
                continue
            opts.append(m)
        row_opts.append(opts)

    def tree_adj_count(r, c, m_above, m_same, m_below):
        cnt = 0
        if c > 0 and ((m_same >> (c - 1)) & 1):
            cnt += 1
        if c + 1 < n and ((m_same >> (c + 1)) & 1):
            cnt += 1
        if m_above is not None and ((m_above >> c) & 1):
            cnt += 1
        if m_below is not None and ((m_below >> c) & 1):
            cnt += 1
        return cnt

    def tent_tree_count(r, c):
        return sum(1 for rr, cc in neigh4(r, c, n) if (rr, cc) in tree_set)

    col_used = [0] * n
    found = []
    chosen = []

    def dfs(r, prev_mask):
        if len(found) >= cap:
            return
        if r == n:
            if any(col_used[c] != cols[c] for c in range(n)):
                return
            tents = [(rr, cc) for rr in range(n) for cc in range(n) if (chosen[rr] >> cc) & 1]
            if layout_ok(tents, list(tree_set), n):
                found.append(tents)
            return
        for m in row_opts[r]:
            if prev_mask is not None and (m & (prev_mask | (prev_mask << 1) | (prev_mask >> 1))):
                continue
            ok = True
            for c in range(n):
                if (m >> c) & 1 and col_used[c] + 1 > cols[c]:
                    ok = False
                    break
            if not ok:
                continue
            if r >= 1:
                above = chosen[r - 2] if r >= 2 else None
                for c in range(n):
                    if (r - 1, c) in tree_set:
                        if tree_adj_count(r - 1, c, above, chosen[r - 1], m) != 1:
                            ok = False
                            break
                    if ((chosen[r - 1] >> c) & 1) and tent_tree_count(r - 1, c) != 1:
                        ok = False
                        break
                if not ok:
                    continue
            chosen.append(m)
            for c in range(n):
                if (m >> c) & 1:
                    col_used[c] += 1
            dfs(r + 1, m)
            if len(found) >= cap:
                return
            for c in range(n):
                if (m >> c) & 1:
                    col_used[c] -= 1
            chosen.pop()

    dfs(0, None)
    return found


def gen_candidate(rng, n, tcount):
    cells = [(r, c) for r in range(n) for c in range(n)]
    for _ in range(500):
        rng.shuffle(cells)
        tents = []
        for cell in cells:
            if all(not touching(cell, t) for t in tents):
                tents.append(cell)
                if len(tents) == tcount:
                    break
        if len(tents) < tcount:
            continue
        used = set(tents)
        trees = []
        ok = True
        order = list(range(tcount))
        rng.shuffle(order)
        for i in order:
            t = tents[i]
            cands = []
            for q in neigh4(*t, n):
                if q in used:
                    continue
                if any(q in set(neigh4(*other, n)) for j, other in enumerate(tents) if j != i):
                    continue
                cands.append(q)
            if not cands:
                ok = False
                break
            q = rng.choice(cands)
            used.add(q)
            trees.append(q)
        if not ok or len(set(trees)) != tcount:
            continue
        if not layout_ok(tents, trees, n):
            continue
        rows = [sum(1 for r, c in tents if r == i) for i in range(n)]
        cols = [sum(1 for r, c in tents if c == i) for i in range(n)]
        return sorted(tents), sorted(trees), rows, cols
    return None


def make_puzzle(rng, n, tcount, max_tries=12000, forbidden=set()):
    for _ in range(max_tries):
        cand = gen_candidate(rng, n, tcount)
        if not cand:
            continue
        tents, trees, rows, cols = cand
        key = (n, tuple(trees), tuple(rows), tuple(cols))
        if key in forbidden:
            continue
        sols = solve_count(n, trees, rows, cols, 2)
        if len(sols) == 1 and sorted(sols[0]) == tents:
            return {"size": n, "trees": [[r, c] for r, c in trees],
                    "rows": rows, "cols": cols, "tents": [[r, c] for r, c in tents],
                    "par": tcount}
    raise RuntimeError("no unique candidate for n=%d t=%d" % (n, tcount))


def solution_grid(size, trees, tents):
    g = [[0] * size for _ in range(size)]
    for r, c in trees:
        g[r][c] = 1
    for r, c in tents:
        g[r][c] = 2
    return g


def main():
    rng = random.Random(SEED)
    chapter_defs = [
        ("THE KINDLING", "A small clearing. One tent per pine.", "first",
         [(4, 2)] * 4 + [(4, 3)] * 11),
        ("THE PINE ROW", "Five by five. Read the row counts.", "pair",
         [(4, 3)] * 4 + [(5, 3)] * 6 + [(5, 4)] * 5),
        ("THE LANTERN PATH", "Tents stand apart, even at corners.", "line",
         [(5, 3)] * 3 + [(5, 4)] * 12),
        ("THE RIVER BANK", "Six by six. Counts narrow the bank.", "diag",
         [(5, 4)] * 5 + [(6, 4)] * 6 + [(6, 5)] * 4),
        ("THE HIGH RIDGE", "A longer ridge. Fewer easy rows.", "ridge",
         [(6, 5)] * 8 + [(6, 6)] * 7),
        ("THE NIGHT CAMP", "Every pine paired. Every tent apart.", "crown",
         [(6, 6)] * 8 + [(7, 6)] * 4 + [(7, 7)] * 3),
    ]
    lens_defs = [
        ("first", "THE FIRST TENT", "FIRST", "CAMP NOTE 01",
         "Every pine has exactly one tent beside it.",
         "A tent must share a side, not a corner, with its pine. Read the tree first: if it has only one free neighbor, that neighbor is the tent."),
        ("pair", "THE ONLY NEIGHBOR", "PAIR", "CAMP NOTE 02",
         "A tent belongs to exactly one tree.",
         "Two pines may never share a tent. If a candidate cell touches two pines, no tent can stand there. Every tent you pitch must touch exactly one pine."),
        ("line", "THE ROW COUNT", "LINE", "CAMP NOTE 03",
         "The numbers count tents, never empty ground.",
         "Each row and column number is the exact number of tents in that line. Trees, fern markers and empty cells do not count. Once a line has its tents, every other open cell is safe to mark."),
        ("diag", "THE DIAGONAL RULE", "DIAG", "CAMP NOTE 04",
         "No two tents may touch, even diagonally.",
         "Leave at least one cell of breathing room between tents. A tent rules out all eight surrounding cells. Marking safe ground with a fern marker is free of guilt and can be undone like any tap."),
        ("ridge", "THE HIGH RIDGE", "RIDGE", "CAMP NOTE 05",
         "Cross out the impossible ground before placing.",
         "On a larger grid, start with lines that are full or empty. A count of zero clears a whole row or column. A count matching the remaining open cells fills them all."),
        ("return", "THE RETURN TRAIL", "RETURN", "CAMP NOTE 06",
         "If a pine has one free side, that side is a tent.",
         "When neighboring cells are ruled out, a pine can be left with a single possible tent spot. Pitch it there and the new tent clears its whole neighborhood. Repeat until the clearing closes."),
        ("evening", "THE EVENING FIRE", "EVENING", "CAMP NOTE 07",
         "Settle the tightest line first.",
         "Counts near the edge and rows almost full give the strongest starts. Trees that stand at a corner have only two possible neighbors, so they resolve quickly. Save the loose center for later."),
        ("crown", "THE NIGHT CAMP", "CROWN", "CAMP NOTE 08",
         "Every pine paired, every tent apart, every count settled.",
         "The final clearing combines all four rules. If two tents would touch, lift the newer one with UNDO and try the other side of its pine. Every camp has one answer."),
    ]
    chapters = [{"id": i, "name": a, "subtitle": b, "lens": c, "count": 15}
                for i, (a, b, c, _) in enumerate(chapter_defs)]
    levels = []
    seen = set()
    for ci, (name, subtitle, lens, specs) in enumerate(chapter_defs):
        for slot, (n, tcount) in enumerate(specs, 1):
            pz = make_puzzle(rng, n, tcount, forbidden=seen)
            key = (pz["size"], tuple(map(tuple, pz["trees"])), tuple(pz["rows"]), tuple(pz["cols"]))
            seen.add(key)
            note_lens = lens
            if ci == 0 and slot == 7:
                note_lens = "return"
            elif ci == 0 and slot == 14:
                note_lens = "evening"
            lv = {"id": len(levels), "chapter": ci, "slot": slot, "lens": note_lens,
                  "size": pz["size"], "trees": pz["trees"], "rows": pz["rows"],
                  "cols": pz["cols"], "solution": solution_grid(pz["size"], pz["trees"], pz["tents"]),
                  "par": pz["par"], "budget": pz["par"] + 8}
            levels.append(lv)
            print("camp %02d ch%d slot%02d %dx%d tents=%d" % (lv["id"] + 1, ci + 1, slot, n, n, tcount), flush=True)
    daily = []
    d0 = date(2024, 1, 1)
    for k in range(366):
        d = d0 + timedelta(days=k)
        key = d.strftime("%m-%d")
        spec = [(4, 3), (5, 4), (6, 5)][k % 3]
        pz = make_puzzle(rng, spec[0], spec[1], forbidden=seen)
        keyt = (pz["size"], tuple(map(tuple, pz["trees"])), tuple(pz["rows"]), tuple(pz["cols"]))
        seen.add(keyt)
        daily.append({"key": key, "date": "2026-" + key, "size": pz["size"], "trees": pz["trees"],
                      "rows": pz["rows"], "cols": pz["cols"],
                      "solution": solution_grid(pz["size"], pz["trees"], pz["tents"]),
                      "par": pz["par"], "budget": pz["par"] + 8})
        if (k + 1) % 50 == 0:
            print("daily", k + 1, flush=True)
    data = {
        "meta": {"title": "Compile Errors: The Night Camp", "seed": SEED,
                 "campaign": len(levels), "daily": len(daily),
                 "uniqueness": "row-mask DFS capped at two solutions"},
        "lenses": [{"id": a, "name": b, "tag": c, "lab": d, "note": e, "body": f}
                   for a, b, c, d, e, f in lens_defs],
        "chapters": chapters,
        "levels": levels,
        "daily": daily,
    }
    with open(OUT, "w", encoding="utf-8") as fh:
        json.dump(data, fh, separators=(",", ":"), ensure_ascii=True)
    print("WROTE", OUT, len(levels), "campaign", len(daily), "daily")


if __name__ == "__main__":
    main()