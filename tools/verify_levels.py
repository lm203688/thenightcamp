#!/usr/bin/env python3
"""Independent verifier for Compile Errors: The Night Camp.

Does not import the generator. Re-implements every rule from the GDD and
re-checks all 90 campaign camps and 366 daily camps for structure, row/column
counts, no-touching tents, tree/tent pairing and uniqueness (exhaustive search
over row combinations with an explicit tent placement enumeration).
"""
import itertools
import json
import sys
from collections import Counter

DATA = "data/levels.json"


def comps_no_adj(n, k, forbidden):
    out = []
    for comb in itertools.combinations(range(n), k):
        if any(b - a == 1 for a, b in zip(comb, comb[1:])):
            continue
        if any(p in forbidden for p in comb):
            continue
        out.append(frozenset(comb))
    return out


def solve_all(size, trees, rows, cols, limit=2):
    n = size
    treeset = {(r, c) for r, c in trees}
    rowsets = []
    for r in range(n):
        forb = {c for rr, c in trees if rr == r}
        rowsets.append(comps_no_adj(n, rows[r], forb))
    results = []

    def rec(r, prev, cols_left, chosen):
        if len(results) >= limit:
            return
        if r == n:
            if any(cols_left):
                return
            tents = set()
            for rr in range(n):
                for c in chosen[rr]:
                    tents.add((rr, c))
            for a, b in itertools.combinations(tents, 2):
                if abs(a[0] - b[0]) <= 1 and abs(a[1] - b[1]) <= 1:
                    return
            for tr in treeset:
                cnt = sum((tr[0] + dr, tr[1] + dc) in tents
                          for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                if cnt != 1:
                    return
            for t in tents:
                cnt = sum((t[0] + dr, t[1] + dc) in treeset
                          for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                if cnt != 1:
                    return
            results.append(frozenset(tents))
            return
        for rs in rowsets[r]:
            if prev is not None:
                bad = False
                for c in prev:
                    if c in rs or c - 1 in rs or c + 1 in rs:
                        bad = True
                        break
                if bad:
                    continue
            if any(cols_left[c] <= 0 for c in rs):
                continue
            nxt = list(cols_left)
            for c in rs:
                nxt[c] -= 1
            chosen.append(rs)
            rec(r + 1, rs, nxt, chosen)
            chosen.pop()
            if len(results) >= limit:
                return

    rec(0, None, list(cols), [])
    return results


def validate(item, label, errors, stats):
    n = item["size"]
    trees = [tuple(x) for x in item["trees"]]
    rows, cols = item["rows"], item["cols"]
    sol = item["solution"]
    if len(trees) != len(set(trees)):
        errors.append(label + " duplicate trees")
    if len(sol) != n or any(len(r) != n for r in sol):
        errors.append(label + " bad solution shape")
        return
    tents = set()
    for r in range(n):
        for c in range(n):
            v = sol[r][c]
            if (r, c) in trees:
                if v != 1:
                    errors.append(label + " tree mismatch")
            elif v == 2:
                tents.add((r, c))
            elif v != 0:
                errors.append(label + " stray value")
    if len(tents) != item["par"]:
        errors.append(label + " par != tent count")
    if item["budget"] != item["par"] + 8:
        errors.append(label + " budget mismatch")
    if [sum(1 for r, c in tents if r == i) for i in range(n)] != rows:
        errors.append(label + " row clue mismatch")
    if [sum(1 for r, c in tents if c == i) for i in range(n)] != cols:
        errors.append(label + " col clue mismatch")
    if sum(rows) != len(tents) or sum(cols) != len(tents):
        errors.append(label + " clue sums")
    for a, b in itertools.combinations(tents, 2):
        if abs(a[0] - b[0]) <= 1 and abs(a[1] - b[1]) <= 1:
            errors.append(label + " touching tents")
    ts = set(trees)
    for tr in ts:
        cnt = sum((tr[0] + dr, tr[1] + dc) in tents for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if cnt != 1:
            errors.append(label + " tree pairing %s" % (tr,))
    for t in tents:
        cnt = sum((t[0] + dr, t[1] + dc) in ts for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if cnt != 1:
            errors.append(label + " tent pairing %s" % (t,))
    sols = solve_all(n, trees, rows, cols, 2)
    if len(sols) != 1:
        errors.append(label + " not unique: %d solutions" % len(sols))
    elif sols[0] != tents:
        errors.append(label + " solver answer differs")
    stats["par_hist"][item["par"]] += 1
    stats["sizes"][n] += 1
    stats["max_solutions"] = max(stats["max_solutions"], len(sols))


def main():
    data = json.load(open(DATA, encoding="utf-8"))
    errors = []
    stats = {"par_hist": Counter(), "sizes": Counter(), "max_solutions": 0}
    if len(data["levels"]) != 90:
        errors.append("campaign count")
    if len(data["daily"]) != 366:
        errors.append("daily count")
    ids = [lv["id"] for lv in data["levels"]]
    if ids != list(range(90)):
        errors.append("bad ids")
    chap = data["chapters"]
    if len(chap) != 6 or sum(c["count"] for c in chap) != 90:
        errors.append("chapter totals")
    for ci, c in enumerate(chap):
        if sum(1 for lv in data["levels"] if lv["chapter"] == ci) != c["count"]:
            errors.append("chapter count %d" % ci)
    seen = set()
    for lv in data["levels"]:
        label = "camp %s" % lv["id"]
        validate(lv, label, errors, stats)
        key = (lv["size"], tuple(map(tuple, lv["trees"])), tuple(lv["rows"]), tuple(lv["cols"]))
        if key in seen:
            errors.append(label + " duplicate board")
        seen.add(key)
    keys = []
    for dv in data["daily"]:
        label = "daily " + dv["key"]
        validate(dv, label, errors, stats)
        keys.append(dv["key"])
        key = (dv["size"], tuple(map(tuple, dv["trees"])), tuple(dv["rows"]), tuple(dv["cols"]))
        if key in seen:
            errors.append(label + " duplicate board")
        seen.add(key)
    if len(set(keys)) != 366 or "02-29" not in keys:
        errors.append("daily keys coverage")
    filed = {c["lens"] for c in chap}
    filed |= {data["levels"][6]["lens"], data["levels"][13]["lens"]}
    lens_ids = {l["id"] for l in data["lenses"]}
    if filed != lens_ids:
        errors.append("note reachability %s vs %s" % (sorted(filed), sorted(lens_ids)))
    if errors:
        print("VERIFY FAIL")
        for e in errors[:30]:
            print(" -", e)
        sys.exit(1)
    print("VERIFY PASS: 90 campaign + 366 daily, unique solutions; par histogram", dict(sorted(stats["par_hist"].items())), "sizes", dict(sorted(stats["sizes"].items())))


if __name__ == "__main__":
    main()