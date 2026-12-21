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
│  └─ rules-tests/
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

### 4.1 Local schema (Phase 2, Drift schema v3)
| Table | Purpose |
|---|---|
| `daily_sessions`, `puzzle_results` | Phase 1 Daily 5 (unchanged) |
| `play_sessions` | One Practice session or challenge play: kind, category (null = Mixed), challenge code, bank version, puzzle ids, position, elapsed time, hint taken on the current puzzle (v3), status, total |
| `play_results` | One row per answered puzzle: score parts, hint used, retried, first-try correct, UTC day (for the Practice XP cap) |
| `challenges` | Code (canonical, primary key), role created/received, bank major, seed, claimed score (unverified), shared time, own play id |
| `achievements` | Stable id (primary key), unlocked time, `synced_at` (null; for Phase 3 sync) |

Upgrade v1 → v2 only creates tables (DECISIONS D-45); v2 → v3 only adds `play_sessions.current_hint_used` (D-56). Challenge codes are stored in their canonical form and re-parsed on load, so a saved code keeps its format version (v1 CRC-4 or v2 GF(32), D-47 to D-50) with no schema change. Elapsed time is saved every 2 s and on pause, but never while an answer is being saved, so it cannot land on the next puzzle (D-59). Repositories: `ProgressRepository` (Daily), `PlayRepository`, `ChallengeRepository`, `AchievementRepository`; domain rules live in `lib/domain/` (practice, hints, challenge codes and selection, achievements, progression) and have no Flutter imports.

## 5. Backend (Phase 3)

### 5.1 Services
- **Firebase Auth:** anonymous sign-in on first online need (not at install); link Google via Credential Manager/`google_sign_in`; linking preserves UID.
- **Cloud Functions (2nd gen, TypeScript, Node 22, region `us-central1`)**, all callable, all require Auth + App Check (Play Integrity):
  - `startAttempt({dateKey})` → validates today's dateKey vs server time, creates `challengeAttempts/{uid_dateKey}` (deterministic ID = idempotency + one per user/day), returns puzzle content **without answers** and server start time.
  - `markPuzzleStart({attemptId, index})` → records server time for each puzzle (bounds timing).
  - `submitAttempt({attemptId, answers[], clientTimings[], idempotencyKey})` → recomputes score with the shared scoring module, clamps times to server-observed elapsed + grace (3 s), rejects impossible values, writes final score, updates leaderboard entries in a transaction. Re-submits with same key return the stored result.
  - `createFriendChallenge`, `getFriendChallenge(code)` → rate-limited.
  - `updateProfile({displayName, avatarId})` → validates name (length, charset, blocklist).
  - `deleteAccount()` → deletes user data then Auth user.
  - Scheduled `publishDailyChallenges` (00:05 UTC) writes the next 2 days of `dailyChallenges` from the server-only competitive pool.
- **Function limits:** `maxInstances` 5–10 per function, 256 MiB memory, timeouts ≤ 30 s, to bound cost.

### 5.2 Data flow: verified Daily 5
```
App ──startAttempt──▶ CF: check auth/App Check, dateKey == server UTC date,
                          attempt doc absent or in-progress → return puzzles (no answers)
App ──markPuzzleStart(i)──▶ CF: store serverStart[i]
App ──submitAttempt──▶ CF: load answers (server-only), score, clamp timings,
                          write attempt(status=final, score), upsert
                          leaderboards/daily_{dateKey}/entries/{uid},
                          leaderboards/weekly_{isoWeek}/entries/{uid}
App ◀── {score, breakdown, rank estimate}
```
If offline at start, the app plays the local daily; the result is stored locally as `local`, counts for streaks, and is never uploaded as a competitive score.

### 5.3 Answer secrecy
The bundled bank includes answers (needed offline), so bundled puzzles cannot be competitive. The **competitive pool lives only on the server**: public puzzle content in `dailyChallenges/{dateKey}` is returned only via `startAttempt` (not readable before the day starts), answers in `puzzleAnswers/{puzzleId}` are readable only by the Admin SDK. Online daily = server set; offline daily = local set; they differ, and the UI says which one the player has.

**Content status (2026-12-21):** the bundled Daily bank has 150 of the 600 puzzles planned for launch; 450 are still to be added before final release. The server-only competitive pool does not exist yet and must be separate content, because the bundled bank and this repository are public.

## 6. Threat model (STRIDE-lite)

| # | Threat | Example | Mitigation | Residual risk |
|---|---|---|---|---|
| T1 | Score tampering | Modified client posts 1000 | Client never writes scores; rules deny writes to attempts/leaderboards; server recomputes | Low |
| T2 | Answer extraction | Decompile APK for answers | Competitive answers server-only; bundled bank used only offline/practice | Low |
| T3 | Timing forgery | Client reports 1 ms answers | Server start times per puzzle; clamp to server elapsed; reaction floor 100 ms median | Medium (network jitter allows ~seconds of slack; acceptable for casual game) |
| T4 | Replay / duplicate submit | Resubmit best run | Deterministic attempt ID per uid+dateKey, idempotency key, status transition in transaction | Low |
| T5 | Multi-account farming | Many anonymous accounts | App Check, per-IP/UID rate limits, leaderboards show only accounts with ≥ 1 completed day; ban flag on profile | Medium |
| T6 | Impersonation | Write to another user's profile | Rules `request.auth.uid == uid`; profile writes via function for validated fields | Low |
| T7 | Private data exposure | Read other users' attempts | Rules: attempts readable only by owner; public fields copied to leaderboard entries | Low |
| T8 | Challenge code brute force | Enumerate codes | Offline codes (Phase 2) hold no secret: any valid code just selects 5 Practice puzzles, and scores are labelled unverified. Server codes (Phase 3): 8-char base32 (~1.1×10¹² space), rate limit lookups, 7-day expiry, codes reveal only display name + score | Low |
| T9 | Offensive display names | Slurs on leaderboard | Length/charset limits, blocklist, report-free MVP: default generated names ("Swift Owl 42"); custom names optional | Medium |
| T10 | Cost attack (DoS on functions) | Spam callable | App Check enforcement, `maxInstances`, rate limits, budget alerts + Functions spend cap | Medium |
| T11 | Secret leakage | Keys in repo | No service-account keys in app or repo; `google-services.json` is not secret but kept per-flavor; signing keys outside repo; secret scanning on GitHub | Low |
| T12 | Clock tampering offline | Play tomorrow early | Offline results never competitive; highest-dateKey guard | Low |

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
| Connectivity | `connectivity_plus` | 7.3.2 | 3 (hint only; real check = request result) |
| Firebase | `firebase_core` 5.3.0, `firebase_auth` 7.2.0, `cloud_firestore` 7.3.0, `cloud_functions` 7.2.0, `firebase_app_check` 0.5.3 | — | 3 |
| Firebase | `firebase_analytics` 13.2.0, `firebase_crashlytics` 6.2.0, `firebase_remote_config` 7.2.0 | — | 4 |
| Sign-in | `google_sign_in` 7.2.0 (last published 2025-09; re-check compatibility with Flutter 3.50 in Phase 3) | — | 3 |
| Ads | `google_mobile_ads` 9.3.0 (includes UMP consent APIs) | — | 4 |
| Backend | `firebase-functions` 7.4.1, `firebase-admin` 14.7.0, `firebase-tools` 16.0.1 (Node ≥ 22), `@firebase/rules-unit-testing` 6.0.0 | — | 3 |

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
