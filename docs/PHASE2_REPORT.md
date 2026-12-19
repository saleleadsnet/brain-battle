# Phase 2 Report – Retention and Sharing (offline)

**Date:** 2026-12-19 · **Branch:** `claude/phase-2-retention-sharing` (from `main` `6291130`) · **PR:** against `main`, **not merged** (awaiting Faiz's approval) · **Device testing:** not performed (no Android phone/emulator here)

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
Drift `schemaVersion` 1 → **2**. Added tables `play_sessions`, `play_results`, `challenges`, `achievements` (ARCHITECTURE §4.1). The upgrade only creates tables; Phase 1 tables are untouched (D-45). Exported schema `app/drift_schemas/drift_schema_v2.json`; generated test helpers in `app/test/generated_migrations/`. `test/data/migration_test.dart` (a) validates v1 → v2 against the exported schema with `SchemaVerifier`, and (b) seeds a v1 database with 3 completed Dailies and one unfinished Daily, upgrades, and checks every score, result and the resume point survive and that achievements unlock from that history.

## 5. Practice bank size and validation
`app/assets/puzzles/practice_v1.json`: **300 puzzles, 60 per category, difficulty 20/20/20 each**, `bankVersion` `practice-1.0`, `majorVersion` 1. Memory, Number Logic, Odd-One-Out and Reaction are generated by `tool/generate_bank.dart` (dedupes content across both banks); the 60 Logical Reasoning items are hand-written in `content/logic_practice_v1.json`. All 20 new Number Logic answers and all 60 logic items were solved by hand. `dart run tool/validate_bank.dart` validates both banks and the cross-bank rule (no shared ids or content). `every_puzzle_test` plays all 300 Practice puzzles (and the 150 Daily) through the real UI. One Practice item that resembled Daily `log-000006` was replaced. Missing-sign Number Logic items share a template with Daily ones (different numbers) by design. Human review of Practice difficulty labels is still advised.

## 6. Challenge-code implementation
40-bit payload = version (4) | bank major (10) | seed (22) | CRC-4 (4), written as 8 Crockford Base32 characters and shown as `BB-XXXX-XXXX`. CRC-4 uses x⁴+x+1, init 0, MSB first over the 36 data bits. Parsing upper-cases, drops spaces/dashes/underscores and an optional `BB` prefix, maps I/L→1 and O→0, then checks length, alphabet, checksum and version in that order, each with its own message. Selection uses `Mulberry32(fnv1a32("bb-ch-v1|<major>|<seed>"))` and picks one puzzle per category (Daily order) from the id-sorted Practice pool limited to `sinceMajor ≤ major` (D-34, D-41). `shared-test-vectors/challenge_codes_v1.json` is produced by an independent Python implementation (encode, parse incl. errors, and puzzle selection) and checked by Dart tests and CI, ready for the Phase 3 TypeScript port. Codes and scores are **not tamper-proof**: anyone can edit the score in a message, which is why it is shown as "Unverified".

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
1. Not tested on a real Android phone (share sheet, gallery save, TalkBack, lifecycle) – see §13.
2. Offline challenge scores are self-reported and can be edited by anyone; shown as "Unverified". Verified challenges are Phase 3.
3. A 4-bit checksum misses about 3% of single-character typos; such a code opens a different (valid) challenge.
4. Achievements unlocked before this update are dated at first launch of Phase 2, not at the original play.
5. Only one unfinished Practice session and one unfinished challenge play are kept; starting a new one abandons the old one (its answered puzzles still count for stats).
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
- Port challenge codes and selection to TypeScript using `challenge_codes_v1.json`; server challenges (GDD §8.2) can reuse the Practice pool and `sinceMajor` rule.
- Sync `achievements` (stable ids, `synced_at`) and Practice/XP totals if wanted; decide whether XP should become server-derived.
- Verified Daily scores will make Speed Demon/Perfect 5 trustworthy for leaderboards; offline ones stay local.
- Optional App Links once a domain/hosting exists (D-43).
- Daily content expansion plan (Phase 1 acceptance report §7).

## 17. GitHub
Branch `claude/phase-2-retention-sharing`; logical commits (practice bank → domain → database → screens → content expansion → vectors → tests/CI → e2e/screenshots → docs). PR against `main`, **not merged**. Phase 3 not started.
