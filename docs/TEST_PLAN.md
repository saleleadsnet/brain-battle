# Brain Battle – Test Plan

Status: Phase 0 strategy · Last updated: 2026-12-19
Nothing has been run yet: there is no code. Each phase report will list exact commands and results.

## 1. Environments
| Where | What can run | Notes |
|---|---|---|
| Cloud dev container (this project) | `flutter analyze`, unit + widget tests, content validator, Functions unit tests, Firestore emulator rules tests (needs Java 21 — present) | No Android emulator (no KVM). Flutter SDK must be installed in Phase 1. |
| GitHub Actions CI (free standard runners for public repos) | Same as above on every PR | Phase 1 |
| Faiz's machine / physical Android devices | Integration tests, manual QA, ads, consent, performance | Needs Android Studio + at least one real device; ideally a low-end one |
| Firebase Test Lab (optional) | Robo/instrumentation on real devices | Spark/Blaze free daily quota; Phase 5 if useful |

## 2. Unit tests (pure Dart; target ≥ 90% line coverage of `domain/`)
| Area | Cases |
|---|---|
| Scoring | correct/incorrect/timeout; t ≤ par → full bonus; t ≥ limit → 0; partial credit; integer rounding; reaction median with invalid trials; hint caps speed; **shared vectors** identical in Dart and TS |
| Daily selection | same date → same 5 IDs; different dates differ; no repeat within pool length; difficulty band fallback; shared vectors |
| Day keys & time | UTC boundaries (23:59:59.999 vs 00:00:00.000); user in UTC−10 and UTC+14; DST switch dates (US 2027-03-14, UK 2027-03-28, AU 2027-04-04) don't change day keys; ISO week rollover across years (2027-W52/W53 → 2028-W01) |
| Streaks | consecutive days; missed day resets; freeze earned at 7, max 2, auto-applied; clock moved backward; two completions same day count once |
| Brain Score / XP | provisional < 3 days; rolling 7; practice XP cap |
| Achievements | each trigger fires once |
| Challenge codes | encode/decode round trip; checksum catches single-char typos and transpositions; rejects I/L/O/U and normalises case/hyphens; unsupported version; same code → same set; never draws from daily pool |
| Puzzle validator | each failure rule from GDD §3 has a failing fixture; the real bank passes |
| Timers | monotonic stopwatch with fake clock; pause/resume excludes paused time |
| Ad frequency policy | interval, daily cap, grace sessions, rewarded cooldown, Remote Config clamping |

## 3. Widget tests
Home in each state (not started / in progress / done / offline); each puzzle category renders and accepts input; feedback shows answer only after submit; results numbers match domain; leaderboard loading/empty/offline/signed-out/error; challenge code entry validation; settings toggles persist; text scale 2.0 has no overflow on key screens; golden tests for design-system components (light/dark).

## 4. Integration tests (`integration_test/`, on device/emulator)
1. Fresh install → onboarding skip → full Daily 5 → results → relaunch shows "Done".
2. Kill app at puzzle 3 → relaunch → resume at 3.
3. Airplane mode for entire flow (Phases 1–2: everything works; Phase 3+: offline badge, local result).
4. Practice loop does not change streak/Brain Score.
5. Create offline challenge code → enter on second install → same puzzle IDs.
6. Phase 3: anonymous → play verified daily → link Google → same UID and history.
7. Phase 3: open friend challenge link (installed / not installed fallback page).
8. Phase 4: ads with demo units; consent with EEA debug geography.

## 5. Firebase Emulator tests (Phase 3)
- Rules tests (`@firebase/rules-unit-testing` 5.0.2) for every rule in FIREBASE_SCHEMA.md §4.
- Functions tests against emulators: start/submit happy path; duplicate submit idempotent; wrong dateKey; timing clamp; reaction floor; rate limits; banned user; deleteAccount removes all docs.
- Run in CI via `firebase emulators:exec`.

## 6. AdMob test-mode checks (Phase 4, manual on device)
Demo IDs in debug; rewarded grants only after callback (close early → no reward); interstitial only at listed transitions and respects caps; banners never overlap content at 2.0 text scale; ad load failure (offline) → no blocked UI; consent form appears with EEA debug geography; privacy options entry visible only when required.

## 7. Manual QA matrix (Phase 5)
| Dimension | Coverage |
|---|---|
| Android versions | minSdk device (or emulator), Android 13, 14, 15, 16 |
| Screen sizes | small 360 dp, standard, large, tablet |
| Low memory | ≤ 3 GB RAM device; check cold start and no jank in Reaction |
| Conditions | poor network (throttled), airplane toggle mid-submit, backgrounding during timer, rotation locked, system font 200%, TalkBack, dark/light |
| Restart recovery | kill during each screen |

## 8. Content QA
Every puzzle reviewed by a human for: one unambiguous correct answer, clear wording for non-native English speakers, no cultural/regional knowledge required (e.g. no US-only units or idioms), no offensive content. Track review status in the bank (`status: approved`, reviewer initials in authoring source).

## 9. Quality gates (per phase)
- `flutter analyze` with zero errors/warnings (lints: `flutter_lints` or `very_good_analysis`, decided in Phase 1).
- All tests green; no skipped tests to get green.
- Validator passes on the shipped bank.
- Phase 5 release gate: no open critical crash, data-loss, security or scoring defects; crash-free rate in closed test ≥ 99.5% (hypothesis target).

## Phase 2 additions (2026-12-19)
Unit: challenge codes (vectors, round trip, single-bit errors, parsing), challenge selection (vectors, determinism, Practice-only, outdated bank, `sinceMajor`), Practice selection and XP cap, hints, achievements, progression (best streak, freezes, levels). Data: Phase 2 repositories, Practice/Daily isolation, v1 → v2 migration with `SchemaVerifier` and seeded Phase 1 data. Widget: Practice (hint, retry, resume), challenges (create, copy, enter, errors, unverified score), share (success, cancel, failure, save), result card PNG (light/dark), achievements/profile, background → pause. Every Practice puzzle is played through the UI like the Daily ones. Integration (device): Mixed Practice flow added to `integration_test/app_test.dart`.

Phase 2 final review additions: challenge code v2 (exhaustive single-substitution proof, 3,000 generated codes × every substitution, neighbour swap, missing and extra character; v1 still accepted and selecting the same puzzles; pasted-message parsing), an independent TypeScript verifier for both challenge vector files (CI), the Daily odd-one-out near-repeat validator rule, a replaced-session widget test, and a 2.0 text-scale overflow pass over all Phase 2 screens on small and large phones. Phase 1 regression is also run as `main`'s original test folder against the Phase 2 code.

## Phase 3 additions (2026-12-21)
All of these run without a Firebase project. "Emulator" means Google's local simulator, not production.

| Suite | Command | Covers |
|---|---|---|
| Functions, pure logic | `npm --prefix firebase/functions run test:unit` | scoring, days, grading against the shared vectors; names; App Check demanded by every deployed callable |
| Functions and rules on the Firestore emulator | `cd firebase && npx --prefix functions firebase emulators:exec --only firestore --project demo-brain-battle "npm --prefix functions run test:emulator"` | attempts, tampering, replay, midnight, boards, challenges, sync, deletion, every security rule |
| Deployed path with Google's client SDK | same with `--only auth,firestore,functions` and `test:e2e` | guest → Google, all callables |
| The app's own controllers against the emulators | same with `test:app` | contract between app and server |
| App with a fake server | `flutter test` (`test/features/online_daily_test.dart`, `leaderboard_account_test.dart`, `sync_test.dart`, `test/data/migration_test.dart`) | screens, lost replies, offline fallback, sync, migrations |

The emulators need Java 25. Not covered anywhere yet: the Firebase plugins on a phone, the Google account sheet, App Check with Play Integrity, production. Manual steps: PHASE3_PHONE_TESTS.

Added on 2026-12-22: every query in the emulator tests is compared with `firestore.indexes.json`, because the emulator does not report missing indexes; the pinned Firebase CLI deploys the indexes and TTL policies to a local server; CI builds with settings of the wrong environment must fail; CI searches the Git history and the APKs for competitive puzzles.
