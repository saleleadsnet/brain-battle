# Brain Battle – Firestore Schema, Security & Retention

Status: implemented in Phase 3 (`firebase/firestore.rules`, `firestore.indexes.json`, `functions/src`), tested on the emulator, not deployed · Last updated: 2026-12-22
The rules file is the source of truth; this page explains it.

## 1. Collections

Legend: **R** = client read, **W** = client write, **CF** = written only by Cloud Functions (Admin SDK).

### `users/{uid}` — private profile
| Field | Type | Notes |
|---|---|---|
| `displayName` | string | 3–20 chars, validated by `updateProfile` CF; default generated ("Swift Owl 42") |
| `avatarId` | string | from a fixed list of bundled avatars |
| `createdAt` | timestamp | server |
| `status` | string | `active` \| `banned` \| `deleting` (CF only) |
| `settings` | map | `{sound, haptics, reducedMotion}` booleans; the only part a client may write. Reserved: the app does not sync settings yet |
| `providers` | array | `["anonymous"]` / `["google"]` (CF only) |
| `lastSyncedAt` | timestamp | CF only |

No email, no real name, no location, no device IDs, no IP address stored here. Firebase Auth itself keeps the Google login identifier. R: owner only. W: owner may update `settings` only.

### `users/{uid}/progress/{YYYY-MM}` — finished days
`{days: {dateKey: {s: score, c: correct, m: "local"|"verified", t: completedAt}}}` and one document `achievements` `{unlocked: {id: ms}}`. Streak, Brain Score and level are computed from it by the app. R: owner. W: CF (`syncProgress`). A finished day never changes, except that `verified` replaces `local`.

### `competitivePuzzles/{puzzleId}` — server-only
Puzzle content without its answer, `bankVersion`, `lastUsed` (dateKey). R/W: none.

### `puzzleAnswers/{puzzleId}` — server-only
`{accepted, explanation, rev, scoringVersion}`. R/W: none.

### `dailyChallenges/{dateKey}` — server-only
`{puzzleIds[5], content[5] (no answers), scoringVersion, bankVersion, startsAt, endsAt}`. Never rewritten once published. R/W: none; `markPuzzleStart` hands out one puzzle at a time.

### `challengeAttempts/{attemptId}`
Id `{uid}_{dateKey}` for a Daily (one per player and day), `{uid}_f_{code}` for a friend challenge.
| Field | Notes |
|---|---|
| `uid`, `kind` (`daily`/`friend`), `dateKey`, `challengeRef` | |
| `status` | `started` → `final` |
| `puzzleIds`, `bankVersion`, `scoringVersion` | fixed at the start |
| `serverStartedAt`, `closesAt`, `puzzleStarts[]`, `submittedAt` | server times |
| `answers[]` | `{index, answer, clientMs, serverElapsedMs, receivedAt, outcome}` |
| `score`, `accuracy`, `durationMs` | server-calculated |
| `idempotencyKey`, `flags`, `sharedCode` | |
| `expireAt` | TTL: 90 days |
R: owner only (lists of at most 50). W: none.

### `friendChallenges/{code}` — server-only
`{creatorUid, creatorName, creatorAvatarId, creatorScore, creatorTimeMs, dateKey, puzzleIds, scoringVersion, createdAt, expiresAt (7 days), expireAt, completions}`. 8 random Crockford characters, the first G–Z, so a verified code can never be read as an offline one. R/W: none; `getFriendChallenge` never returns `creatorUid`.

### `leaderboards/{periodKey}/entries/{uid}`
`periodKey = daily_2027-03-14` or `weekly_2027-W11` (ISO week, UTC). `{displayName, avatarId, score, totalTimeMs, submittedAt, expireAt}`. Weekly = sum of the week's verified Dailies (max 7000). R: any signed-in user, at most 50 per query. W: CF only.

### `rateLimits/{uid}` — server-only
One counter per function and fixed window. Limits: `startAttempt` 60/h, `getFriendChallenge` 30/10 min, `createFriendChallenge` 20/day, `updateProfile` 10/day, `getMyRank` 120/h, `syncProgress` 60/h, `repeat` 120/h (repeated or refused play requests; a normal game is not counted, D-77).

## 2. Indexes
| Collection group | Fields | Use |
|---|---|---|
| `entries` | `score DESC, totalTimeMs ASC, submittedAt ASC` | top-100 query and tie-breaks |
| `entries` | `score ASC, totalTimeMs ASC` | own rank: players with the same score and a lower time (D-74) |
| `challengeAttempts` | `uid ASC, submittedAt DESC` | own history (rules allow it; not used by the app yet) |
| `competitivePuzzles` | `category, difficulty, lastUsed` and `category, lastUsed` | choosing the day's set |

Rank = three `count()` queries (higher score, then lower time, then earlier submission) in `getMyRank`, on request.

## 3. Security rules
See `firebase/firestore.rules`: owner reads of profile, progress and attempts; `settings` is the only client write; leaderboard reads for signed-in users, 50 per query; everything else is denied by default. Every callable also checks sign-in, App Check, account status, the payload (unknown fields are refused) and rate limits.

## 4. Rules and function tests (emulator, `firebase/functions/test/`)
- Unauthenticated users can read nothing.
- User A cannot read/write user B's profile or attempts.
- No client can create/update attempts, leaderboard entries, friend challenges, daily challenges, answers.
- Owner can update only `settings` with allowed keys.
- Friend challenges, puzzles, answers and rate limits can't be read at all.
- Leaderboard entries readable when signed in.
- Function tests: duplicate submit returns the same result; submit for a past/future dateKey rejected; timings clamped; reaction floor enforced; deleted user data gone.

## 5. Retention and deletion
| Data | Retention | Mechanism |
|---|---|---|
| Attempts | 90 days after submission | Firestore TTL on `expireAt` |
| Daily leaderboards | 30 days | TTL on entries |
| Weekly leaderboards | 12 weeks | TTL on entries |
| Friend challenges | 7 days after expiry | TTL |
| Daily challenge docs | kept (small, no personal data) | — |
| User profile | until account deletion | `deleteAccount` CF |
| Guest accounts with no activity | not cleaned up yet (D-72) | Phase 5 decision |
| Rate-limit counters | 2 days | TTL |

`deleteAccount` removes: `users/{uid}`, all attempts by uid, leaderboard entries by uid, rate-limit doc, owned friend challenges, then the Auth user. Target completion: immediate; backups (if any) age out within 30 days. A public web page (Firebase Hosting) explains in-app deletion and offers an email path for users without the app (Play requirement).

TTL policies are created by `firebase deploy --only firestore`, become active some time later and delete usually within a day. How to check them: PHASE3_SETUP §5. Real state: BLOCKED until the development project exists.

## 6. Cost notes
Reads dominate; see COST_AND_RELEASE_PLAN.md §1. Page size 50, 60 s client cache, no realtime listeners.
