"""Writes competitive_pool.test.json: a tiny, PUBLIC pool for emulators and the
dev project. Never use it in production: its answers are in this repository."""
import json, pathlib

def rec(i, cat, prefix, d, prompt, content, fmt, options, accepted, limit, par):
    return {"id": f"{prefix}-{i:06d}", "category": cat, "pool": "competitive", "difficulty": d,
            "locale": "en", "status": "approved", "prompt": prompt, "content": content,
            "answerFormat": fmt, "options": options, "accepted": accepted,
            "explanation": "Test puzzle.", "timeLimitMs": limit, "parMs": par, "rev": 1}

out = []
n = 0
for d in (1, 2, 3):
    for k in (0, 1):
        n += 1
        if k == 0:
            targets = [0, 3 + d, 8][:3]
            out.append(rec(n, "memory", "tstmem", d, "Remember where the stars are, then tap those 3 tiles.",
                {"type": "memory_grid", "rows": 3, "cols": 3, "targets": targets, "symbol": "star", "displayMs": 2000 + 100 * d},
                "multi_select", [], [str(t) for t in targets], 30000, 8000))
        else:
            items = ["star", "circle", "heart", "moon"][-1 - d:] + ["plus", "square"]
            out.append(rec(n, "memory", "tstmem", d, "Watch the symbols. Which one was 2nd?",
                {"type": "memory_sequence", "items": items, "itemMs": 900, "askPosition": 2},
                "mcq", [items[1], "hexagon", "diamond", "arrow"], [items[1]], 30000, 8000))
        a = 100 * d + 10 * k
        out.append(rec(n, "number_logic", "tstnum", d, f"{a}, {a + 7}, {a + 14}, ?", {"type": "sequence"},
            "mcq", [str(a + 20), str(a + 21), str(a + 22), str(a + 28)], [str(a + 21)], 45000, 10000))
        odd = d + k
        cells = [{"shape": "arrow", "rotation": 90 * d if c == odd else 0, "fill": "solid", "count": 1 + k} for c in range(9)]
        out.append(rec(n, "odd_one_out", "tstodd", d, "Which tile is different from all the others?",
            {"type": "odd_one_out", "size": 3, "cells": cells}, "single_tap", [], [str(odd)], 30000, 6000))
        out.append(rec(n, "logic", "tstlog", d, f"Test question {n}: which word is a colour?", {"type": "text"},
            "mcq", ["Table", "Blue", "Seven"], ["Blue"], 60000, 15000))
        out.append(rec(n, "reaction", "tstrea", d, "Tap as soon as the star appears. Don't tap early!",
            {"type": "reaction", "trials": 5, "delaysMs": [1000 + 50 * d + 10 * k] * 5, "target": "star"},
            "reaction", [], [], 800, 250))
path = pathlib.Path(__file__).with_name("competitive_pool.test.json")
path.write_text(json.dumps({"bankVersion": "test-1", "puzzles": out}, indent=1) + "\n")
print(len(out), "test puzzles")
