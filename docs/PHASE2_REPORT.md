# Phase 2 Report – Retention and Sharing (offline)

**Date:** 2026-12-19 · **Branch:** `claude/phase-2-retention-sharing` (from `main` `6291130`) · **PR:** #3 against `main`, **not merged** (awaiting Faiz's approval; **latest status: final acceptance in §19**) · **Device testing:** Owner Physical Device Smoke Test PASS (owner-reported, 2026-12-21); detailed phone checks still open (§19.6)

Phase 2 stays offline-first: no Firebase, AdMob, analytics, leaderboards, cloud sync, IAP, subscriptions or server scoring were added.

## 1. Features implemented
| Feature | What works | Status |
|---|---|---|
| **Practice Mode** | Unlimited 5-puzzle sessions per category or Mixed (one per category); separate 300-puzzle Practice bank; least-played puzzles first; hints (speed bonus → 0); one retry per missed puzzle (answer hidden until "Show answer"); resume after kill; summary (score, first-try accuracy, time, per-puzzle hint/retry); history and per-category stats; Practice XP shown against the 100/day cap | PASS (automated) |
| **Isolation** | Practice never writes Daily tables, never changes streak, Brain Score or Daily achievements; never uses Daily puzzles (enforced by loader, validator and tests) | PASS |
| **Achievements** | All 16 GDD achievements (First Daily, Perfect 5, Speed Demon ≥ 900, 3/7/30/100-day streak, 5 × Category Master, Challenger, Rival, Night Owl, Early Bird); computed from stored history; unlocked once (primary key); progress bars for locked ones; in-app banner with "View"; silent unlock of past achievements on first launch after update; `synced_at` column ready for Phase 3 | PASS |
| **Streak and progression** | Phase 1 UTC streak rules unchanged; adds best streak, days to next freeze, dates a freeze covered; freezes 1 per 7 days, max 2, automatic, never purchasable; XP = Daily score ÷ 10 + 5 per Practice puzzle (≤ 100/day); level n at 50·n·(n+1) XP (start at level 0); Profile screen with level/XP (Daily and Practice XP separate), streak, freezes with explanation, Brain Score, Daily stats, achievements, Practice stats | PASS |
| **Result cards** | Real PNG (1080×1350) rendered on the phone from stored results only: branding, score, accuracy, streak (Daily only), date, challenge line; light/dark choice; Android share sheet via `share_plus`; "Save image" to Pictures/Brain Battle on Android 10+; cancel and failure messages | PASS (automated) · NEEDS MANUAL TESTING (share sheet, gallery) |
| **Friend challenges** | Create a code (creator plays first), share/copy "I scored N … BB-XXXX-XXXX", enter or paste a code (whole message accepted), checksum/version/length/character errors explained, "update needed" for newer banks, same five Practice puzzles on every device, comparison with the friend's score labelled **Unverified**, local history | PASS |
| Deep links (optional) | Not built (D-43); code entry/paste is the path | NOT APPLICABLE |

## 2. Screens and navigation
Home gains a profile icon and a "More ways to play" card (Practice, Challenge a friend, Achievements). New routes (go_router): `/practice`, `/play/:id` (Practice or challenge play), `/practice/summary/:id`, `/challenges`, `/challenges/:code`, `/achievements`, `/profile`. Results gains "Share result". Share preview opens as a full-screen dialog. Screenshots: `docs/phase2-screens.png` (contact sheet) and 17 full-size PNGs in the project files under `brain-battle/phase2-screenshots/` (Linux desktop build, real fonts, 412×892 dp at 2×): Home light/dark, Practice, intro, hint, feedback with hint, retry offer, summary, share preview light/dark, Challenges, received challenge with unverified score, bad code error, Achievements light/dark, Profile light/dark.

## 3. Architecture changes
- New pure-Dart domain modules: `practice.dart`, `hints.dart`, `challenge_code.dart`, `challenge_selection.dart`, `achievements.dart`; `progression.dart` extended (best streak, freeze details, XP/levels). No Flutter imports in `lib/domain/`.
- New repositories: `PlayRepository`, `ChallengeRepository`, `AchievementRepository`. `PlayController` (Riverpod `AsyncNotifier` family by play id) runs Practice and challenge plays; Daily keeps its own controller (unchanged rules).
- `ShareService` interface (platform implementation + fake in tests); card renderer behind a provider so widget tests don't need real image encoding (a separate test renders real PNGs).
- Android: `MainActivity.kt` adds a MethodChannel `com.inodes.brainbattle/gallery` (MediaStore insert with `IS_PENDING`, Android 10+, no permissions).
- Decisions recorded as D-32 to D-46 in `docs/DECISIONS.md`; ARCHITECTURE §4.1 (schema) and GDD §7/§8 notes updated.

## 4. Database schema and migration
*First delivery. The current schema is v3 (D-56): one added column, `play_sessions.current_hint_used`; see §19.4.*

Drift `schemaVersion` 1 → **2**. Added tables `play_sessions`, `play_results`, `challenges`, `achievements` (ARCHITECTURE §4.1). The upgrade only creates tables; Phase 1 tables are untouched (D-45). Exported schema `app/drift_schemas/drift_schema_v2.json`; generated test helpers in `app/test/generated_migrations/`. `test/data/migration_test.dart` (a) validates v1 → v2 against the exported schema with `SchemaVerifier`, and (b) seeds a v1 database with 3 completed Dailies and one unfinished Daily, upgrades, and checks every score, result and the resume point survive and that achievements unlock from that history.

## 5. Practice bank size and validation
`app/assets/puzzles/practice_v1.json`: **300 puzzles, 60 per category, difficulty 20/20/20 each**, `bankVersion` `practice-1.0`, `majorVersion` 1. Memory, Number Logic, Odd-One-Out and Reaction are generated by `tool/generate_bank.dart` (dedupes content across both banks); the 60 Logical Reasoning items are hand-written in `content/logic_practice_v1.json`. All 20 new Number Logic answers and all 60 logic items were solved by hand. `dart run tool/validate_bank.dart` validates both banks and the cross-bank rule (no shared ids or content). `every_puzzle_test` plays all 300 Practice puzzles (and the 150 Daily) through the real UI. One Practice item that resembled Daily `log-000006` was replaced. Missing-sign Number Logic items share a template with Daily ones (different numbers) by design. Human review of Practice difficulty labels is still advised.

## 6. Challenge-code implementation
40-bit payload = version (4) | bank major (10) | seed (22) | CRC-4 (4), written as 8 Crockford Base32 characters and shown as `BB-XXXX-XXXX`. CRC-4 uses x⁴+x+1, init 0, MSB first over the 36 data bits. Parsing upper-cases, drops spaces/dashes/underscores and an optional `BB` prefix, maps I/L→1 and O→0, then checks length, alphabet, checksum and version in that order, each with its own message. Selection uses `Mulberry32(fnv1a32("bb-ch-v1|<major>|<seed>"))` and picks one puzzle per category (Daily order) from the id-sorted Practice pool limited to `sinceMajor ≤ major` (D-34, D-41). `shared-test-vectors/challenge_codes_v1.json` is produced by an independent Python implementation (encode, parse incl. errors, and puzzle selection) and checked by Dart tests and CI, ready for the Phase 3 TypeScript port. Codes and scores are **not tamper-proof**: anyone can edit the score in a message, which is why it is shown as "Unverified".

**Superseded for new codes by format version 2 in the final review (§18.4, DECISIONS D-47 to D-50).** The description above is format version 1, which is still accepted.

## 7. Dependency changes
Added `share_plus ^13.3.1` (resolved 13.3.1; publisher fluttercommunity.dev; no network use). Transitive additions: `cross_file`, `share_plus_platform_interface`, `url_launcher_*` platform packages (pulled by share_plus; not used by the app). No other new dependencies; saving to the gallery uses a ~40-line platform channel instead of a plugin. The release APK still has **no INTERNET permission**; share_plus adds a `FileProvider` (`com.inodes.brainbattle.flutter.share_provider`) for sharing the image.

## 8. Commands
From `app/`:
```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
dart run tool/validate_bank.dart
dart run tool/generate_bank.dart          # then: git diff --exit-code assets/puzzles
python3 -I ../shared-test-vectors/generate_vectors.py   # then: git diff --exit-code ../shared-test-vectors
flutter build apk --debug --flavor dev
flutter build apk --debug --flavor prod
flutter build apk --release --flavor prod
flutter run --flavor dev                  # on a phone
flutter test integration_test --flavor dev   # on a phone/emulator
```

## 9. Test results (actually run, 2026-12-19)
*First delivery. The final review's results are in §18.6.*

| Gate | Result |
|---|---|
| `flutter analyze --fatal-infos` | **No issues found** |
| `flutter test` | **619 passed, 0 failed** (249 Phase 1 tests unchanged and passing; 450 of the total are per-puzzle playability tests for 150 Daily + 300 Practice) |
| Coverage (`flutter test --coverage`) | `lib/domain` 91.1% lines, `lib/data` 82.5%, `lib/features` 88.2% |
| `validate_bank.dart` | OK: Daily 150 (30/category), Practice 300 (60/category), no shared ids or content |
| Generator reproducible | No diff |
| Shared vectors (incl. new challenge vectors) | No diff |
| Integration tests on **Linux desktop** (xvfb) | 3 passed (2 Phase 1 flows + Mixed Practice flow). Not run on Android |

New test files: `test/domain/challenge_code_test.dart` (vectors, round trip over 2,000 random codes, all 40 single-bit errors detected, normalisation, error reasons, future version, share-text parsing), `test/domain/practice_and_challenge_test.dart` (60/category, no Daily ids or content, loader rejects copied Daily puzzle, category/Mixed selection, least-played order, XP cap, hints never remove the answer, hint → no speed bonus, challenge vectors, determinism over 500 codes, outdated bank, later-major puzzles never change old codes), `test/domain/achievements_test.dart`, extended `test/domain/progression_test.dart` (best streak, freeze countdown, freeze dates, 3 missed days, levels, XP), `test/data/phase2_repositories_test.dart` (resume, abandon, duplicate writes ignored, retry once, stats and XP cap by UTC day, challenges earn no XP, **Practice leaves Daily scores/streak/Brain Score unchanged**, claimed score handling, Challenger/Rival, unlock once, Practice never unlocks Daily achievements), `test/data/migration_test.dart`, `test/features/phase2_flow_test.dart` (Practice flow and restart, hint and retry, challenge create/copy, enter code with errors/outdated bank/unverified score, share success/cancel/failure/save, achievements/profile, background → pause), `test/features/result_card_test.dart` (real PNG in light and dark, content shown, no streak on Practice/challenge cards). Test coverage was not reduced anywhere.

## 10. Android builds
| APK | Result |
|---|---|
| `app-dev-debug.apk` | Built · `com.inodes.brainbattle.dev` · "Brain Battle Dev" |
| `app-prod-debug.apk` | Built · `com.inodes.brainbattle` · "Brain Battle" |
| `app-prod-release.apk` | Built · 60.7 MB · minSdk 24 · targetSdk 36 · no INTERNET permission (debug-signed; Play signing is Phase 5) |

Checked with `aapt2 dump badging`. CI (`.github/workflows/ci.yml`) now also checks that `practice_v1.json` is regenerated identically; the PR's CI result is linked in the PR.

## 11. Bugs found and limitations
Bugs found by the new tests and fixed before the PR: Profile freeze title overflowed on narrow screens/large text; copying a challenge with no clipboard access threw instead of explaining; a Practice item too close to a Daily one.

Known limitations:
1. Owner smoke test on a real phone passed (2026-12-21, owner-reported); share sheet, gallery save, TalkBack and lifecycle are not individually confirmed – see §19.6.
2. Offline challenge scores are self-reported and can be edited by anyone; shown as "Unverified". Verified challenges are Phase 3.
3. ~~A 4-bit checksum misses about 3% of single-character typos.~~ Fixed in the final review: new codes (format v2) detect every single-character substitution (§18.4). Old v1 codes keep the CRC-4 behaviour.
4. Achievements unlocked before this update are dated at first launch of Phase 2, not at the original play.
5. Only one unfinished Practice session is kept; starting a new one abandons the old one (its answered puzzles still count for stats). Unfinished challenges are kept per code (D-58).
6. Reaction trials and Memory display restart on resume (as in Phase 1).
7. "Save image" only on Android 10+; older phones use Share.
8. No deep links (code entry/paste only).
9. Daily pool is still 30/category (launch target 120/category; see the Phase 1 acceptance report §7).

## 12. Security and privacy review
- No network code, accounts, analytics, ads or third-party services; release APK has no INTERNET permission. Everything is stored in the app's private database.
- Shared images and text contain only score, accuracy, streak, date, mode and code: no name, device ID or account.
- Saved images go to the user's Pictures via MediaStore (scoped; no storage permission). Shared files go through share_plus's FileProvider from the app cache.
- Challenge input is parsed with strict length/alphabet checks; claimed scores outside 0–1000 are ignored; nothing from a pasted message is executed or opened.
- Codes never reveal Daily puzzles (Practice pool only, enforced by tests). Offline results are never presented as verified.
- No secrets committed (public repo).

## 13. Manual Android test instructions (about 15 minutes, needs Faiz's phone)
Install: `cd app && flutter run --flavor dev`, or `flutter build apk --debug --flavor dev` and install `build/app/outputs/flutter-apk/app-dev-debug.apk`. If Phase 1 dev was installed, install over it to test the upgrade.

1. **Upgrade:** with Phase 1 data on the phone, install this build. Home still shows your streak and Brain Score; Achievements already shows earned badges (no flood of banners).
2. **Practice:** Home → Practice → Logical Reasoning. Use the bulb hint on one puzzle (one option disabled, "+100" and "Hint used" note). Answer one wrongly → "Try again" → answer right. Finish → Summary shows first-try accuracy and Practice XP.
3. **Isolation:** after Practice, Home streak and Brain Score did not change.
4. **Resume:** start Mixed Practice, answer 1 puzzle, swipe the app away, reopen → Practice → "Continue".
5. **Share:** Summary → Share result → switch Light/Dark → Share → pick WhatsApp/Messages; cancel once (message "Sharing cancelled"). Tap "Save image" → check Photos/Gallery → Pictures/Brain Battle.
6. **Daily share:** finish the Daily 5 → Results → Share result: card shows score, accuracy, streak and date.
7. **Challenge (two phones if possible):** Challenge a friend → Create → play 5 → Send to a friend. On phone 2 paste the whole message → the friend score shows "Unverified" → play → see the comparison. Same five puzzles on both phones.
8. **Code errors:** type `BB-1234` (length message), change one character of a real code (usually "doesn't look right").
9. **Achievements:** after the Daily, a banner appears for new badges; Achievements screen shows progress bars.
10. **Profile:** level, XP split (Daily/Practice), freezes explanation.
11. **Accessibility:** largest font size and TalkBack on Practice, Challenge and Profile screens.
12. **Offline:** airplane mode for all of the above.

## 14. Content readiness and remaining puzzle gaps
Practice: 300/300 target met (60 per category). Daily: 150 of 600 (gap 450; recommended for Phases 3–4, before the Phase 5 closed test). Details in `docs/PHASE1_FINAL_ACCEPTANCE_REPORT.md` §7. Subjective Daily items awaiting Faiz: same report §5.

## 15. Phase 2 acceptance checklist
| Requirement | Status |
|---|---|
| Practice: unlimited, per category and Mixed | PASS |
| Separate Practice bank, never Daily puzzles, ≥ 60/category | PASS |
| Practice doesn't affect streak, Brain Score, competitive scores | PASS |
| Practice stats, summary, save and resume | PASS |
| Hints; hint sets speed bonus to 0; retry | PASS |
| Practice XP 5/puzzle, cap 100/day | PASS |
| 16 achievements, unlocked once, progress, screen, unlock feedback, sync-ready | PASS |
| Streak rules preserved; freezes 1/7 days, max 2, automatic, not purchasable | PASS |
| XP, levels (cosmetic), Brain Score = last 7 Dailies | PASS |
| Profile/progress screen | PASS |
| Result card image (light/dark), share sheet, save, failure handling | PASS (automated) · NEEDS MANUAL TESTING (Android share sheet and gallery) |
| Challenge codes (format, checksum, version), create/enter/paste | PASS |
| Same code → same puzzles (shared vectors) | PASS |
| Practice-only challenges; outdated bank handled; creator score "Unverified" | PASS |
| Additive DB migration, Phase 1 data preserved, tested | PASS |
| Business logic outside widgets; Phase 3 TS compatibility (vectors) | PASS |
| Light/dark, responsive, accessible | PASS (automated, screenshots) · NEEDS MANUAL TESTING (TalkBack, real phones) |
| Analyzer clean, all tests pass, bank validation, APK builds | PASS |
| CI on the PR | See PR (checked before handover) |
| On-device testing | NEEDS MANUAL TESTING |
| No Firebase/AdMob/analytics/leaderboards/IAP/sync | PASS |

## 16. Phase 3 dependencies
- Port challenge codes and selection to TypeScript using `challenge_codes_v1.json` and `challenge_codes_v2.json` (a reference verifier already exists in `shared-test-vectors/ts/`); server challenges (GDD §8.2) can reuse the Practice pool and `sinceMajor` rule.
- Sync `achievements` (stable ids, `synced_at`) and Practice/XP totals if wanted; decide whether XP should become server-derived.
- Verified Daily scores will make Speed Demon/Perfect 5 trustworthy for leaderboards; offline ones stay local.
- Optional App Links once a domain/hosting exists (D-43).
- Daily content expansion plan (Phase 1 acceptance report §7).

## 17. GitHub
Branch `claude/phase-2-retention-sharing`; logical commits (practice bank → domain → database → screens → content expansion → vectors → tests/CI → e2e/screenshots → docs). PR against `main`, **not merged**. Phase 3 not started.

## 18. Final Independent Review and Acceptance Preparation
*Added 2026-12-19 for Faiz's brief "Phase 2 Final Review, Required Fixes & Acceptance Preparation". Statuses: PASS, FIXED, NOT RUN, NEEDS MY DECISION (Faiz), BLOCKED.*

### 18.1 Scope and method
The whole PR #3 diff against `main` (`6291130`) was re-read: Practice and its 300-puzzle pool, hints and retry, the XP cap, achievements, profile and levels, freezes, Brain Score isolation, result images and sharing, challenges, challenge history and persistence, and the v1→v2 migration. Each area was checked for data loss, wrong scoring, duplicate selection, session corruption, timer and lifecycle problems, accessibility and overflow. Findings were confirmed with a failing test before being fixed.

Phase 1 regression: **all 249 original Phase 1 tests from `main`, unmodified, pass against the Phase 2 code** (run separately from `main`'s `app/test` folder). Outcome: **PASS**.

Daily never reaches Practice or challenges: Practice and challenge selection read only `practice_v1.json`; the loader, the validator and CI reject a Practice bank that shares an id or content with the Daily bank; tests check all 300 Practice puzzles and 500 random challenge codes. **PASS**.

### 18.2 Defects found and fixed
| # | Severity | Defect | Fix | Status |
|---|---|---|---|---|
| R1 | Medium | A pasted share message whose code had a typo said "wrong length" or "invalid character" (the whole message was parsed), which hides the real problem | The code-shaped part of a message is parsed on its own, so a typo gets "That code doesn't look right" | FIXED (test: "a typo inside a pasted message gives the specific error") |
| R2 | Medium | A pasted message whose line break was dropped by the one-line field ("…BB-XXXX-XXXXOpen Brain Battle…") was rejected | The code is still found inside a message; a bare code with an extra character still says "wrong length" | FIXED (unit tests + the challenge widget test) |
| R3 | Low | Opening a Practice/challenge session that had been replaced by a newer one showed it as finished and sent the player to a summary that could not load | Shows "This session was replaced by a newer one." | FIXED (widget test fails without the fix) |
| R4 | Low | Saved challenges were rebuilt as format-1 codes only | The stored canonical code is re-parsed, so it keeps its own format version | FIXED (needed for 18.4; test: "a saved version-1 challenge still loads") |
| R5 | Improvement | ~2.8% of single-character typos in a v1 code open another valid challenge | Challenge code format v2 (18.4) | FIXED for new codes |

Reviewed with no defect found: Practice timing, checkpoints and resume; hint and retry remove the speed bonus; one retry per puzzle; the lifecycle pause; XP cap of 100 per UTC day; Practice and challenges never change Daily scores, the streak or the Brain Score; achievements unlock once; freezes; challenge history persistence. Achievement stats count every completed Daily, including ones dated after "today" if the phone's clock was moved back; those are real plays, unlocks are permanent anyway, and the streak is bounded by today as before, so this is intended behaviour, not a defect. No overflow was found in a new automated pass over every Phase 2 screen at **2.0 text scale** on 360×640 and 480×1000 (Practice with a wrong answer and "show answer", summary, share sheet, challenges, profile, achievements).

### 18.3 The nine puzzle decisions
All nine applied as decided; details and evidence are in `docs/PHASE1_FINAL_ACCEPTANCE_REPORT.md` §5. Summary: log-000019 reworded; log-000017 states the shared parents; num-000013 → 1; num-000027 relabelled 3 → 1 after reassessment (one times-table fact, like num-000009); num-000005 and num-000011 labels swapped; mem-000014/017/022/029 now ask the 3rd/4th/3rd/4th symbol; odd-000010 and odd-000020 replaced with new tiles (heart among hexagons; 2 hearts among 3s); Reaction labels kept. IDs preserved, `rev` 2 on each changed puzzle, no duplicates, every other puzzle and the whole Practice bank byte-identical. A new validator rule (D-54) rejects Daily odd-one-out near-repeats, with tests. Status: **FIXED**.

Other flagged content, not in the nine (NEEDS MY DECISION): Practice odd-one-out near-repeats (5 inside Practice, 9 against Daily, mostly rotation puzzles); Practice "missing sign" items share the Daily template; Practice difficulty labels have no human review yet. Changing Practice content would change which puzzles existing challenge codes show, so nothing was changed.

### 18.4 Challenge code format v2
- **Format:** still `BB-XXXX-XXXX`, 8 Crockford Base32 characters. 40 bits = version (4) = **2** | bank major (10) | seed (21) | **check character** (5). The check character makes Σ α^(i+1)·cᵢ = 0 over the 8 characters in GF(32) (α = 2, polynomial x⁵+x²+1). D-47.
- **Typo detection, as tested:**
  - Every single-character substitution, at any position, in **any** v2 code: detected. This follows from the algebra (an error e at position i changes the sum by α^(i+1)·e ≠ 0), and the test checks it exhaustively for all 8 positions × 31 error values. It also checks 3,000 generated codes × every substitution (744,000 cases), all rejected.
  - Swapping two neighbouring characters: detected for every code **the app creates**, because generation skips seeds where a swap (or a substitution) gives another valid code of any version (D-48; about 13% of draws skipped). Checked on the same 3,000 codes. Not guaranteed for hand-made v2 codes.
  - Missing or extra characters: rejected as "wrong length" (all positions, 3,000 codes).
  - Two or more wrong characters: **not** guaranteed; most are caught, some can form another valid code. No claim of perfect typo detection is made.
  - Lowercase, spaces, dashes, underscores and the `BB` prefix are accepted; I/L read as 1 and O as 0.
- **Backward compatibility (D-49, D-50):** v1 codes (CRC-4, 22-bit seed) are still accepted forever and select **exactly the same five puzzles** as before (`challenge_codes_v1.json` codes and selections are byte-identical). The app only creates v2 codes. Saved challenges keep their code. Unknown versions say "check for a typo, or update the app". Version 2 codes start with 4 or 5; v1 codes start with 2 or 3, so both are easy to tell apart. No database migration was needed.
- **Vectors:** `shared-test-vectors/challenge_codes_v2.json` (10 codes, 17 parse cases including errors, v1 codes, an unsupported version and a swap, 20 generated codes with 3 skipped, and selections) is produced by the independent Python reference. A second independent implementation in TypeScript (`shared-test-vectors/ts/verify_challenge_codes.ts`, Node 22, no dependencies) checks both vector files: **59 checks match**, now run in CI. Dart tests check the same files. Dart/Python/TypeScript compatibility: **PASS**.

### 18.5 Data safety
| Check | Evidence | Status |
|---|---|---|
| Phase 1 progress preserved; migration v1 → latest (v2) | `migration_test.dart`: schema matches the exported v2 schema; a real Phase 1 (v1) database upgraded keeps every completed Daily and its scores (the source of the streak and Brain Score) and an unfinished Daily at its exact position and time; earned achievements are back-filled once | PASS |
| Interruptions and restarts | Repository resume tests; widget tests "leaving mid-session and coming back resumes it" and background pause; Linux e2e "leaving at puzzle 3 and relaunching resumes at puzzle 3" | PASS (automated) · on-device NOT RUN |
| Practice and challenges never touch streak or Brain Score | "Practice never changes Daily scores, streak or Brain Score"; challenge plays earn no Practice XP | PASS |
| XP cap 100 per UTC day | "stats, play counts and the 100 XP daily cap" | PASS |
| Hints and retries give no speed bonus | Domain and widget tests | PASS |
| Claimed scores are unverified | Shown as "Unverified"; scores over 1000 ignored | PASS |
| Business logic outside widgets | `lib/domain` has no Flutter imports | PASS |
| Offline-first; no Firebase, AdMob, analytics, sync, IAP | No network code; release APK has no INTERNET permission | PASS |

### 18.6 Test results (actually run, 2026-12-19, at the final commit)
| Gate | Result |
|---|---|
| `flutter test` | **641 passed, 0 failed** (was 619). Includes 450 per-puzzle playability tests, 26 challenge-code tests, 23 validator tests, 19 Practice/challenge tests, 13 Phase 2 repository tests, 2 migration tests, 11 Phase 2 widget flow tests |
| Phase 1 regression (main's 249 tests, unmodified) | **249 passed** |
| `flutter analyze --fatal-infos` | **No issues found** |
| `validate_bank.dart` | OK: Daily 150, Practice 300, no shared ids or content |
| Generator reproducible / Python vectors / TypeScript verifier | No diff / no diff / 59 checks OK |
| Integration tests on **Linux desktop** (xvfb) | **3 passed** (2 Phase 1 flows, Mixed Practice). Android NOT RUN (no emulator: no KVM here) |
| Coverage | NOT RUN again (last measured at first delivery, §9) |
| APKs (`aapt2 dump badging`) | dev debug `com.inodes.brainbattle.dev` "Brain Battle Dev"; prod debug `com.inodes.brainbattle`; prod release 60.7 MB, minSdk 24, targetSdk 36, **no INTERNET permission** |
| Physical device tests | **NOT RUN** (no phone or emulator; checklist below) |

### 18.7 Remaining limitations
1. Nothing tested on a real Android phone (share sheet, gallery save, TalkBack, lifecycle, upgrade over a Phase 1 install).
2. Offline scores are self-reported and unverified (by design until Phase 3).
3. Multi-character typos in a challenge code can still form another valid code; v1 codes keep CRC-4 (~2.8% of single typos pass).
4. Daily pool is 150 of 600 (gap 450, see 18.9).
5. Items 4–8 of §11 are unchanged.

### 18.8 Manual phone checklist
§13 still applies, plus: (a) create a challenge and check its code starts with 4 or 5; (b) enter a code with one character changed → "That code doesn't look right"; (c) paste a whole share message from WhatsApp → the code and "Unverified" score appear; (d) play the four reworded/relabelled Daily puzzles when they come up (no action needed).

### 18.9 Daily content gap (Part G)
Daily has 30 puzzles per category (150); the launch target is 120 per category (600): a gap of **450**. Not generated now. Planned for Phases 3–4, finished before the Phase 5 closed test, and recorded in `docs/COST_AND_RELEASE_PLAN.md` §5. The Daily and Practice pools stay separate (separate files, validator rule D-33).

### 18.10 Known issues needing Faiz's decision
1. Practice near-repeats and difficulty review (18.3).
2. Merge PR #3 after phone testing, or before. Phase 3 has not been started.

## 19. Final Acceptance Review (2026-12-21)
*For Faiz's brief "Phase 2 Final Acceptance Review + Phase 3 Development", Part 1. Statuses: PASS, FIXED, NOT RUN, NEEDS OWNER DECISION, BLOCKED. This section replaces older statuses above where they differ.*

### 19.1 Owner's phone test
**Owner Physical Device Smoke Test: PASS (owner-reported, 2026-12-21).** Faiz ran the app on a physical Android phone: it runs correctly and no obvious functional problem was found. The test build handed over was the dev debug APK of commit `dfc4154`. Claude has not tested on a physical device. The fixes in §19.3 are newer than that build.

### 19.2 Checklist
| Area | Status | Evidence |
|---|---|---|
| Practice mode and its separate 300-puzzle pool | PASS | `practice_and_challenge_test`, `every_puzzle_test`, bank validator |
| Practice hints, retry, resume | PASS | `phase2_flow_test`, `phase2_repositories_test` (hint survives leaving; a retry never costs points) |
| Daily and Practice isolation | PASS | Loader and validator reject shared ids or content; "Practice never changes Daily scores, streak or Brain Score" |
| XP and the 100/day Practice cap | PASS | "stats, play counts and the 100 XP daily cap"; challenges earn no XP |
| Achievements and profile | PASS | `achievements_test`; unlocked once; Practice never unlocks Daily achievements |
| Streak freezes (1 per 7 days, max 2) | PASS | `progression_test` |
| Result image sharing and saving | PASS (automated) | `result_card_test` renders real PNGs; share success, cancel, failure and save tested with a fake platform. Real share sheet and gallery: §19.6 |
| Offline challenge codes | PASS | §19.5 |
| Friend score always "Unverified" | FIXED | §19.3 (R7); the challenge screen, history list and score dialog all say it, checked by a widget test |
| Migration to the current schema, Phase 1 progress kept | PASS | v1 → v3 and v2 → v3 against exported schemas; seeded Phase 1 database keeps every result and an unfinished Daily |
| Offline use and persistence | PASS (automated) | No INTERNET permission in the release APK; kill and resume tests |
| No Phase 3/4 features | PASS | No Firebase, AdMob, leaderboard or purchase package or code in `app/` |
| Timer after leaving during an answer save | FIXED | §19.3 |
| The 14 flagged puzzles | PASS (fixed earlier) | §19.5 |
| Integration tests on Android | NOT RUN | No phone or emulator here; run on Linux desktop instead |
| Individual phone checks | NOT RUN | §19.6 |
| Practice near-repeats (§18.3) | NEEDS OWNER DECISION | Not blocking |
| Merge of PR #3 | NEEDS OWNER DECISION | Phase 3 starts only after it |

No critical or high-priority issue is open. Nothing is BLOCKED in Phase 2.

### 19.3 Defect found and fixed in this review
| # | Severity | Defect | Fix | Status |
|---|---|---|---|---|
| R6 | Medium | If the app went to the background (or the Leave dialog opened) in the moment an answer was being saved, the old puzzle's time was written onto the next puzzle. After closing and reopening the app, that puzzle had less time left, and a Memory puzzle skipped showing its symbols. Daily, Practice and challenges were affected; the Daily part dates from Phase 1 | `pause()` does nothing while an answer is being saved; the timer has already stopped (D-59) | FIXED (`f2815e6`; the new widget test failed with 3050 ms carried over before the fix, passes after) |
| R7 | Low | The challenge history list showed a friend's score ("You won · 812 vs 640") without the word "unverified" | The list and the "Use the new score?" dialog now say it | FIXED (`00ecc98`; the widget test failed before the fix) |

The nine defects of the 2026-12-21 review (commit `aa5f33a`, D-55 to D-58) were re-read and their tests pass: hint kept on resume, retry score, own message, second friend's score, parallel unfinished challenges, code shown once on the card, double taps, achievement banners, system Back.

### 19.4 Schema
Drift `schemaVersion` is **3**. v1 → v2 creates four tables (D-45); v2 → v3 adds `play_sessions.current_hint_used` (D-56). No Phase 1 table is altered. This review changed no schema.

### 19.5 Previously flagged issues, rechecked
**Challenge codes (all PASS, no change needed):** format v2 catches every single-character typo (exhaustive test); codes are still `BB-XXXX-XXXX`; v1 codes are still accepted, select the same puzzles, and saved ones still load; the version is explicit in the first 4 bits; vectors for both formats regenerate with no diff from the Python reference; the independent TypeScript verifier matches 59 checks. Two or more wrong characters are not guaranteed to be caught.

**Puzzles (all fixed in `ff92f51`, checked again in the shipped file):**
| Puzzle | Now |
|---|---|
| log-000019 | "If the light is green, cars are allowed to go. Cars are not allowed to go. What follows?" |
| log-000017 | Starts with "A, B and C are children of the same parents." |
| num-000013, num-000027 | Difficulty 1 |
| num-000005 / num-000011 | Difficulty 2 / 1 |
| mem-000014, 017, 022, 029 | Ask the 3rd, 4th, 3rd, 4th symbol |
| odd-000004 / odd-000010 | Circle among arrows / heart among hexagons |
| odd-000016 / odd-000020 | 3 among 2 pluses / 2 among 3 hearts |

IDs are unchanged. The validator passes for both banks.

### 19.6 Phone checks the owner has not confirmed one by one
The owner reported a general pass. These specific checks have no individual confirmation, so they are **NOT RUN**: updating over an older install and keeping progress; share sheet with WhatsApp and cancelling; "Save image" in the gallery; a challenge between two phones; system Back on Practice and Challenge; hint, leave, return; achievement banner closing by itself; phone call or app switch during a puzzle; TalkBack and largest font; airplane mode; streak across two UTC days. Steps are in §13 and §18.8.

### 19.7 Test results (actually run, 2026-12-21)
Flutter 3.50.3, on the code of commit `00ecc98`. Later commits change only documents.

| Command (from `app/`) | Result |
|---|---|
| `flutter analyze --fatal-infos` | No issues found |
| `flutter test --coverage` | **654 passed, 0 failed** (653 before this review, plus 1 new) |
| Phase 1 regression: `main`'s original `app/test` folder against this code | **249 passed, 0 failed** |
| `dart run tool/validate_bank.dart` | OK: Daily 150, Practice 300, no shared ids or content |
| `dart run tool/generate_bank.dart`, `git status` | No diff |
| `python3 -I shared-test-vectors/generate_vectors.py`, `git status` | No diff |
| `node --experimental-strip-types shared-test-vectors/ts/verify_challenge_codes.ts` | 59 checks match |
| `flutter test integration_test/app_test.dart -d linux` (xvfb, temporary Linux copy) | 3 passed. **Android: NOT RUN** |

| Area | Tests passed |
|---|---|
| Every puzzle through the UI (150 Daily + 300 Practice) | 450 |
| Challenge codes: compatibility and typo detection | 27 |
| Practice selection, isolation, challenge selection | 19 |
| Repositories: Practice/Daily isolation, XP cap, persistence | 16 |
| Phase 1 progress repository | 5 |
| Database migration | 4 |
| Achievements / streak, freezes, XP, levels | 9 / 17 |
| Phase 2 screens (hint, retry, resume, share, challenges) | 18 |
| Result image rendering | 3 |
| Puzzle validator | 23 |

Line coverage without generated code: `lib/domain` 91.8%, `lib/data` 83.1%, `lib/features` 90.3%, `lib/app` 95.9%, `lib/services` 27.3% (platform sharing code, which needs a phone).

**APK builds:** built on GitHub CI from commit `00ecc98` ([run 50896341401](https://github.com/saleleadsnet/brain-battle/actions/runs/50896341401), all 4 jobs passed). They could not be built in the review container, where the Android SDK download is blocked. Values are from `aapt2 dump badging`; all have minSdk 24 and targetSdk 36.

| APK | Command | Package | Size | INTERNET permission |
|---|---|---|---|---|
| dev debug | `flutter build apk --debug --flavor dev` | `com.inodes.brainbattle.dev`, "Brain Battle Dev" | 179.1 MB | Yes (Flutter debug tools) |
| prod debug | `flutter build apk --debug --flavor prod` | `com.inodes.brainbattle`, "Brain Battle" | 179.1 MB | Yes (Flutter debug tools) |
| prod release | `flutter build apk --release --flavor prod` | `com.inodes.brainbattle`, "Brain Battle" | 60.7 MB | **No** |

CI signs each build with a new debug key, so a newer test APK does not install over an older one: the old "Brain Battle Dev" must be removed first, which deletes its data. Checking an update over an older install therefore needs two builds from the same computer.

### 19.8 Daily content gap
150 Daily puzzles available, 600 needed at launch: **450 to add before final release** (90 per category). None were generated in this task. Plan: §18.9.

### 19.9 Decisions needed before Phase 3
1. Approve Phase 2 and merge PR #3.
2. **Sign-in method.** The Phase 3 brief asks for registration, login and password reset. The approved design (D-11) is Google sign-in only, with no passwords, and an anonymous guest account that is linked later. See DECISIONS Q8.
3. Firebase projects do not exist yet. Cloud Functions need the Blaze plan with a payment card (COST_AND_RELEASE_PLAN §1 and §2). Emulator work can start without them.
4. Not blocking: Practice near-repeats and difficulty labels (§18.3).
