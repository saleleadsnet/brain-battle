#!/usr/bin/env python3
"""Independent reference implementation used to produce shared test vectors.

Written separately from the Dart code (GDD §4, §5) so the vectors cross-check
it; the Phase 3 TypeScript backend must reproduce the same files.

Run from the repository root:
    python3 -I shared-test-vectors/generate_vectors.py
"""
import datetime
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
M = 0xFFFFFFFF


def fnv1a32(s):
    h = 0x811C9DC5
    for b in s.encode("utf-8"):
        h ^= b
        h = (h * 0x01000193) & M
    return h


def mulberry32(seed):
    state = seed & M
    while True:
        state = (state + 0x6D2B79F5) & M
        t = state
        t = ((t ^ (t >> 15)) * (t | 1)) & M
        t = (((t + (((t ^ (t >> 7)) * (t | 61)) & M)) & M) ^ t) & M
        yield (t ^ (t >> 14)) & M


def shuffle(items, seed):
    out = list(items)
    rng = mulberry32(seed)
    for i in range(len(out) - 1, 0, -1):
        j = next(rng) % (i + 1)
        out[i], out[j] = out[j], out[i]
    return out


def score(c_num, c_den, t, limit, par, timed_out=False):
    if timed_out or c_num == 0:
        return 0, 0
    base = (100 * c_num) // c_den
    span = limit - par
    slack = min(max(limit - t, 0), span)
    speed = (100 * c_num * slack) // (c_den * span)
    return base, speed


EPOCH = datetime.date(2027, 1, 1)
ORDER = ["memory", "number_logic", "odd_one_out", "logic", "reaction"]


def band(date):
    wd = date.isoweekday()  # 1 = Monday
    if wd in (1, 2):
        return {1, 2}
    if wd in (3, 4):
        return {2}
    return {2, 3}


GROUP_SIZES = [2, 2, 3]
GROUP_DIFFICULTY = [1, 2, 3]


def group_of(iso_weekday):
    return 0 if iso_weekday in (1, 2) else (1 if iso_weekday in (3, 4) else 2)


def weekday_of_day_index(d):
    return (d + 4) % 7 + 1  # day 0 = 2027-01-01, a Friday


def group_ordinal(d):
    week, r = d // 7, d % 7  # Python floors, like the Dart code
    g = group_of(weekday_of_day_index(d))
    return week * GROUP_SIZES[g] + sum(1 for j in range(r) if group_of(weekday_of_day_index(j)) == g)


def select(bank, date):
    d = (date - EPOCH).days
    g = group_of(date.isoweekday())
    ordinal = group_ordinal(d)
    ids = []
    for cat in ORDER:
        pool = sorted(
            (p for p in bank["puzzles"]
             if p["category"] == cat and p["pool"] == "daily" and p["status"] == "approved"),
            key=lambda p: p["id"],
        )
        seed = fnv1a32("bb-v1|%s|%s" % (bank["bankVersion"], cat))
        shuffled = shuffle(pool, seed)
        exact = [p for p in shuffled if p["difficulty"] == GROUP_DIFFICULTY[g]]
        in_band = [p for p in shuffled if p["difficulty"] in band(date)]
        candidates = exact or in_band or shuffled
        ids.append(candidates[ordinal % len(candidates)]["id"])
    return ids


def main():
    hashing = {
        "fnv1a32": [{"input": s, "hash": fnv1a32(s)} for s in
                    ["", "a", "foobar", "bb-v1|2026.12.0|memory", "Brain Battle ✓"]],
        "mulberry32": [{"seed": s, "first5": [v for _, v in zip(range(5), mulberry32(s))]}
                       for s in [0, 1, 42, 0xDEADBEEF]],
        "shuffle": [{"seed": s, "input": list(range(10)), "output": shuffle(range(10), s)}
                    for s in [1, 2024, 0x811C9DC5]],
    }
    cases = [
        # (cNum, cDen, t, limit, par, timedOut)
        (1, 1, 17500, 45000, 10000, False),  # GDD worked example → 178
        (1, 1, 10000, 45000, 10000, False),
        (1, 1, 3000, 45000, 10000, False),
        (1, 1, 45000, 45000, 10000, False),
        (1, 1, 50000, 45000, 10000, False),
        (0, 1, 5000, 45000, 10000, False),
        (1, 1, 5000, 30000, 6000, True),
        (3, 5, 12000, 30000, 8000, False),
        (2, 3, 9000, 30000, 8000, False),
        (4, 5, 312, 800, 250, False),
        (5, 5, 250, 800, 250, False),
        (1, 5, 799, 800, 250, False),
        (1, 1, 59999, 60000, 15000, False),
    ]
    scoring = [
        {"cNum": a, "cDen": b, "timeMs": t, "limitMs": l, "parMs": p, "timedOut": to,
         "base": score(a, b, t, l, p, to)[0], "speed": score(a, b, t, l, p, to)[1]}
        for a, b, t, l, p, to in cases
    ]
    with open(os.path.join(ROOT, "app/assets/puzzles/bank_v1.json")) as f:
        bank = json.load(f)
    dates = ["2026-12-19", "2026-12-31", "2027-01-01", "2027-01-02", "2027-03-14",
             "2027-03-28", "2027-04-04", "2027-06-15", "2027-12-31", "2028-02-29"]
    selection = {
        "bankVersion": bank["bankVersion"],
        "cases": [{"dateKey": k, "puzzleIds": select(bank, datetime.date.fromisoformat(k))}
                  for k in dates],
    }
    for name, data in [("hashing_v1.json", hashing), ("scoring_v1.json", {"scoringVersion": 1, "cases": scoring}),
                       ("daily_selection_v1.json", selection)]:
        with open(os.path.join(ROOT, "shared-test-vectors", name), "w") as f:
            json.dump(data, f, indent=2, ensure_ascii=False)
            f.write("\n")
    print("ok")


if __name__ == "__main__":
    main()
