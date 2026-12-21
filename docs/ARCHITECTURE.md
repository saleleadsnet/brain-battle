# Brain Battle – Architecture

Status: Phase 0 draft for review · Last updated: 2026-12-19
All versions below were checked on 2026-12-19 against pub.dev, npm, docs.flutter.dev and Firebase/AdMob docs. Re-verify at the start of each phase before pinning.

## 1. Principles
1. **Offline-first:** the game (Daily 5, practice, streaks, offline friend codes) works with no network, no Firebase and no ads.
2. **Server is the authority for anything competitive:** scores on leaderboards are computed by Cloud Functions, never accepted from the client.
3. **Simple layers, few abstractions:** feature folders, Riverpod providers, plain Dart domain classes. No code generation unless it removes real boilerplate (Drift is the one exception).
4. **Pure domain logic** (scoring, selection, streaks, codes) has no Flutter or Firebase imports so it is unit-testable and portable to iOS unchanged.
5. **Optional services behind small interfaces** (`AdsService`, `AnalyticsService`, `RemoteConfigService`, `AuthService`) with no-op implementations, so the app runs in tests and when a service is down.

## 2. System overview

```
┌──────────────────────── Android app (Flutter) ───────────────────────┐
│  UI (screens, design system)                                          │
│   └─ Riverpod providers / controllers                                 │
│       ├─ Domain (pure Dart): scoring, daily selection, streaks,       │
│       │   achievements, challenge codes, puzzle validation            │
│       ├─ Data: PuzzleRepository (bundled JSON → cache),               │
│       │        ProgressRepository (Drift/SQLite), Settings (prefs)    │
│       └─ Services: Auth, Attempts (Functions), Leaderboards,          │
│           Ads (+UMP), Analytics, Crashlytics, RemoteConfig            │
└───────────────┬──────────────────────────────────────┬────────────────┘
                │ HTTPS (callable functions + App Check)│ reads (rules)
        ┌───────▼────────────┐                 ┌───────▼─────────┐
        │ Cloud Functions v2 │── Admin SDK ───▶│  Firestore      │
        │ startAttempt,      │                 │ (see schema)    │
        │ submitAttempt,     │                 └─────────────────┘
        │ createChallenge,   │  scheduled: publishDaily (00:05 UTC → next 2 days),
        │ deleteAccount …    │             cleanup handled by Firestore TTL
        └────────────────────┘
        Firebase Auth (anonymous + Google) · Remote Config · Analytics · Crashlytics
        AdMob (Google Mobile Ads SDK + UMP) · Firebase Hosting (privacy, deletion page, links)
```

## 3. Repository layout (proposed)

```
brain-battle/
├─ README.md
├─ docs/                      # Phase 0 deliverables (this folder)
├─ app/                       # Flutter app (Phase 1)
│  ├─ lib/
│  │  ├─ main.dart            # bootstrap, flavor, error handlers
│  │  ├─ app/                 # router, theme, design system widgets
│  │  ├─ core/                # clock, ids, result types, logging
│  │  ├─ domain/              # scoring, selection, streaks, codes (pure Dart)
│  │  ├─ data/                # puzzle bank loader, drift db, settings
│  │  ├─ features/            # home, daily, puzzle/<category>, results,
│  │  │                       # practice, challenge, leaderboard, settings
│  │  └─ services/            # ads, analytics, auth, remote_config (interfaces + impl + no-op)
│  ├─ assets/puzzles/bank_v1.json
│  ├─ test/  integration_test/
│  └─ android/
├─ content/                   # authoring sources + generators + validator (Dart CLI)
├─ firebase/                  # Phase 3
│  ├─ firestore.rules  firestore.indexes.json  firebase.json
│  ├─ functions/ (TypeScript)
│  └─ public/ (account-deletion page)
├─ shared-test-vectors/       # JSON vectors for scoring/selection used by Dart + TS tests
└─ .github/workflows/ci.yml   # analyze, unit/widget tests, validator, rules tests
```

## 4. App architecture

- **State:** Riverpod 3 (`flutter_riverpod`). Controllers are `Notifier`/`AsyncNotifier`; screens watch providers.
- **Navigation:** `go_router` with typed route constants; deep link path `/c/:code` for friend challenges.
- **UI library:** Flutter 3.50 deprecates the bundled Material library in favour of the standalone `material_ui` package (verified on docs.flutter.dev and pub.dev with a dependency-resolution check, 2026-12-19; evidence in DECISIONS.md "Verification: D-2"). New code imports `package:material_ui/material_ui.dart` from day one to avoid a later migration.
- **Persistence:**
  - `drift` (SQLite) for attempts, per-puzzle results, streak history, achievements, pending submissions queue. Chosen for typed queries, migrations and in-memory testing.
  - `shared_preferences` for small settings (sound, haptics, reduced motion, onboarding seen, consent-related flags managed by UMP itself are not duplicated).
  - Puzzle bank: bundled JSON asset loaded once, parsed in an isolate, validated in debug builds.
- **Clock abstraction:** `Clock` interface (UTC now + monotonic stopwatch) injected everywhere; tests use a fake clock for midnight/DST/streak cases.
- **Error handling:** `FlutterError.onError` and `PlatformDispatcher.onError` → Crashlytics (Phase 4) / debug log before. No PII in logs.
- **Flavors:** `dev` (test ad IDs, emulator/dev Firebase project) and `prod`. Config via `--dart-define-from-file=config/dev.json` (gitignored values; a committed `config/example.json`). Android `applicationIdSuffix ".dev"` for dev.

### 4.1 Local schema (Phase 3, Drift schema v4)
| Table | Purpose |
|---|---|
| `daily_sessions`, `puzzle_results` | Daily 5. One row per UTC day, offline (`mode = local`) or online (`verified`). v4 adds `attempt_id`, `idempotency_key`, `verified_at` (null = still waiting for the server) and `synced_at` |
| `play_sessions` | One Practice session or offline challenge play: kind, category (null = Mixed), challenge code, bank version, puzzle ids, position, elapsed time, hint taken on the current puzzle (v3), status, total |
| `play_results` | One row per answered puzzle: score parts, hint used, retried, first-try correct, UTC day (for the Practice XP cap) |
| `challenges` | Offline codes: code (canonical, primary key), role created/received, bank major, seed, claimed score (unverified), shared time, own play id |
| `achievements` | Stable id (primary key), unlocked time, `synced_at` |
| `cloud_days` (v4) | Finished days restored from the account. Kept apart from this phone's own sessions, so neither overwrites the other |
| `verified_challenges` (v4) | Verified challenges this phone created or opened |

Upgrades only add: v1 → v2 creates tables (D-45), v2 → v3 adds one column (D-56), v3 → v4 adds four nullable columns and two tables (D-68). Challenge codes are stored in their canonical form and re-parsed on load, so a saved code keeps its format version (v1 CRC-4 or v2 GF(32), D-47 to D-50). Elapsed time is saved every 2 s and on pause, but never while an answer is being saved (D-59). Repositories: `ProgressRepository` (Daily and restored days), `PlayRepository`, `ChallengeRepository`, `AchievementRepository`, `VerifiedChallengeRepository`; domain rules live in `lib/domain/` and have no Flutter imports.

### 4.2 Online parts of the app (Phase 3)
- `services/backend/backend.dart` is the only door to the server. `FirebaseBackend` implements it; `DisabledBackend` is used when the build has no Firebase settings, and then nothing online is shown.
- Firebase starts on the first online action, never at launch, so an offline player never contacts Google (D-10).
- `OnlinePlayController` plays a set the server scores. It never holds the right answer and never sends a score.
- `SyncController` runs at start and resume (at most every 5 minutes), after an online Daily and on request. It first confirms Dailies whose last reply was lost, then exchanges history (Google accounts only).

## 5. Backend (Phase 3)
Implemented in `firebase/`, tested on the emulators, **not deployed** (docs/PHASE3_SETUP.md).

### 5.1 Services
- **Firebase Auth:** anonymous sign-in on first online need (not at install); Google linked with `google_sign_in`; linking keeps the UID.
- **Cloud Functions (2nd gen, TypeScript, Node 22, `us-central1`)**. All callables require Auth and, once deployed, App Check (Play Integrity):

| Callable | Does |
|---|---|
| `startAttempt({dateKey} or {challengeCode})` | Creates or resumes the one attempt; checks the server's own UTC day. Returns no puzzle content |
| `markPuzzleStart({attemptId, index})` | Starts the server clock of puzzle *index*, strictly in order, and returns that one puzzle without its answer |
| `submitAnswer({attemptId, index, answer, clientMs})` | Locks the first answer at the server's time, grades it with the server-only key, returns right/wrong and points |
| `submitAttempt({attemptId, idempotencyKey})` | Finalises from what the server stored and writes both leaderboards in one transaction. The same key returns the stored result |
| `createFriendChallenge`, `getFriendChallenge` | Verified challenge from a finished verified Daily; lookup without the creator's uid |
| `getMyRank({period})` | Current board name and own rank |
| `updateProfile({displayName?, avatarId?})` | Validated public name and avatar |
| `syncProgress({days, achievements})` | Merges finished days; `verified` is decided by the server's own attempts |
| `deleteAccount({confirm: true})` | Deletes everything, then the Auth user; safe to repeat |

  Scheduled `publishDailyChallenges` (00:05 UTC) writes today, if missing, and the next two days from the competitive pool.
- **Limits:** `maxInstances` 10 (5 for the less used), 256 MiB, 30 s.

### 5.2 Data flow: verified Daily 5
```
startAttempt ─▶ server day == today, one attempt per uid and day (document id is the lock)
for each puzzle i:
  markPuzzleStart(i) ─▶ store serverStart[i], return puzzle i (no answer)
  submitAnswer(i)    ─▶ scored time = max(client time, server elapsed − display time − 3 s),
                        never below the reaction floor; store and return the grade
submitAttempt ─▶ total from stored grades; daily_<date> and weekly_<ISO week> entries
```
An attempt started before midnight UTC can be finished until 00:10. Without a connection at the start, the player can choose the offline Daily: it counts for the streak, is labelled "Offline result" and never reaches a leaderboard. There is one Daily per day, online or offline.

### 5.3 Answer secrecy
The bundled bank includes answers (needed offline), so bundled puzzles cannot be competitive. The **competitive pool lives only on the server**: content in `competitivePuzzles` and `dailyChallenges`, answers in `puzzleAnswers`, none readable by clients. The app shows right or wrong, never the right answer, while others can still play the set. Memory, Odd One Out and Reaction puzzles show their answer by nature, so a modified app could solve those by itself (T2).

**Content status (2026-12-21):** the bundled Daily bank has 150 of the 600 puzzles planned for launch. The repository holds a small **test** pool only; the real competitive pool must be written privately (DECISIONS Q10).

## 6. Threat model (STRIDE-lite)

| # | Threat | Example | Mitigation | Residual risk |
|---|---|---|---|---|
| T1 | Score tampering | Modified client posts 1000 | Client never writes scores; rules deny writes to attempts/leaderboards; server recomputes | Low |
| T2 | Answer extraction | Decompile APK for answers | Competitive answers server-only; bundled bank used only offline/practice | Low for Number and Logic; **Medium** for Memory, Odd One Out and Reaction, whose content shows the answer to a modified app |
| T3 | Timing forgery | Client reports 1 ms answers | Puzzles open one at a time; server clock per puzzle; scored time never below server elapsed − 3 s; reaction floor 100 ms median | Medium (3 s of slack; a reaction set can be restarted by closing the app) |
| T4 | Replay / duplicate submit | Resubmit best run | Deterministic attempt ID per uid+dateKey, idempotency key, status transition in transaction | Low |
| T5 | Multi-account farming | Many anonymous accounts | App Check, per-account rate limits, only finished verified Dailies are ranked, ban flag on profile. IP addresses are not stored | Medium |
| T6 | Impersonation | Write to another user's profile | Rules `request.auth.uid == uid`; profile writes via function for validated fields | Low |
| T7 | Private data exposure | Read other users' attempts | Rules: attempts readable only by owner; public fields copied to leaderboard entries | Low |
| T8 | Challenge code brute force | Enumerate codes | Offline codes (Phase 2) hold no secret: any valid code just selects 5 Practice puzzles, and scores are labelled unverified. Server codes (Phase 3): 8-char base32 (~1.1×10¹² space), rate limit lookups, 7-day expiry, codes reveal only display name + score | Low |
| T9 | Offensive display names | Slurs on leaderboard | Length/charset limits, blocklist, report-free MVP: default generated names ("Swift Owl 42"); custom names optional | Medium |
| T10 | Cost attack (DoS on functions) | Spam callable | App Check enforcement, `maxInstances`, rate limits, page size 50 in the rules, budget alerts + Functions spend cap | Medium |
| T11 | Secret leakage | Keys in repo | No service-account keys in app or repo; no `google-services.json`: project ids come from a git-ignored config file; signing keys outside repo; secret scanning on GitHub | Low |
| T12 | Clock tampering offline | Play tomorrow early | Offline results never competitive; highest-dateKey guard | Low |
| T13 | Invented history | Phone syncs made-up days | Synced days are the player's private claim: readable by the owner only, never ranked; `verified` is set by the server | Low |
| T14 | Lost or repeated requests | Connection drops during submit | Every play request can be repeated; the first answer counts; idempotency key; sync confirms later | Low |

## 7. Dependency plan (latest stable, checked 2026-12-19)

| Purpose | Package | Latest | Phase |
|---|---|---|---|
| SDK | Flutter stable **3.50.3** / Dart **3.14.3** (released 2026-12-10) | — | 1 |
| UI | `material_ui` | 1.14.0 (Flutter ≥ 3.47) | 1 |
| State | `flutter_riverpod` | 3.5.0 | 1 |
| Routing | `go_router` | 18.2.1 | 1 |
| Local DB | `drift` (+ `drift_flutter`, `drift_dev`, `build_runner`) | 2.36.0 | 1 |
| Settings | `shared_preferences` | 2.5.6 | 1 |
| Sharing | `share_plus` | 13.3.1 | 2 |
| Deep links | `app_links` | 7.2.2 | 2 (optional) |
| App info | `package_info_plus` | 10.2.2 | 1 |
| Links | `url_launcher` | 6.3.3 | 1 |
| Firebase | `firebase_core` 5.3.0, `firebase_auth` 7.2.0, `cloud_firestore` 7.3.0, `cloud_functions` 7.2.0, `firebase_app_check` 0.5.3 | — | 3 |
| Firebase | `firebase_analytics` 13.2.0, `firebase_crashlytics` 6.2.0, `firebase_remote_config` 7.2.0 | — | 4 |
| Sign-in | `google_sign_in` 7.2.0 (last published 2025-09; re-check compatibility with Flutter 3.50 in Phase 3) | — | 3 |
| Ads | `google_mobile_ads` 9.3.0 (includes UMP consent APIs) | — | 4 |
| Backend | `firebase-functions` 7.4.1, `firebase-admin` 14.7.0, `firebase-tools` 16.0.1 (Node ≥ 22), `@firebase/rules-unit-testing` 5.0.2 (6.x needs Node 24) | — | 3 |

Avoided: Firebase Dynamic Links (shut down), any runtime AI SDK, heavy animation libraries (built-in implicit animations are enough; `flutter_animate` last published 2024 so not adopted).

Android: `targetSdk 36` (Play requirement since 2026-08-31, verified), `minSdk` = whatever the Firebase/Ads BoM requires at Phase 1 start (expected 23–24; confirm then), R8 enabled for release.

## 8. Analytics events (Phase 4)

No PII in any parameter. No free-text parameters. `user_id` is never set to email; Firebase pseudonymous app instance ID only.

| Event | Parameters |
|---|---|
| `app_open` | (automatic) |
| `onboarding_completed` | `skipped` (bool) |
| `daily_challenge_started` | `date_key`, `mode` (`verified`/`local`) |
| `puzzle_started` | `category`, `difficulty`, `context` (`daily`/`practice`/`friend`) |
| `puzzle_answered` | `category`, `correct` (bool), `time_ms_bucket`, `context` |
| `daily_challenge_completed` | `date_key`, `score`, `accuracy`, `duration_s`, `mode` |
| `result_shared` | `context`, `method` (`text`/`image`) |
| `friend_challenge_created` | `kind` (`offline`/`server`) |
| `friend_challenge_opened` | `kind`, `source` (`link`/`code`) |
| `friend_challenge_completed` | `kind`, `beat_creator` (bool) |
| `streak_updated` | `streak_length`, `freeze_used` (bool) |
| `leaderboard_viewed` | `period` (`daily`/`weekly`) |
| `rewarded_ad_offered` | `placement` |
| `rewarded_ad_completed` | `placement`, `reward_type` |
| `interstitial_shown` | `placement` |

Derived metrics (D1/D7 retention, completion, share rate, conversion, ad impressions/DAU, rewarded opt-in, crash-free users, country) come from Firebase Analytics/Crashlytics dashboards. Analytics collection respects consent (Google consent mode signals set from UMP outcome in EEA/UK).

## 9. iOS readiness
No Android-only APIs in domain/data layers; platform channels avoided; all chosen plugins support iOS. iOS work later = Firebase iOS config, AdMob iOS app ID, ATT prompt, App Store assets.
