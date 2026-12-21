# Brain Battle – Phase 3 Implementation Plan

Written 2026-12-21, before any Phase 3 code. Base: `main` at the Phase 2 merge commit `5222eef` (PR #3).
Sources of truth: PRD F10–F14, GDD §6.4/§7/§8.2, ARCHITECTURE §5–6, FIREBASE_SCHEMA, UI_UX_SPEC §4, TEST_PLAN §5, DECISIONS D-7/D-8/D-10/D-11.
Owner decision 2026-12-21: sign-in stays **Google only** plus a guest account (Q8 closed). No email, password or password reset.

## 1. Order of work
1. `firebase/functions`: pure domain port (hashing, UTC days, scoring, grading), checked against `shared-test-vectors/`.
2. Callables, scheduled publisher, Firestore rules, indexes, TTL; emulator tests.
3. App: Drift schema v4, backend interfaces with a disabled default, Firebase implementation, verified Daily, leaderboard, verified challenges, account, sync; tests with fakes.
4. End-to-end test through the Auth, Functions and Firestore emulators; CI; docs; PR (not merged).

## 2. Conflicts between the approved design and what it has to achieve

| # | Finding | Resolution |
|---|---|---|
| C1 | ARCHITECTURE §5.1 returns all five puzzles from `startAttempt`. A player could read and solve all of them before `markPuzzleStart` starts any clock | `startAttempt` returns the attempt only; `markPuzzleStart(i)` returns puzzle *i* and starts its clock, and only in order |
| C2 | Answers arrive together in `submitAttempt`, and times are only capped from above. A client claiming 1 ms per answer passes that check (threat T3) | New callable `submitAnswer` locks each answer and stamps the server time. The scored time is never below `server elapsed − display time − 3 s`. `submitAttempt` then finalises from what the server stored and takes no answers |
| C3 | FIREBASE_SCHEMA §1 lets any signed-in client `get` a friend challenge, but the document holds `creatorUid`, which must never be returned, and direct reads cannot be rate limited | No client reads; `getFriendChallenge` is the only way in |
| C4 | GDD §6.1 shows the correct answer after each puzzle. Showing competitive answers while the day is open lets one guest account collect them for another | Verified mode shows right/wrong and points after each puzzle, never the correct answer or explanation |
| C5 | The bundled bank and this repository are public, so neither can hold competitive content | New server-only collection `competitivePuzzles` (content) next to `puzzleAnswers`. Filled by an import script from a git-ignored file. The repo holds only a small **test** pool, which the script refuses to load into a production project |
| C6 | Memory, Odd One Out and Reaction content reveals its answer by nature (the app must draw the symbols) | Residual risk, documented. A modified client can auto-solve these; clocks, floors and App Check limit it |
| C7 | GDD §8.2 needs "verified creator score, then the same set", but a verified score only exists for a Daily | A verified challenge points at the creator's finished verified Daily. The friend plays that day's set: today's as their own Daily, an earlier day's as a separate `friend` attempt that never reaches a leaderboard |
| C8 | `daily_sessions` has one row per UTC day (primary key) | Kept: one Daily per day, online **or** offline. `mode` says which; an online Daily that cannot continue can be restarted offline (unverified) |
| C9 | FIREBASE_SCHEMA `users.stats` duplicates numbers the app derives from history | Replaced by the finished-day history itself (`users/{uid}/progress/{YYYY-MM}`), so a new phone can recompute streak, Brain Score and Daily XP with the same code. No second source of truth |
| C10 | CI fails if the release APK asks for INTERNET (D-60) | Changed on purpose to an exact allow-list of permissions |
| C11 | Rank from `count()` cached at submit goes stale at once | `getMyRank` callable: rank computed on request, rate limited, 60 s client cache |
| C12 | `@firebase/rules-unit-testing` 6.x needs Node ≥ 24.12; functions run on Node 22 | Rules tests use the 5.x line on Node 22, or Node 24 in CI only (settled during implementation) |

## 3. Not in this phase
Ads, IAP, Analytics, Crashlytics, Remote Config, push, email/password, AI puzzles, the 450-puzzle content gap, and the real competitive pool (content authoring, see DECISIONS Q10).

## 4. What needs the owner
Firebase projects (dev, prod), Blaze billing with a budget alert, Google sign-in setup with SHA fingerprints, Play Integrity for App Check. Until then everything is tested on emulators and nothing is deployed.
