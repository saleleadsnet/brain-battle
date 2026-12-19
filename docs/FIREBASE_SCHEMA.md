# Brain Battle – Firestore Schema, Security & Retention

Status: Phase 0 proposal (nothing is deployed; no Firebase project exists yet) · Last updated: 2026-12-19
Implementation: Phase 3. Rules below are a design sketch; the final rules ship with emulator tests.

## 1. Collections

Legend: **R** = client read, **W** = client write, **CF** = written only by Cloud Functions (Admin SDK).

### `users/{uid}` — private profile
| Field | Type | Notes |
|---|---|---|
| `displayName` | string | 3–20 chars, validated by `updateProfile` CF; default generated ("Swift Owl 42") |
| `avatarId` | string | from a fixed list of bundled avatars |
| `createdAt` | timestamp | server |
| `status` | string | `active` \| `banned` \| `deleting` (CF only) |
| `settings` | map | `{sound: bool, haptics: bool, reducedMotion: bool}` (client may write) |
| `stats` | map | `{streak, bestStreak, brainScore, xp, lastDailyKey}` (CF only) |
| `providers` | array | `["anonymous"]` / `["google"]` (CF only) |

No email, no real name, no location, no device IDs stored. R: owner only. W: owner may update `settings` only; everything else CF.

### `puzzles/{puzzleId}` — optional remote content (post-MVP)
Approved practice/offline puzzle content mirrored from the bundled bank, for content updates without an app release. Fields match GDD §3 **minus answers for competitive items**. R: any authenticated user, `status == "approved"` only. W: none (admin tooling).

### `puzzleAnswers/{puzzleId}` — server-only
`{accepted: [...], scoringVersion, rev}`. R/W: none (Admin SDK only).

### `dailyChallenges/{dateKey}` — e.g. `2027-03-14`
| Field | Notes |
|---|---|
| `puzzleIds` | 5 IDs in category order |
| `content` | answer-free puzzle payloads |
| `scoringVersion`, `bankVersion` | fixed for the day |
| `status` | `scheduled` \| `live` \| `closed` |
| `startsAt`, `endsAt` | UTC midnight boundaries |
R: none directly (content is delivered by `startAttempt` once live, which prevents pre-reading tomorrow's set). W: CF (scheduled).

### `challengeAttempts/{attemptId}`
`attemptId = {uid}_{dateKey}` for daily (one per user per day), random for friend challenges.
| Field | Notes |
|---|---|
| `uid`, `kind` (`daily`/`friend`), `challengeRef` | |
| `status` | `started` → `final` \| `expired` \| `rejected` |
| `serverStartedAt`, `puzzleStarts[5]`, `submittedAt` | server timestamps |
| `answers[5]`, `clientTimingsMs[5]` | as submitted |
| `score`, `breakdown[5]`, `accuracy`, `durationMs` | server-calculated |
| `idempotencyKey` | from client, stored to dedupe |
| `flags` | e.g. `["timing_clamped"]` |
| `expireAt` | TTL field: submittedAt + 90 days |
R: owner only. W: none (CF only).

### `friendChallenges/{code}`
`{creatorUid, creatorName, creatorScore (verified), puzzleIds, scoringVersion, createdAt, expiresAt (7 days), status, completions}`. Document ID is the code. R: authenticated users can `get` a single code (no `list`). W: CF only. `creatorUid` is never returned to other clients by `getFriendChallenge`.

### `leaderboards/{periodKey}/entries/{uid}`
`periodKey = daily_2027-03-14` or `weekly_2027-W11`.
`{displayName, avatarId, score, totalTimeMs, submittedAt, expireAt}`. Weekly score = sum of the best daily score for each of the 7 days (max 7000).
R: any authenticated user (public safe fields only). W: CF only.

### `rateLimits/{uid}` — server-only
Counters for challenge creation/lookups, profile updates. R/W: none.

## 2. Indexes
| Collection group | Fields | Use |
|---|---|---|
| `entries` | `score DESC, totalTimeMs ASC, submittedAt ASC` | top-100 query and tie-breaks |
| `challengeAttempts` | `uid ASC, submittedAt DESC` | profile history (if needed) |

Player rank = `count()` aggregation of entries with a higher score (+ tie-break handling in CF); cached on the user's entry after submit to avoid repeated count queries.

## 3. Security rules sketch

```
rules_version = '2';
service cloud.firestore {
  match /databases/{db}/documents {
    function signedIn() { return request.auth != null; }
    function isOwner(uid) { return signedIn() && request.auth.uid == uid; }

    match /users/{uid} {
      allow read: if isOwner(uid);
      allow update: if isOwner(uid)
        && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['settings'])
        && request.resource.data.settings.keys().hasOnly(['sound','haptics','reducedMotion']);
      allow create, delete: if false;           // CF only
    }
    match /puzzles/{id} {
      allow read: if signedIn() && resource.data.status == 'approved';
      allow write: if false;
    }
    match /challengeAttempts/{id} {
      allow read: if isOwner(resource.data.uid);
      allow write: if false;
    }
    match /friendChallenges/{code} {
      allow get: if signedIn();
      allow list, write: if false;
    }
    match /leaderboards/{period}/entries/{uid} {
      allow read: if signedIn();
      allow write: if false;
    }
    match /{document=**} { allow read, write: if false; }  // deny by default
  }
}
```

Every callable function additionally checks: `request.auth` present, App Check token valid (enforced after rollout), user `status == active`, input schema (types, lengths, ranges), rate limits.

## 4. Required rules tests (emulator)
- Unauthenticated users can read nothing.
- User A cannot read/write user B's profile or attempts.
- No client can create/update attempts, leaderboard entries, friend challenges, daily challenges, answers.
- Owner can update only `settings` with allowed keys.
- Friend challenge `list` is denied; `get` works when signed in.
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
| Anonymous accounts with no activity | candidate for cleanup after 180 days (scheduled CF) | Phase 3 decision |

`deleteAccount` removes: `users/{uid}`, all attempts by uid, leaderboard entries by uid, rate-limit doc, owned friend challenges, then the Auth user. Target completion: immediate; backups (if any) age out within 30 days. A public web page (Firebase Hosting) explains in-app deletion and offers an email path for users without the app (Play requirement).

## 6. Cost notes
Reads dominate: leaderboard view = up to 100 reads + 1 count query. Mitigate with page size 50, cache for 60 s client-side, and no realtime listeners on leaderboards. See COST_AND_RELEASE_PLAN.md for estimates.
