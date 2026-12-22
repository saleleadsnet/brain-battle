# Brain Battle – Decisions, Assumptions, Open Questions

Status: Phase 0 · Last updated: 2026-12-19
Each decision is "proposed" until Faiz approves Phase 0; approval of Phase 0 approves these unless an item is changed.

## Decisions (proposed)

| ID | Decision | Why | Alternatives considered |
|---|---|---|---|
| D-1 | Flutter stable **3.50.x** / Dart 3.14 (3.50.3 current on 2026-12-19) | Latest stable; all chosen plugins support it | Older 3.4x: no benefit |
| D-2 | Use **`material_ui`** package instead of bundled `flutter/material.dart` | Verified 2026-12-19, see "Verification: D-2" below: Flutter 3.50 formally deprecates the bundled Material/Cupertino libraries; `material_ui` is published by flutter.dev; `flutter create` on 3.50.3 now generates `material_ui` imports; all planned packages resolve with it | Bundled library: still works (deprecated, not removed) but would need migration later |
| D-3 | Riverpod 3 for state, go_router for navigation | Mature, testable, low boilerplate | Bloc (more boilerplate), Provider (less structure) |
| D-4 | Drift (SQLite) for progress/history + shared_preferences for settings | Typed queries, migrations, in-memory tests | Hive CE (simpler but weaker querying/migrations), Isar (maintenance uncertainty) |
| D-5 | Daily reset at **00:00 UTC** for everyone; streaks use UTC day keys | Single global daily set is required for fair global leaderboards; UTC has no DST | Local-midnight reset (nicer for users, but needs per-timezone sets or allows previewing) |
| D-6 | Scoring: 100 correctness + up to 100 speed per puzzle, integer math, max 1000/day, versioned | Simple, explainable, deterministic across Dart/TS | Pure correctness (no skill differentiation), exponential time decay (harder to explain) |
| D-7 | Bundled bank = offline daily + practice; **competitive daily pool server-only** (Phase 3) | Bundled answers can be extracted, so bundled puzzles can't be competitive | Encrypting bundled answers (security by obscurity) |
| D-8 | Offline friend codes (no server) in Phase 2; server codes in Phase 3 | Works without backend and offline; meets "robust fallback" | Server-only codes (blocks on Phase 3) |
| D-9 | No Firebase Dynamic Links; optional Android App Links on Firebase Hosting domain + code fallback | Dynamic Links is shut down | Third-party link services (cost, privacy) |
| D-10 | Anonymous Auth created only when the user first goes online for a competitive feature, not at install | Less data, fewer orphan accounts | Anonymous at install |
| D-11 | Google sign-in as the only linking provider for v1 | Ubiquitous on Android; no passwords to manage | Email/password (reset flows, abuse), Apple (iOS later) |
| D-12 | Cloud Functions 2nd gen, TypeScript, Node 22, `us-central1` | Main markets are US-first; Node 22 matches firebase-tools 16 requirement | Europe region (latency for US users) |
| D-13 | Ads: rewarded (practice only), interstitial (after completed sessions, ≤ 3/day, ≥ 10 min apart, none in first 3 sessions), banner only on Leaderboard and Practice list | Conservative, policy-safe, protects retention | Banner on Home (clutter), interstitial between puzzles (forbidden by brief) |
| D-14 | Play target audience **18+** at launch; not designed for children | Avoids Families policy obligations the MVP isn't built for | 13+ (still needs care with ads), all ages (Families compliance) |
| D-15 | Generated default display names ("Swift Owl 42"); custom names validated + blocklisted | Reduces moderation risk on leaderboards | Free-text names only |
| D-16 | Portrait-only, English-only v1; strings externalised (ARB) for later localisation | Scope control | — |
| D-17 | Content: Logical Reasoning hand-written; Number Logic and Odd-One-Out from authoring-time generators then human review; Memory and Reaction as parameter sets | Scales the bank without runtime AI | All hand-written (slow), runtime generation (brief forbids) |

## Verification: D-2 (`material_ui`), 2026-12-19
Official sources:
- docs.flutter.dev "What's new" — *11 November 2026: Release 3.50*: "With the bundled Material and Cupertino libraries formally deprecated in Flutter 3.50, a new migration guide walks you through migrating to the standalone `material_ui` and `cupertino_ui` packages."
- docs.flutter.dev breaking change "Material and Cupertino libraries moved to packages" (`/release/breaking-changes/material-ui-and-cupertino-ui`): contributions to the in-SDK libraries frozen in 3.44; `material_ui`/`cupertino_ui` 1.0 published with 3.47 matching that frozen code; in-SDK libraries deprecated (not removed) in 3.50; no removal date given; migration via `dart fix --apply --code=migrate_design_widgets`.
- flutter.dev blog "What's new in Flutter 3.50": projects created with `flutter create` now import `package:material_ui` by default.
- pub.dev: `material_ui` 1.14.0, verified publisher **flutter.dev**, source `github.com/flutter/packages/tree/main/packages/material_ui`, requires Dart ^3.13 and Flutter ≥ 3.47; supports Android and iOS.

Hands-on check (throwaway project in /tmp, not Phase 1 code) with Flutter 3.50.3 / Dart 3.14.3:
- `flutter create --platforms=android mui_check` → generated `lib/main.dart` starts with `import 'package:material_ui/material_ui.dart';` and pubspec has `material_ui: ^1.1.0`.
- `flutter pub add` of every planned package (riverpod, go_router, drift, drift_flutter, shared_preferences, share_plus, app_links, package_info_plus, url_launcher, connectivity_plus, firebase_core/auth/firestore/functions/app_check/analytics/crashlytics/remote_config, google_sign_in, google_mobile_ads) + dev drift_dev/build_runner → resolved, `material_ui` locked at **1.14.0**.
- `flutter analyze` → "No issues found!"; `flutter test` → "All tests passed!" (template widget test).
- Not yet checked: an Android build (`flutter build apk`), because the container has no Android SDK. That is the first step of Phase 1; if it fails because of `material_ui`, fall back to the bundled library (still supported in 3.50) and record it here.

Conclusion: claim confirmed and compatible as far as can be checked without an Android build. D-2 stands.

## Assumptions
- A1. Faiz will create the Play Console account; account type (personal vs organization) is open (Q3).
- A2. No Firebase project, AdMob account or Play Console app exists yet (none was found or provided). Nothing in these docs claims otherwise.
- A3. Faiz has at least one physical Android phone for device testing; the cloud container has no Android emulator.
- A4. English (en) only at launch; spelling uses neutral/US English and avoids region-specific idioms and units.
- A5. KPI targets in PRD §6 are hypotheses.
- A6. Faiz (or someone Faiz chooses) reviews puzzle content; Claude can draft puzzles for review.
- A7. The GitHub repo is `saleleadsnet/brain-battle`, created by Faiz on 2026-12-19, and is **public** (confirmed via GitHub API 2026-12-19). Consequences: everything committed is world-readable, so real AdMob IDs, `config/*.json`, `google-services.json`, signing keys and any credentials must stay out of git (`.gitignore` already covers them; enable GitHub secret scanning and push protection); puzzle content in the repo is visible, which is acceptable because competitive puzzles are server-only (D-7); GitHub Actions standard runners are free for public repos.

## Open questions
Not blocking Phase 0. Q1 is answered; others by the phase noted.

| ID | Question | Needed by | Default if no answer |
|---|---|---|---|
| Q1 | Android package name / application ID (permanent once published) | **Answered 2026-12-19: `com.inodes.brainbattle`** (dev flavor: `com.inodes.brainbattle.dev`) | — |
| Q2 | Is a single global UTC reset acceptable? (US East players get new puzzles at 7 PM EST / 8 PM EDT.) | Phase 1 | Yes (D-5) |
| Q3 | Play Console account: personal (needs 12-tester/14-day closed test) or organization (needs D-U-N-S)? | Phase 5 | Personal |
| Q4 | Who reviews puzzle content, and is ~600 daily + 300 practice puzzles at launch OK, or start smaller (e.g. 60/category) and grow? | Phase 1 | Start 30/category in Phase 1, reach 120/category by Phase 5 |
| Q5 | Support/contact email to publish in the app and store listing (must not be a personal address you'd rather keep private) | Phase 5 | Placeholder until provided |
| Q6 | Brand: any existing logo/colour preferences, or should Phase 1 use the palette in UI_UX_SPEC.md? | Phase 1 | Use spec palette |

## Deferred features (not in v1)
Real-time multiplayer and live chat · social feed, public messaging, user-generated content · live AI puzzle generation · subscriptions, IAP, virtual currencies · tournaments · native ads, app-open ads · push notifications (strong v1.1 candidate for streak reminders) · iOS release · localisation · remote puzzle CMS/editor UI · avatars beyond a small bundled set · friend lists/follows.

## Phase 1 additions (2026-12-19)
Phase 0 text above is unchanged. These record what Phase 1 verified or had to decide inside the approved architecture.

### Verification: D-2 Android build (closes the open item above)
- Android SDK installed in the dev container (command-line tools 24.0 / package 17093898; Gradle auto-installed platform 36, build-tools 36.0.0, NDK 28.2.13676358, CMake 3.22.1).
- Throwaway `flutter create` app on Flutter 3.50.3 importing `package:material_ui/material_ui.dart` → `flutter build apk --debug` **succeeded** (AGP 9.3.1, Gradle 9.5.0, Kotlin 2.4.20, minSdk 24, targetSdk 36).
- The real app then built as debug (dev and prod flavors) and release (prod) APKs with `material_ui` 1.14.0.
- Conclusion: no fallback to the bundled Material library was needed. D-2 stands.

### New decisions (within approved scope)
| ID | Decision | Why |
|---|---|---|
| D-18 | Bundled font: **Nunito** (variable, SIL OFL 1.1, from google/fonts), licence in `app/assets/fonts/OFL.txt` | UI_UX_SPEC left Inter vs Nunito to Phase 1; Nunito is rounder/"playful" and 277 KB vs Inter's 877 KB |
| D-19 | Small colour-token adjustments for WCAG AA (see UI_UX_SPEC "Phase 1 contrast adjustments") | Spec requires AA; three spec values failed it. Checked by `test/app/contrast_test.dart` |
| D-20 | Flavors `dev` (`com.inodes.brainbattle.dev`, "Brain Battle Dev") and `prod` (`com.inodes.brainbattle`) via Android product flavors; label set with a manifest placeholder | ARCHITECTURE §4 flavors; AGP 9 disables `resValue` by default |
| D-21 | Content tools live in `app/tool/` (generator, validator) and authoring sources in `content/` | The tools import the app's pure-Dart domain code (validator, models), which is simplest from inside the app package; ARCHITECTURE §3 put them under `content/` |
| D-22 | Daily selection detail: pool sorted by id, shuffled with Mulberry32 seeded by the GDD's FNV-1a key, then filtered to the weekday band; pick `filtered[dayIndex mod filtered.length]` (Euclidean mod, so dates before 2027-01-01 work) | GDD §4 leaves the PRNG and filter order open; this is reproducible in TypeScript with `Math.imul` and is pinned by `shared-test-vectors/` (generated by an independent Python implementation) |
| D-23 | Reaction taps under 100 ms count as false starts | Anticipation, not reaction; same floor the server will apply (GDD §6.4) |
| D-24 | Resume keeps the elapsed answer time of the interrupted puzzle (saved every 2 s and on pause), so closing the app cannot reset a timer; a Memory display phase restarts but never re-shows symbols once answering began | GDD §6.2 fairness |
| D-25 | Onboarding card 3 says "Play anywhere" (offline) instead of "Challenge friends" | Friend challenges are Phase 2; Phase 1 must not promise a missing feature |
| D-26 | Phase 1 bank: 30 daily puzzles per category (150 total, difficulty spread 10/12/8 or 10/10/10), bank version `2026.12.0`; Practice pool not shipped yet | Q4 default; Practice mode is not in the Phase 1 scope |
| D-27 | Answer flow is select → Submit for every multiple-choice and tap puzzle | Prevents accidental taps from submitting; matches the AnswerOption "selected" state in the spec |

## Phase 1 final review (2026-12-19)
| ID | Decision | Why |
|---|---|---|
| D-28 | **Supersedes D-22.** Daily selection walks one list per UTC weekday group: Mon/Tue = difficulty 1, Wed/Thu = 2, Fri/Sat/Sun = 3 (each within the GDD band; fallback: band, then whole pool). Index = `groupOrdinal(d) mod list.length`, where `groupOrdinal` = days of that group since 2027-01-01 (floor division, so earlier dates work). Shared vectors regenerated by the Python reference | D-22 could pick the same puzzle on consecutive days (365-day simulation: 576 repeats within 14 days, minimum gap 1 day). D-28: 0 repeats within 14 days, minimum gap 16 days with 30 puzzles per category. Nothing is released, and sessions store puzzle IDs, so no saved progress changes. The Phase 3 TypeScript port must implement D-28 (the vectors pin it) |
| D-29 | Recording the fifth result completes the Daily 5 in the same transaction | Closing the app on the last feedback screen left a session at index 5 that resumed by replaying puzzle 5 and could add a sixth outcome |
| D-30 | The validator rejects two puzzles with the same category, prompt, content and answers in any pool | Caught an exact duplicate (mem-000003/mem-000008); also guarantees that Practice (Phase 2) cannot copy Daily puzzles |
| D-31 | Generated items are corrected through a small override table in `tool/generate_bank.dart` (each correction bumps `rev`) instead of reseeding | Keeps every other generated puzzle byte-identical |


## Phase 2 additions (2026-12-19)
Earlier entries are unchanged. These record choices made inside the approved Phase 2 scope (offline-first; no Firebase, AdMob, analytics, leaderboards, IAP or server scoring).

| ID | Decision | Why |
|---|---|---|
| D-32 | Practice puzzles ship in a **separate asset** `app/assets/puzzles/practice_v1.json` (`bankVersion` `practice-1.0`, `majorVersion` 1, ids `pmem/pnum/podd/plog/prea-NNNNNN`, `pool: practice`), 60 per category. Generated by `tool/generate_bank.dart` (logic items hand-written in `content/logic_practice_v1.json`) | GDD §2 "Practice pool ≥ 60 per category, separate". A separate file means the Daily bank and its selection vectors stay byte-identical, and the practice bank can grow on its own version line |
| D-33 | The loader and CI reject a Practice bank that shares an id **or content** with the Daily bank (`validateCrossBank`), and reject a non-practice puzzle in the practice file | "Never fill Practice with Daily puzzles" is enforced by code, not by convention |
| D-34 | Practice bank `majorVersion` (1–1023) plus per-puzzle `sinceMajor` (default 1). A challenge code of major *m* draws only from puzzles with `sinceMajor ≤ m`. Puzzles are only ever **added** with a higher `sinceMajor`; editing or removing one requires a new major | Keeps every existing challenge code pointing at the same five puzzles after content updates (tested by simulating a major-2 bank) |
| D-35 | Practice selection: least-played puzzles first (ties random), Mixed = one per category in random order, 5 puzzles per session | Players see every practice puzzle before repeats |
| D-36 | Hints (Practice only): Multiple choice rules out the last wrong option; Memory grid preselects the lowest star tile; Odd-One-Out names the row; Reaction has none. A hint sets that puzzle's speed bonus to 0 (GDD §5) | Deterministic, never reveals the full answer |
| D-37 | Retry (Practice only): one retry after a not-fully-correct answer; the answer stays hidden until "Show answer"; a retry scores without a speed bonus; first-try accuracy is what stats report | GDD §9 lists retry as a practice aid; hiding the answer keeps the retry meaningful |
| D-38 | Levels start at **level 0** (level 1 at 100 XP, `50·n·(n+1)`). Daily XP = score ÷ 10 per completed Daily (days after "today" ignored); Practice XP = 5 per answered practice puzzle, capped at 100 per UTC day. Challenge plays earn no XP | GDD §7 formula; level 0 avoids a free level. Challenges are not Practice, and their scores are unverified |
| D-39 | Achievements are computed from stored history (not counters), stored once per id (`achievements` table, id = stable string, `unlockedAt`, nullable `syncedAt` for Phase 3). Category Master counts **Daily** puzzles only; Perfect 5 = 5/5 fully correct; Night Owl 22:00–03:59 and Early Bird 05:00–07:59 device local time, from the Daily completion time | Rebuildable and idempotent; no duplicate unlocks; Daily-only mastery rewards the daily habit and keeps Practice (unlimited) from farming badges |
| D-40 | On start-up the app unlocks already-earned achievements silently (no banners); later unlocks show an in-app banner. No push notifications | Phase 1 players upgrading would otherwise get a burst of banners; push is a deferred feature |
| D-41 | Challenge code = CRC-4 (x⁴+x+1, init 0, MSB first over the 36 data bits), Crockford Base32, I/L→1, O→0, optional `BB` prefix, separators ignored. Selection: `Mulberry32(fnv1a32("bb-ch-v1|<major>|<seed>"))`, one puzzle per category in Daily order from the id-sorted practice pool. Pinned by `shared-test-vectors/challenge_codes_v1.json` (independent Python) | GDD §8.1 layout; same primitives as Daily selection, so the Phase 3 TypeScript port is straightforward. Measured: every single-bit error is caught; about 3% of single-character typos are not (4-bit checksum) |
| D-42 | Challenge rules: no hints or retries; the creator plays first, then shares "I scored N … BB-XXXX-XXXX"; the recipient may paste the whole message (code and claimed score extracted, scores > 1000 ignored); the claimed score is always labelled **Unverified**. Challenger unlocks when the creator shares or copies the message; Rival when a received challenge is finished | Fair comparison; never presents an offline score as verified |
| D-43 | No deep links in Phase 2 (code entry and paste only) | App Links need a domain and hosting we don't have offline; GDD §8.3 makes them optional. Firebase Dynamic Links is not used |
| D-44 | Result cards are Flutter widgets rendered to PNG on the device (1080×1350) and shared with `share_plus` 13 (image + text). "Save image" uses a small platform channel to Android MediaStore (`Pictures/Brain Battle`, Android 10+, no storage permission); on Android 7–9 the Save button is hidden and Share still works | One new dependency only (`share_plus`, flutter community, no network); saving without a gallery plugin and without storage permissions |
| D-45 | Drift schema v2 adds four tables (`play_sessions`, `play_results`, `challenges`, `achievements`); the migration only creates tables, never alters or drops Phase 1 tables. Verified with drift_dev's `SchemaVerifier` against exported v1/v2 schemas and a v1 database seeded with Daily history | "Never delete existing user progress" |
| D-46 | Onboarding text left as D-25 ("Play anywhere") | Still true, and changing it isn't needed for Phase 2 |

## Phase 2 final review additions (2026-12-19)
Made in Faiz's "Phase 2 Final Review, Required Fixes & Acceptance Preparation" brief. Earlier entries are unchanged; D-34's checksum is superseded for **new** codes only.

| ID | Decision | Why |
|---|---|---|
| D-47 | **Challenge code format version 2.** Same `BB-XXXX-XXXX` shape and alphabet. 40 bits = version (4) = 2 \| bank major (10) \| seed (21) \| check character (5). The check character makes Σ α^(i+1)·cᵢ = 0 over the 8 characters in GF(32) (α = 2, field polynomial x⁵+x²+1) | A single-character substitution adds α^(i+1)·e ≠ 0 to that sum, so **every** single-character substitution is detected, for every code (proved by the algebra and checked exhaustively: 8 positions × 31 error values, plus all two-position patterns, in `challenge_code_test.dart`). CRC-4 (v1) lets about 2.8% of single substitutions through as another valid code (measured: 21,180 of 744,000 substitutions over 3,000 random v1 codes). One seed bit is given up (2,097,152 seeds per bank major) |
| D-48 | New codes are **typo-safe by construction**: generation redraws the seed until no single substitution and no swap of neighbouring characters gives another valid code of *any* version. About 13% of draws are skipped | The check character alone cannot catch every neighbour swap; filtering at creation time does, for codes the app makes. Shown by 3,000 generated codes in tests and pinned by the `generator` block in `challenge_codes_v2.json` (20 codes, 3 skipped) |
| D-49 | **Version 1 codes stay valid forever.** The parser reads the top 4 bits: 1 → CRC-4 rules and 22-bit seed, 2 → GF(32) rules, anything else → "update the app (or check for a typo)". The app never creates v1 codes again. Saved challenges keep their stored code; the repository re-parses it, so a v1 challenge keeps its version | "Do not silently invalidate existing challenge codes." Nothing was released, but codes may have been shared from test builds |
| D-50 | Challenge selection key becomes `bb-ch-v<version>\|<major>\|<seed>`, so a v1 code still selects exactly the same five puzzles as before (pinned by `challenge_codes_v1.json`, whose codes and selections are byte-identical) | Existing codes must keep their puzzles; putting the version in the key keeps v1 and v2 seed spaces apart |
| D-51 | Pasted messages: the code-shaped part is parsed (so a typo gets "doesn't look right", not "wrong length"); if the one-line field joined the message's lines, the code is still found inside a message | Defects found in the review (see PHASE2_REPORT §18) |
| D-52 | An abandoned (replaced) Practice or challenge session opened by its address shows "This session was replaced by a newer one." | It used to show the completed state and send the player to a summary that could not load |
| D-53 | Faiz's nine puzzle decisions applied through override tables in `tool/generate_bank.dart` and `content/logic_v1.json` (IDs kept, `rev` 2). Number labels: num-000013 → 1, num-000027 → 1 (relabelled rather than redesigned: it is one times-table fact, like num-000009 at difficulty 1), num-000005 → 2 and num-000011 → 1 (swapped). Daily Number Logic is now 12/11/7 by difficulty | Keeps every other Daily puzzle and the whole Practice bank byte-identical. With 7 hard Number items the D-28 minimum repeat gap is 15 days (was 16), still above 14 |
| D-54 | The validator rejects two **Daily** odd-one-out puzzles with the same tiles where only the odd tile moved. Not applied to Practice, which has such near-repeats among its rotation items (reported for Faiz's decision) | Catches the kind of near-duplicate Faiz flagged (odd-000004/010, 016/020) automatically |
| D-55 | A Practice retry stores the better of both attempts: the more correct answer with the higher score (amends D-37) | A retry has no speed bonus, so a perfect retry (100) used to replace a fast partial answer worth more (e.g. 166) |
| D-56 | Drift schema v3 adds `play_sessions.current_hint_used`, set with the hint and cleared when the session advances | Leaving after a hint and resuming used to give the speed bonus back |
| D-57 | The score a friend sends back has its own wording ("I scored N on your Brain Battle challenge BB-…"). A player's own message, recognised by its wording and score, is never stored as the friend's score. One friend score is kept per challenge; a different one asks "Keep / Use" | The creator's own message used to count as the friend's score, and a second friend's score was dropped while the app said it was added |
| D-58 | Unfinished challenges with different codes stay resumable side by side; only a new play of the same code replaces the old one. Practice still keeps one unfinished session | Starting friend B's challenge used to discard the saved answers of friend A's, although the Leave dialog promises they are kept |

## Phase 2 final acceptance additions (2026-12-21)

| ID | Decision | Why |
|---|---|---|
| D-59 | `pause()` in the Daily and Practice/challenge controllers is ignored while an answer is being saved | The timer has already stopped, and saving its value then wrote it onto the next puzzle (PHASE2_REPORT §19.3) |
| D-60 | CI builds all three APK variants (dev debug, prod debug, prod release), checks package id and name, and fails if the release APK asks for INTERNET | The release build and "fully offline" were only checked by hand. **Phase 3 must change the INTERNET check on purpose**, because Firebase needs the network |
| D-61 | The owner's phone test is recorded as "Owner Physical Device Smoke Test: PASS (owner-reported)"; unconfirmed phone checks stay NOT RUN | Keeps reported and verified results apart |

**Daily content gap:** 150 of 600; 450 to add before final release. Not generated in Phase 2.

## Phase 3 additions (2026-12-21)

| ID | Decision | Why |
|---|---|---|
| D-62 | Owner: Phase 2 approved and PR #3 merged; sign-in stays Google only (closes Q8) | Decision cards answered 2026-12-21 |
| D-63 | Puzzles are handed out one at a time, and each answer is locked and graded on arrival (`submitAnswer`) | The Phase 0 design let a client read all five puzzles before any clock ran, and claim 1 ms answers (PHASE3_PLAN C1, C2) |
| D-64 | Verified play never shows the right answer | One guest account could collect answers for another (C4) |
| D-65 | One Daily per UTC day, online or offline. Online is offered first; "Play offline instead" gives other puzzles and an unranked result | One streak, no second try at the ranked set |
| D-66 | A finished day never changes in the account: the first result stays, except that verified replaces offline. The phone keeps its own results and shows account days next to them | There is no "newer" copy that an older one could overwrite; every sync can be repeated |
| D-67 | If the last reply is lost, the result shows "Verifying…" and is confirmed later with the same key. If the server refuses for good, it stays as an offline result | No lost or doubled results |
| D-68 | Drift schema v4 only adds columns and tables | Phase 1 and 2 data stay untouched |
| D-69 | A guest who picks a Google account that already exists is asked first; the guest's server account is then deleted, the phone's progress is kept and merged | One person should not be on the board twice |
| D-70 | Verified challenge codes start with G–Z and use their own message; offline challenges keep "unverified" everywhere | The two can never be mixed up |
| D-71 | A build without Firebase settings has no online features at all. Settings come from a git-ignored file through `--dart-define-from-file`; `google-services.json` is not used | Public repository; the CI APK stays usable |
| D-72 | Not built: clean-up of inactive guest accounts, settings sync, a total-time cap on Reaction | Small value now; listed as residual risks in PHASE3_REPORT |
| D-73 | CI compares the release APK's permissions with an exact list and refuses plain HTTP (replaces the INTERNET check of D-60) | A plugin can't add a permission unnoticed. The list: INTERNET and ACCESS_NETWORK_STATE (online play); USE_BIOMETRIC, USE_FINGERPRINT, WAKE_LOCK, `c2dm.permission.RECEIVE`, READ_GSERVICES, added by Google's sign-in and Firebase libraries. None of them shows the player a question, and the app itself uses only the first two. The last five are kept because removing them can't be tried without a phone |

## Phase 3 final review (2026-12-22)

| ID | Decision | Why |
|---|---|---|
| D-74 | Tests compare every Firestore query with `firestore.indexes.json` | The index for the own rank was missing. The emulator answers such queries, production refuses them |
| D-75 | The Android build refuses Firebase settings that don't belong to the flavor: dev needs a project with `dev` in its id, prod must not have one, a production project only in release builds, an emulator address only in dev debug. Settings must be complete | A production app with debug App Check or an emulator can't be built by mistake |
| D-76 | The pool import recognises test puzzles by content, refuses real puzzles in a file Git could commit, and needs `--production <id>` for production. CI searches the whole history and the APKs | The old check looked at the id prefix and version only |
| D-77 | Repeated and refused play requests count against a limit of 120 an hour | They were the only calls nothing bounded |
| D-78 | App Check for Firestore is enforced as soon as the first phone works | Anyone can become a guest with the public API key, and Firestore reads have no spend cap |
| D-79 | `firebase/dev.mjs` sets up, deploys and verifies the development project only. There is no production command | One wrong project id would be a production deployment |
| D-80 | Days a phone sends from the future are left out instead of failing the whole sync, and stay marked as not synced | One wrong clock blocked all other days |

### Open questions
| ID | Question | Default if no answer |
|---|---|---|
| Q9 | Who creates the Firebase projects (dev and prod) and enables Blaze billing? | Faiz creates them with docs/PHASE3_SETUP.md; until then only emulators are used |
| Q10 | Who writes the real competitive puzzle pool, and where is it kept? It can't be in this public repository. Plan and numbers: COMPETITIVE_CONTENT_PLAN (300 recommended) | Production stays without a pool, so players get the offline Daily |
