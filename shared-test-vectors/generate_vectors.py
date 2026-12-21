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


# --- Offline friend challenges (GDD §8.1) ---------------------------------
CROCKFORD = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"


def crc4(data36):
    """CRC-4, polynomial x^4 + x + 1, init 0, MSB first over 36 bits."""
    reg = 0
    for i in range(35, -1, -1):
        bit = (data36 >> i) & 1
        top = (reg >> 3) & 1
        reg = (reg << 1) & 0xF
        if top ^ bit:
            reg ^= 0x3
    return reg


def encode_code(version, major, seed):
    data = (version << 32) | (major << 22) | seed
    payload = (data << 4) | crc4(data)
    return "".join(CROCKFORD[(payload >> (35 - 5 * i)) & 31] for i in range(8))


def gf32_mul(a, b):
    """GF(32) multiplication, primitive polynomial x^5 + x^2 + 1."""
    r = 0
    while b:
        if b & 1:
            r ^= a
        b >>= 1
        a <<= 1
        if a & 0x20:
            a ^= 0x25
    return r


def gf32_pow(n):
    r = 1
    for _ in range(n % 31):
        r = gf32_mul(r, 2)
    return r


def gf32_syndrome(chars):
    s = 0
    for i, c in enumerate(chars):
        s ^= gf32_mul(gf32_pow(i + 1), c)
    return s


def encode_code_v2(major, seed):
    data = (2 << 31) | (major << 21) | seed
    chars = [(data >> (5 * i)) & 31 for i in range(6, -1, -1)]
    check = gf32_mul(gf32_syndrome(chars), gf32_pow(31 - 8))
    return "".join(CROCKFORD[c] for c in chars + [check])


def decode_code(text):
    """Returns (version, major, seed) or an error name, like the Dart parser."""
    s = text.upper()
    for ch in " -_\t\n":
        s = s.replace(ch, "")
    if not s:
        return "empty"
    if len(s) == 10 and s.startswith("BB"):
        s = s[2:]
    if len(s) != 8:
        return "wrongLength"
    digits = []
    for ch in s:
        ch = {"I": "1", "L": "1", "O": "0"}.get(ch, ch)
        if ch not in CROCKFORD:
            return "invalidCharacter"
        digits.append(CROCKFORD.index(ch))
    v = 0
    for d in digits:
        v = v * 32 + d
    version = v >> 36
    if version == 2:
        if gf32_syndrome(digits) != 0:
            return "checksum"
        data = v >> 5
        return (2, (data >> 21) & 0x3FF, data & 0x1FFFFF)
    if version == 1:
        data, check = v >> 4, v & 0xF
        if crc4(data) != check:
            return "checksum"
        return (1, (data >> 22) & 0x3FF, data & 0x3FFFFF)
    return "unsupportedVersion"


def canonical(version, major, seed):
    return encode_code(version, major, seed) if version == 1 else encode_code_v2(major, seed)


def is_typo_safe(code):
    """No single substitution or adjacent swap is a valid code of any version."""
    for i in range(8):
        for ch in CROCKFORD:
            if ch != code[i] and not isinstance(decode_code(code[:i] + ch + code[i + 1:]), str):
                return False
        if i < 7 and code[i] != code[i + 1]:
            swapped = code[:i] + code[i + 1] + code[i] + code[i + 2:]
            if not isinstance(decode_code(swapped), str):
                return False
    return True


def select_challenge(practice, major, seed, version=1):
    rng = mulberry32(fnv1a32("bb-ch-v%d|%d|%d" % (version, major, seed)))
    ids = []
    for cat in ORDER:
        pool = sorted(
            (p for p in practice["puzzles"]
             if p["category"] == cat and p["pool"] == "practice" and p["status"] == "approved"
             and p.get("sinceMajor", 1) <= major),
            key=lambda p: p["id"],
        )
        ids.append(pool[next(rng) % len(pool)]["id"])
    return ids


def challenge_vectors():
    with open(os.path.join(ROOT, "app/assets/puzzles/practice_v1.json")) as f:
        practice = json.load(f)
    triples = [(1, 1, 0), (1, 1, 1), (1, 1, 123456), (1, 1, 0x3FFFFF), (1, 1, 2097152),
               (1, 2, 42), (1, 1023, 0x3FFFFF), (1, 7, 987654)]
    codes = []
    for version, major, seed in triples:
        c = encode_code(version, major, seed)
        codes.append({"version": version, "bankMajor": major, "seed": seed,
                      "checksum": crc4((version << 32) | (major << 22) | seed),
                      "code": c, "display": "BB-%s-%s" % (c[:4], c[4:])})
    good = codes[2]["code"]
    flipped = good[:3] + CROCKFORD[(CROCKFORD.index(good[3]) + 1) % 32] + good[4:]
    v3 = encode_code(3, 1, 5)  # a CRC-valid layout with an unknown version
    parse_inputs = [
        "BB-%s-%s" % (good[:4], good[4:]), good.lower(), " bb %s %s " % (good[:4], good[4:]),
        good.replace("1", "I").replace("0", "O"), "", "BB-1234", good + "0",
        good[:7] + "U", flipped, v3,
    ]
    parse = []
    for text in parse_inputs:
        r = decode_code(text)
        if isinstance(r, str):
            parse.append({"input": text, "error": r})
        else:
            parse.append({"input": text, "version": r[0], "bankMajor": r[1], "seed": r[2],
                          "code": canonical(*r)})
    selection = [{"code": c["code"], "puzzleIds": select_challenge(practice, 1, c["seed"])}
                 for c in codes if c["bankMajor"] == 1]
    return {
        "formatVersion": 1,
        "practiceBankVersion": practice["bankVersion"],
        "practiceMajorVersion": practice.get("majorVersion", 1),
        "codes": codes,
        "parse": parse,
        "selection": selection,
    }


def challenge_vectors_v2():
    with open(os.path.join(ROOT, "app/assets/puzzles/practice_v1.json")) as f:
        practice = json.load(f)
    pairs = [(1, 0), (1, 1), (1, 123456), (1, 0x1FFFFF), (1, 1048576), (2, 42), (1023, 0x1FFFFF),
             (7, 987654), (1, 31337), (1, 777777)]
    codes = []
    for major, seed in pairs:
        c = encode_code_v2(major, seed)
        codes.append({"version": 2, "bankMajor": major, "seed": seed, "check": CROCKFORD.index(c[7]),
                      "code": c, "display": "BB-%s-%s" % (c[:4], c[4:]),
                      "typoSafe": is_typo_safe(c)})
    # The generator: Mulberry32(seed 20261219) draws 21-bit seeds; unsafe ones are skipped.
    rng = mulberry32(20261219)
    generated = []
    skipped = 0
    while len(generated) < 20:
        seed = next(rng) & 0x1FFFFF
        c = encode_code_v2(1, seed)
        if is_typo_safe(c):
            generated.append(c)
        else:
            skipped += 1
    good = codes[2]["code"]
    sub = good[:3] + CROCKFORD[(CROCKFORD.index(good[3]) + 1) % 32] + good[4:]
    swap = good[:2] + good[3] + good[2] + good[4:]
    legacy = encode_code(1, 1, 123456)
    parse_inputs = [
        "BB-%s-%s" % (good[:4], good[4:]), good.lower(), " bb %s %s " % (good[:4], good[4:]),
        good.replace("1", "I").replace("0", "O"), "bb_%s_%s" % (good[:4], good[4:]),
        legacy, "BB-%s-%s" % (legacy[:4], legacy[4:]),
        "", "BB-1234", good[:7], good + "0", good[:7] + "U", good[:7] + "*", sub, swap,
        encode_code(3, 1, 5), encode_code(0, 1, 5),
    ]
    parse = []
    for text in parse_inputs:
        r = decode_code(text)
        if isinstance(r, str):
            parse.append({"input": text, "error": r})
        else:
            parse.append({"input": text, "version": r[0], "bankMajor": r[1], "seed": r[2],
                          "code": canonical(*r)})
    selection = [{"code": c["code"], "puzzleIds": select_challenge(practice, 1, c["seed"], 2)}
                 for c in codes if c["bankMajor"] == 1]
    selection.append({"code": legacy, "puzzleIds": select_challenge(practice, 1, 123456, 1)})
    return {
        "formatVersion": 2,
        "check": "sum over i=0..7 of alpha^(i+1) * c_i == 0 in GF(32), alpha=2, poly x^5+x^2+1",
        "practiceBankVersion": practice["bankVersion"],
        "practiceMajorVersion": practice.get("majorVersion", 1),
        "codes": codes,
        "generator": {"prngSeed": 20261219, "bankMajor": 1, "codes": generated,
                      "skippedUnsafe": skipped},
        "parse": parse,
        "selection": selection,
    }


def grade(p, answer):
    """(cNum, cDen, reaction median or None), written from GDD §2/§5."""
    fmt = p["answerFormat"]
    if fmt == "mcq":
        return int(answer["option"] in p["accepted"]), 1, None
    if fmt == "single_tap":
        return int(str(answer["cell"]) == p["accepted"][0]), 1, None
    if fmt == "multi_select":
        targets = set(p["content"]["targets"])
        right = len(targets & set(answer["cells"]))
        return max(0, right - (len(answer["cells"]) - right)), len(targets), None
    valid = sorted(t for t in answer["trialsMs"] if t is not None and 100 <= t <= 1000)
    n = len(valid)
    median = 800 if n == 0 else valid[n // 2] if n % 2 else (valid[n // 2 - 1] + valid[n // 2]) // 2
    return n, p["content"]["trials"], median


def grading_vectors(bank):
    """Real puzzles from the bundled bank with right, wrong and partial answers."""
    cases = []
    by_id = {p["id"]: p for p in bank["puzzles"]}

    def add(pid, answer, time_ms):
        p = by_id[pid]
        c_num, c_den, median = grade(p, answer)
        t = median if median is not None else min(time_ms, p["timeLimitMs"])
        base, speed = score(c_num, c_den, t, p["timeLimitMs"], p["parMs"])
        cases.append({"puzzleId": pid, "answer": answer, "answerTimeMs": time_ms,
                      "expected": {"cNum": c_num, "cDen": c_den, "timeMs": t, "base": base, "speed": speed}})

    times = [900, 7000, 12345, 29000]
    for i, p in enumerate(bank["puzzles"]):
        if i % 4 != 0:
            continue
        t = times[(i // 4) % 4]
        if p["answerFormat"] == "mcq":
            for o in p["options"][:2] + p["accepted"]:
                add(p["id"], {"kind": "choice", "option": o}, t)
        elif p["answerFormat"] == "single_tap":
            add(p["id"], {"kind": "tap", "cell": int(p["accepted"][0])}, t)
            add(p["id"], {"kind": "tap", "cell": (int(p["accepted"][0]) + 1) % 9}, t)
        elif p["answerFormat"] == "multi_select":
            targets = p["content"]["targets"]
            other = [c for c in range(9) if c not in targets]
            add(p["id"], {"kind": "multi", "cells": targets}, t)
            add(p["id"], {"kind": "multi", "cells": sorted(targets[:-1] + other[:1])}, t)
            add(p["id"], {"kind": "multi", "cells": targets[:1]}, t)
            add(p["id"], {"kind": "multi", "cells": other[:2]}, t)
    rea = "rea-000001"
    for trials in ([250, 260, 270, 280, 290], [99, 100, 1000, 1001, None], [None] * 5,
                   [300, 310, None, 330, 340], [120, None, None, None, None], [90, 80, 70, 60, 50]):
        add(rea, {"kind": "reaction", "trialsMs": trials}, 0)
    return {"scoringVersion": 1, "cases": cases}


def day_vectors():
    """ISO weeks from Python's own calendar, around every year change."""
    days = []
    for y in range(2026, 2034):
        days += [datetime.date(y, 12, 27) + datetime.timedelta(days=i) for i in range(12)]
    days.append(datetime.date(2028, 2, 29))
    return {"cases": [{"dateKey": d.isoformat(), "weekday": d.isoweekday(),
                       "isoWeek": f"{d.isocalendar()[0]}-W{d.isocalendar()[1]:02d}"} for d in days]}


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
                       ("daily_selection_v1.json", selection),
                       ("grading_v1.json", grading_vectors(bank)),
                       ("days_v1.json", day_vectors()),
                       ("challenge_codes_v1.json", challenge_vectors()),
                       ("challenge_codes_v2.json", challenge_vectors_v2())]:
        with open(os.path.join(ROOT, "shared-test-vectors", name), "w") as f:
            json.dump(data, f, indent=2, ensure_ascii=False)
            f.write("\n")
    print("ok")


if __name__ == "__main__":
    main()
