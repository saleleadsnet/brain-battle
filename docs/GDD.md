# Brain Battle – Game Design Document (GDD)

Status: Phase 0 draft for review · Last updated: 2026-12-19

## 1. Core loops

```
Daily loop (1×/day, 3–5 min)
  Home ─▶ Daily 5 (5 puzzles) ─▶ Results ─▶ Share / Friend challenge ─▶ "Come back in 07:42:10"
                                     │
Meta loop (days/weeks)               ▼
  Streak +1 ─▶ Achievements ─▶ Brain Score / Level ─▶ Leaderboard rank (Phase 3)

Practice loop (any time, unlimited)
  Practice ─▶ pick category ─▶ puzzle ─▶ feedback ─▶ next (optional rewarded hint/retry in Phase 4)
```

The daily loop is the product. Everything else exists to bring players back to it or to make it social.

## 2. Puzzle categories

All categories share: a **time limit** `L`, a **par time** `P` (finish at or under par for full speed bonus), a correctness value `c` in [0, 1], and an explanation shown after answering. No visual element relies on colour alone; every shape also differs by form, count, rotation or pattern.

| Category | Format | Example | Answer format | Typical L / P |
|---|---|---|---|---|
| **Memory** | Show N items (grid of symbols / sequence) for D seconds, then hide and ask | "Tap the 5 tiles that held stars" / "Which symbol was 3rd?" | multi-select or MCQ; partial credit `c = correct/N` (wrong taps subtract, floor 0) | L 30 s / P 8 s (answer phase only; display time is fixed and not scored) |
| **Number Logic** | Sequences, missing operators, quick arithmetic chains | "2, 6, 12, 20, ?" | MCQ (4) or numeric keypad; `c ∈ {0,1}` | L 45 s / P 10 s |
| **Visual Odd-One-Out** | 3×3 or 4×4 grid of vector shapes; one differs by rotation, count, symmetry or pattern | "Which shape is different?" | single tap; `c ∈ {0,1}` | L 30 s / P 6 s |
| **Logical Reasoning** | Short text logic: syllogisms, ordering, "who sits where", odd word out | "All blims are plons. Some plons are red…" | MCQ (3–4); `c ∈ {0,1}` | L 60 s / P 15 s |
| **Reaction/Speed** | 5 trials: tap when the target appears / tap the matching symbol; random delays 1.0–3.0 s | "Tap as soon as the circle turns into a star" | `c = valid trials / 5` (false start or > 1000 ms = invalid) | speed from median valid reaction: P 250 ms / L 800 ms |

### Content strategy (no runtime AI)
- **Logical Reasoning**: hand-authored and reviewed text items.
- **Number Logic, Visual Odd-One-Out**: produced by small deterministic template generators run **at authoring time**, exported to JSON, then human-reviewed. The app ships only the reviewed JSON.
- **Memory, Reaction/Speed**: stored as parameter sets (grid size, item count, display time, seed, delays) in the same JSON; the app renders them deterministically from those parameters.
- Visual shapes are drawn from a vector spec (shape type, rotation, fill pattern, count) with `CustomPainter`; no image assets needed, which keeps the app small and avoids broken assets.

### Bank size targets
- Daily pool: ≥ 120 per category at launch (≈ 4 months without repeats), growing to 365 via remote content (Phase 3+).
- **Status 2026-12-21:** 150 Daily puzzles available (30 per category) of the 600 launch target. **450 (90 per category) must be added before final release.** The Practice target is met (300).
- Practice pool: ≥ 60 per category, separate from the daily pool so practice never leaks upcoming daily puzzles.
- Competitive (server-only) pool, Phase 3: see ARCHITECTURE.md §5.3.

### Difficulty
Difficulty 1 (easy) – 3 (hard). Daily target by UTC weekday: Mon/Tue = 1–2, Wed/Thu = 2, Fri/Sat/Sun = 2–3. Every puzzle in a given daily set is the same for every player.

## 3. Puzzle data model (v1)

```json
{
  "schemaVersion": 1,
  "bankVersion": "2027.01.0",
  "puzzles": [{
    "id": "num-000123",
    "category": "number_logic",
    "pool": "daily",
    "difficulty": 2,
    "locale": "en",
    "status": "approved",
    "prompt": "2, 6, 12, 20, ?",
    "content": { "type": "sequence" },
    "answerFormat": "mcq",
    "options": ["28", "30", "32", "36"],
    "accepted": ["30"],
    "explanation": "Differences grow by 2: +4, +6, +8, +10.",
    "timeLimitMs": 45000,
    "parMs": 10000,
    "rev": 1
  }]
}
```

Rules: `id` is stable forever (never reused); edits bump `rev`; `status ∈ {draft, approved, retired}`; only `approved` ships. `category ∈ {memory, number_logic, odd_one_out, logic, reaction}`. `pool ∈ {daily, practice}`.

**Validator (build-time script + unit test)** fails the build on: duplicate IDs, missing/empty `accepted`, `accepted` not in `options` for MCQ, more than one correct option, unknown category/format, `parMs ≥ timeLimitMs`, missing explanation, odd-one-out grids with zero or more than one odd item (computed from the spec), memory sets whose target count exceeds grid size, and text over length limits (readability on small screens).

## 4. Daily 5 selection (deterministic)

- **Day key:** `dateKey = YYYY-MM-DD` in **UTC**. Day index `d = days since 2027-01-01 UTC`.
- For each category, the daily pool is ordered by a fixed deterministic shuffle (seed = FNV-1a-32 of `"bb-v1|" + bankVersion + "|" + category`), and the puzzle is `pool[d mod pool.length]` filtered to the weekday's difficulty band (falls back to any difficulty if the band is empty).
- *Amended in the Phase 1 final review (DECISIONS.md D-28):* filtering by band and then indexing by `d` made the same puzzle appear on consecutive days, which breaks the "no repeats" goal below. Each weekday group now walks its own list: Mon/Tue use the difficulty-1 puzzles, Wed/Thu difficulty 2, Fri/Sat/Sun difficulty 3 (each inside the GDD band; falls back to the band, then the whole pool, if that list is empty). The puzzle is `list[groupOrdinal mod list.length]`, where `groupOrdinal` counts that group's days since the epoch.
- This gives no repeats until a pool is exhausted, identical sets for everyone on the same bank version, and is reproducible in both Dart and TypeScript. Shared test vectors (date → 5 IDs) are checked in both codebases.
- **Phase 3:** the server publishes `dailyChallenges/{dateKey}`, which takes precedence online. Offline players fall back to the local algorithm; their result is "local" (counts for streaks, not leaderboards).

## 5. Scoring (deterministic, integer math)

Per puzzle (all values integers, time in ms, `c = cNum / cDen`):

```
if timed out or skipped:          base = 0, speed = 0
base  = floor(100 * cNum / cDen)
span  = L - P
slack = clamp(L - t, 0, span)            // t = answer time in ms
speed = floor(100 * cNum * slack / (cDen * span))
puzzleScore = base + speed               // 0..200
```

Reaction/Speed uses `t = median valid reaction time`, `P = 250`, `L = 800`.

**Daily score** = sum of 5 puzzle scores → **0–1000**. **Accuracy** = puzzles with `c = 1` / 5. **Total time** = sum of answer times (display phases excluded).

Worked example: Number Logic, correct (`c=1`), L=45000, P=10000, t=17500 → base 100, slack 27500, span 35000, speed floor(100×27500/35000)=78 → 178.

Rules:
- Formula and per-puzzle L/P are fixed by the puzzle record; a challenge's scoring never changes for different players.
- The formula is versioned (`scoringVersion: 1`); any change creates a new version and applies only to new challenges.
- Integer-only arithmetic so Dart and TypeScript give identical results (covered by shared test vectors).
- Hints (practice only) cap that puzzle's speed bonus at 0.

**Leaderboard tie-breaks:** higher score → lower total time → earlier server submission time.

## 6. Session rules

### 6.1 Puzzle flow
Intro (category, one-line instructions, Start) → play (timer bar, progress "2/5") → submit → feedback (correct/incorrect + short explanation; correct answer shown only after submission) → Next.

### 6.2 Pause / exit
- Backgrounding pauses offline timers and shows a pause overlay; the current puzzle's content is hidden while paused to prevent studying it.
- Exit mid-Daily → confirmation; progress saved; Home shows "Resume".

### 6.3 Time and clocks (offline)
- Timers use a monotonic clock (`Stopwatch`), not wall-clock time.
- Day boundaries use UTC, so there are no daylight-saving jumps. Home shows the next reset in local time ("New puzzles in 07:42").
- Clock tampering offline: the app stores the highest dateKey completed; a device date earlier than that cannot produce a new daily. Offline results never reach leaderboards, which limits the benefit of tampering.

### 6.4 Verified mode (Phase 3)
The server opens one puzzle at a time, keeps its own clock per puzzle, grades each answer on arrival and adds up the score; the app sends no score. The scored time is the app's time, but never less than the server's elapsed time minus the display time and 3 s, and a reaction median under 100 ms scores nothing. The clock can't be paused: leaving the app hides the puzzle while time runs on. The first answer counts. After each puzzle the player sees right or wrong and the points, not the right answer, because others can still play the set. One Daily per UTC day, online or offline; an unfinished online Daily can be started again offline (other puzzles, not ranked). Details in ARCHITECTURE.md §5.

## 7. Progression

- **Streak:** +1 when the Daily 5 for a UTC date is completed (all 5 attempted). Missing a day resets to 0 unless a **streak freeze** is held: 1 freeze earned per 7 consecutive days, max 2 held, auto-applied. Freezes cannot be bought or earned from ads.
- **Brain Score:** mean of the last 7 completed daily scores (0–1000), shown as an integer; "provisional" until 3 dailies are completed. Practice never affects it.
- **Level / XP:** XP = daily score ÷ 10 + 5 per practice puzzle answered (cap 100 practice XP/day). Level n requires `50·n·(n+1)` total XP. Purely cosmetic (badge, unlocks avatar frames).
- **Achievements (v1 set, local in Phase 2, synced in Phase 3):** First Daily · Perfect 5 (5/5 correct) · Speed Demon (≥ 900) · 3/7/30/100-day streak · Category Master ×5 (10 perfect puzzles in a category) · Challenger (send 1 friend challenge) · Rival (complete a friend's challenge) · Night Owl/Early Bird (local time, cosmetic).

**Phase 2 implementation notes (2026-12-19):** level 0 at start (D-38); Category Master counts Daily puzzles only, Night Owl 22:00–03:59 and Early Bird 05:00–07:59 local time (D-39); Practice hints and retry rules in D-36/D-37; a retry keeps the better of both attempts (D-55), and a hint still counts after leaving and resuming (D-56). Streak, freeze and Brain Score rules are unchanged from Phase 1.

## 8. Friend challenges

### 8.1 Offline code (Phase 2, no server)
- A 40-bit payload: 4-bit format version, 10-bit bank major version, 22-bit seed, 4-bit checksum → 8 Crockford base32 characters (no I, L, O, U), shown as `BB-7K4Q-X9MD`.
- The set is derived deterministically from the seed using the **practice pool only**, so a code can never reveal future daily puzzles.
- Share text: "I scored 812 on Brain Battle! Beat me: BB-7K4Q-X9MD" plus an optional link. The creator's score travels in the text/link and is labelled "unverified".
- If the recipient's bank version is older, the app explains that an update is needed. The checksum catches typos.

**Phase 2 final review (2026-12-19):** new codes use format version 2 (DECISIONS D-47 to D-50): version (4) | bank major (10) | seed (21) | one GF(32) check character, still 8 characters shown as `BB-XXXX-XXXX`. It detects every single-character substitution, and the app only creates codes where swapping two neighbouring characters also cannot form another valid code. Version 1 codes (CRC-4) are still accepted and keep their puzzles; the app no longer creates them. Pinned by `shared-test-vectors/challenge_codes_v2.json` and checked by an independent TypeScript verifier in CI.

**Phase 2 implementation notes (2026-12-19):** CRC-4 checksum (format version 1), Practice-pool selection and the `sinceMajor` rule are specified in DECISIONS D-34, D-41 and D-42 and pinned by `shared-test-vectors/challenge_codes_v1.json`. Deep links were not built in Phase 2 (D-43).

### 8.2 Server challenge (Phase 3)
Random 8-char code created by a Cloud Function, stores the creator's verified score, 7-day expiry, max 20 creations per user per day, rate-limited lookups. Opening it shows creator display name + score, then the same set.

**As built:** a verified challenge shares a finished verified Daily (the only verified score there is). A friend plays today's set as their own Daily, or an earlier day's set as a separate attempt (open for 24 hours) that never reaches a leaderboard. Verified and offline codes can't be confused: a verified code starts with G–Z, an offline code never does.

### 8.3 Deep links
Optional in Phase 2: Android App Links on a domain we control (Firebase Hosting default domain works). If the link fails or the app isn't installed, the landing page shows the code and a Play Store button. Firebase Dynamic Links is shut down, so it is not used.

## 9. Fairness rules for monetization
Rewarded ads may grant only: one hint or one retry **in practice mode**, or a cosmetic. Nothing earned from ads can affect daily scores, streaks, freezes or leaderboards.
