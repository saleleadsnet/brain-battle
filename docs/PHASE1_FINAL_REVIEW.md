# Phase 1 Final Review – PR #2

Date: 2026-12-19 · Reviewer: Claude (independent re-check of the Phase 1 thread's work)
PR: [#2](https://github.com/saleleadsnet/brain-battle/pull/2) · Branch `claude/project-thread-rbwwcd` · Reviewed head `f7501eb` plus the fixes listed below.

## 1. Summary

The Phase 1 code is well structured and mostly matches the approved specs: pure-Dart `domain/` (no Flutter imports), integer scoring, Drift persistence, Riverpod orchestration, go_router navigation, both themes, and good accessibility foundations. All original checks re-ran green before any change (analyzer 0 issues, 239/239 tests, bank valid, CI green).

The review still found **2 high-priority and 4 medium-priority defects** that the existing tests did not cover, plus one exact duplicate puzzle. All of them are fixed in this review, each with a regression test that fails on the old code and passes now (checked by reverting the fixes and re-running the tests).

The most visible fix (H1) changes **how the Daily 5 is chosen**: the old rule could give the same puzzle two days in a row. The new rule (D-28) is a contained change to one function and the shared test vectors. Faiz should be aware of it because the Phase 3 TypeScript backend must implement the same rule.

Nothing was tested on a physical Android device. Everything that needs a phone is listed in §8 as NEEDS MANUAL TESTING.

## 2. Issues found and fixed

| ID | Severity | Issue | Fix | Files | Regression test |
|---|---|---|---|---|---|
| H1 | **High** | **Daily puzzles repeated on consecutive days.** Selection filtered the shuffled pool to the weekday band and then indexed it by day number. Mon/Tue, Wed/Thu and Fri–Sun use different filtered lists with overlapping difficulty-2 puzzles, so a puzzle could come back the next day. A 365-day simulation from 2027-01-01 found **576 repeats within 14 days, minimum gap 1 day**, in every category. GDD §4 promises "no repeats until a pool is exhausted". | D-28: each weekday group walks its own list (Mon/Tue difficulty 1, Wed/Thu 2, Fri–Sun 3, all inside the GDD bands), indexed by how many days of that group have passed. Same simulation: **0 repeats within 14 days, minimum gap 16 days** (Logic 22). Python reference updated; vectors regenerated. | `domain/daily_selection.dart`, `shared-test-vectors/generate_vectors.py`, `shared-test-vectors/daily_selection_v1.json`, GDD §4 note, DECISIONS D-28 | `daily_selection_test.dart`: real bank 400 days no repeat ≤ 14 days; synthetic pool cycles without repeats; groups never share a puzzle; group ordinals consecutive (incl. dates before 2027-01-01); each group uses its difficulty |
| H2 | **High** | **Closing the app on the last feedback screen corrupted the day.** Results were saved per puzzle, but the session was only marked completed when "See results" was tapped. Reopening showed "Resume 6/5", replayed puzzle 5, appended a **sixth outcome** to the in-memory list and saved a total over 5 puzzles + 1 (wrong score, streak not counted until then). | The fifth result now completes the session (with the summed score) in the same transaction (D-29). A session left in that state by an older build is completed on open instead of replayed. | `data/progress_repository.dart`, `features/daily/daily_controller.dart` | `progress_repository_test`: last position completes with summed score; `daily_flow_test`: kill on 5th feedback → Home shows "Done ✓ 990", no Resume, 5 stored results |
| M1 | Medium | **Memory stars shown again after resume.** If the app was closed during a Memory answer phase, resuming replayed the display phase, giving a second look. Contradicts D-24. | When a Memory puzzle has saved answer time, it resumes straight into the answer phase with the timer running. | `features/daily/daily_controller.dart` | `daily_flow_test`: Memory grid resumed after > 2 s of answering shows no "Memorize" text |
| M2 | Medium | **Reaction puzzle could stall.** Pausing (or backgrounding) during the 0.7 s result of the 5th trial cancelled the submit timer; on resume nothing submitted, leaving the player stuck. | Resuming with all trials done submits immediately. | `features/puzzles/reaction_puzzle_view.dart` | `daily_flow_test`: pause during the last result, resume → feedback shown |
| M3 | Medium | **Overflow at 2.0 text size.** Memory-sequence feedback ("Answer: ◆ hexagon") overflowed by up to 286 px on a 360 dp phone. The old 2.0-scale test only missed it because its date had no long symbol name; H1's new selection exposed it. | `Row` → `Wrap`. | `features/daily/feedback_view.dart` | `screens_test`: every Memory-sequence feedback at 2.0 on 360×640; the two whole-Daily 2.0 tests pass again |
| M4 | Medium | **Exact duplicate puzzle**: `mem-000008` was identical to `mem-000003` (3×3 grid, stars on tiles 2, 7, 8). | `mem-000008` now uses tiles 1, 6, 8 (`rev` 2) via a small override table in the generator, so no other puzzle changes (D-31). The validator now rejects identical puzzles under two ids in any pool (D-30), which also stops Practice copying Daily puzzles in Phase 2. | `tool/generate_bank.dart`, `assets/puzzles/bank_v1.json`, `domain/puzzle_validator.dart` | `puzzle_validator_test`: same content under two ids fails (also across pools); different targets pass |
| L1 | Low | Brain Score included days after today (device clock moved back), while the streak ignored them. | `computeBrainScore(..., upTo: today)`. | `domain/progression.dart`, `features/home/home_status.dart`, `features/results/results_screen.dart` | `progression_test`: future days ignored |
| L2 | Low | British spellings in user-facing text ("Memorise", "colour"), against assumption A4 (neutral/US English). | Fixed; `log-000006` `rev` 2. | `app/widgets/common.dart`, `features/puzzles/memory_puzzle_view.dart`, `content/logic_v1.json` | covered by bank/vector freshness checks |
| L3 | Low | Leftover template comment about Cupertino Icons in `pubspec.yaml` (the package is not used). | Removed. | `app/pubspec.yaml` | – |

Not a defect, noted for transparency: during this review one release build failed with `package dev.flutter.plugins.integration_test does not exist`. That happened because `flutter test`/`flutter pub get` ran in parallel and regenerated the plugin registrant mid-build. Re-running the three builds on their own succeeded (§6). Do not run builds and tests at the same time in one checkout.

## 3. Requirements checklist

| Area | Result | Evidence / notes |
|---|---|---|
| All 5 puzzle categories playable | PASS | every-puzzle widget test renders and answers all 150; code reviewed |
| Daily 5 deterministic selection | PASS (after H1) | shared vectors from independent Python; 400-day no-repeat test |
| Scoring formula, max 1,000 | PASS | `scoring.dart` matches GDD §5 exactly (integer math, timeout = 0, reaction P 250/L 800); worked example 178; 990 scripted run |
| Timer accuracy | PASS (automated) / NEEDS MANUAL TESTING (device) | monotonic `Stopwatch` via `clock`, pauses excluded, 200 ms tick, time clamped to limit |
| Answer validation | PASS | select → Submit; grading per format; partial credit floor 0 |
| Offline saving and resume | PASS (after H2, M1) | idempotent writes, transactions, elapsed checkpoint every 2 s and on pause |
| Streak and freezes | PASS | +1 per UTC day, freeze per 7 consecutive days, max 2, auto-used; clock-back ignored |
| Brain Score | PASS (after L1) | mean of last 7, provisional < 3 |
| Puzzle bank structure and validation | PASS (after M4) | GDD §3 model; validator + CI freshness check |
| Puzzle content quality | NEEDS MANUAL TESTING (human judgement) | §5; 9 items flagged for Faiz |
| Drift schema and migrations | PASS | schema v1 exported; no migrations yet (v1); `onUpgrade` stub. Real migration tests start with schema v2 (Phase 2) |
| Riverpod state management | PASS | `AsyncNotifier` orchestrates; rules in `domain/`; autoDispose + onDispose checkpoint |
| Navigation and routing | PASS | `/`, `/onboarding`, `/daily`, `/results/:dateKey`, `/settings`, onboarding redirect; Back handled on Daily/Results |
| Light/dark themes | PASS | widget tests switch themes; WCAG contrast test |
| Onboarding and settings | PASS | persisted in shared_preferences; tests |
| Accessibility | PASS (automated) / NEEDS MANUAL TESTING (TalkBack) | semantics labels, 48/56 dp targets, 2.0 text tests (after M3); Reaction not screen-reader playable by design |
| Responsive UI | PASS (automated) / NEEDS MANUAL TESTING | 360×640, 411×891, 480×1000, 800×1280 tests. Note: on Android 16 (API 36) large screens (≥ 600 dp) ignore the portrait lock; the tablet layout test covers width but not landscape |
| Android dev/prod flavors | PASS | `aapt2`: dev `com.inodes.brainbattle.dev` "Brain Battle Dev"; prod `com.inodes.brainbattle` "Brain Battle"; minSdk 24, targetSdk 36 |
| Release APK has no INTERNET permission | PASS | `aapt2` (debug builds have it for the Flutter tool, as normal) |
| Dependency compatibility and security | PASS | `flutter pub outdated`: all direct and dev dependencies up to date; only 3 transitive packages pinned by the SDK. No network code, no secrets in the repo. An online advisory database (OSV) was not reachable from this environment, so no CVE scan was run |
| Error handling and edge cases | PASS (after H2, M2) | bank load error, missing puzzle, clock behind, DB read error all show `StateView` |
| Existing tests | PASS | 239/239 before changes |
| CI workflow | PASS | GitHub Actions on PR #2 head `f7501eb`: `app` ✓, `android-build` ✓. Re-checked after the fix push (§6) |
| Physical device behaviour | NEEDS MANUAL TESTING | §8 |
| Integration tests on Android | NEEDS MANUAL TESTING | no emulator/KVM here; Phase 1 ran them on Linux desktop only |
| Golden tests (TEST_PLAN §3) | NOT APPLICABLE for Phase 1 sign-off | listed as not added in PHASE1_REPORT §10 |

## 4. Remaining limitations (not fixed, by design or out of Phase 1 scope)

- **Reaction trials are not saved mid-puzzle.** Closing the app during Reaction restarts all five trials on resume, so a player could retry a bad run. Saving trial results needs a schema change; offline scores are unverified anyway (D-7). Candidate for Phase 2/3.
- **Memory display phase restarts** if the app is closed before answering begins (D-24, accepted in Phase 1).
- An unfinished Daily 5 from a previous UTC day cannot be resumed after midnight (documented in PHASE1_REPORT §10).
- Reaction timing resolution is one frame (≈ 8–16 ms).
- With 30 puzzles per category, a puzzle returns after 16–40 days (by difficulty group). The 120-per-category target (Q4) stretches this to months.
- App icon is still the Flutter default (Phase 5).

## 5. Puzzle content review (all 150)

Method: every Number Logic and Logical Reasoning item solved by hand; Memory, Odd-One-Out and Reaction checked by script (target/answer consistency, explanations vs. 0-based indices, odd cell computed from the shape spec, rotation-sensitive shapes only, reaction delays within 1.0–3.0 s) plus duplicate detection.

**Correct answers:** all 150 have exactly one correct answer. No wrong answer key was found.

**Objective fixes made:** `mem-000008` (exact duplicate of `mem-000003`, now different targets, rev 2); `log-000006` explanation spelling "colour" → "color" (rev 2).

**For Faiz's manual review (human judgement; not changed):**

| ID | Category | Concern | Suggestion |
|---|---|---|---|
| log-000019 | Logic | "Cars may not go" can read as "might not go" for non-native speakers | "If the light is green, cars are allowed to go. Cars are not allowed to go." |
| log-000017 | Logic | Assumes A, B, C are full siblings (common puzzle convention) | Keep, or add "A, B and C are siblings." |
| num-000013 | Number Logic | Doubling (2, 4, 8, 16) is marked difficulty 2; feels like 1 | Re-label or keep |
| num-000027 | Number Logic | "7 ? 4 = 28" is marked difficulty 3; all missing-sign items are easy | Operator items could get harder templates (e.g. two signs) |
| num-000011 vs num-000005 | Number Logic | Squares: the larger-number version is difficulty 1, the smaller one difficulty 2 | Swap or align |
| mem-000014, 017, 022, 029 | Memory | Sequence items asking for the **1st** symbol at difficulty 2–3 are easier than their label | Ask a middle position for harder items |
| odd-000004 / odd-000010 | Odd-One-Out | Near-duplicates: both "circle among arrows", only the position differs | Replace one |
| odd-000016 / odd-000020 | Odd-One-Out | Near-duplicates: both "3 plus signs among 2", only the position differs | Replace one |
| rea-* | Reaction | Difficulty only changes the random delays; players will not notice a difference | Acceptable; consider shorter delays/decoys later |

Changing a difficulty changes which day a puzzle appears on, so none were changed without approval. Wording is otherwise clear, culturally neutral (no units, currency, idioms or region-specific knowledge) and within the length limits.

## 6. Test and build evidence (run in this review, 2026-12-19, Flutter 3.50.3 / Dart 3.14.3, Java 21, Android SDK platform 36)

Before any change (PR head `f7501eb`):
| Command | Result |
|---|---|
| `flutter analyze --fatal-infos` | No issues found |
| `flutter test` | **239 passed**, 0 failed |
| `dart run tool/validate_bank.dart` | OK, 150 puzzles |
| `dart run tool/generate_bank.dart` + `git diff` | bank unchanged (generator reproducible) |
| `flutter build apk --debug --flavor dev` / `--debug --flavor prod` | ✓ Built |
| GitHub Actions (run 50489880972) | `app` success, `android-build` success |

After the fixes:
| Command | Result |
|---|---|
| `flutter analyze --fatal-infos` | **No issues found** |
| `flutter test` | **249 passed**, 0 failed (239 original + 10 new) |
| Regression proof | With the H2, M1, M2 and M3 code fixes reverted, the 5 new tests for them and the 2 existing whole-Daily 2.0 tests fail; restored, all pass. The new selection tests fail on the old D-22 rule by construction (it repeats within 14 days) |
| `dart run tool/generate_bank.dart` | 150 puzzles; diff limited to `mem-000008` and `log-000006` |
| `dart run tool/validate_bank.dart` | OK, 150 puzzles, 0 issues |
| `python3 -I shared-test-vectors/generate_vectors.py` | Dart matches the independent Python reference (selection test) |
| Database tests | `progress_repository_test` 5 passed (schema v1; no migrations exist yet) |
| `flutter build apk --debug --flavor dev` | ✓ `app-dev-debug.apk`, `com.inodes.brainbattle.dev`, "Brain Battle Dev" |
| `flutter build apk --debug --flavor prod` | ✓ `app-prod-debug.apk`, `com.inodes.brainbattle`, "Brain Battle" |
| `flutter build apk --release --flavor prod` | ✓ `app-prod-release.apk` (58.6 MB), `com.inodes.brainbattle`, no INTERNET permission |
| GitHub Actions on the fix commit | see the PR checks (re-verified before merging) |

## 7. Files changed in this review

`app/lib/domain/daily_selection.dart`, `app/lib/domain/progression.dart`, `app/lib/domain/puzzle_validator.dart`, `app/lib/data/progress_repository.dart`, `app/lib/features/daily/daily_controller.dart`, `app/lib/features/daily/feedback_view.dart`, `app/lib/features/home/home_status.dart`, `app/lib/features/results/results_screen.dart`, `app/lib/features/puzzles/reaction_puzzle_view.dart`, `app/lib/features/puzzles/memory_puzzle_view.dart`, `app/lib/app/widgets/common.dart`, `app/tool/generate_bank.dart`, `app/assets/puzzles/bank_v1.json`, `app/pubspec.yaml`, `content/logic_v1.json`, `shared-test-vectors/generate_vectors.py`, `shared-test-vectors/daily_selection_v1.json`, tests (`daily_selection_test`, `progress_repository_test`, `progression_test`, `puzzle_validator_test`, `daily_flow_test`, `screens_test`), `docs/GDD.md` (§4 note), `docs/DECISIONS.md` (D-28–D-31), this file.

## 8. Manual testing on Faiz's Android phone

Claude did **not** test on a physical device or emulator. These need Faiz:

| What | Why it can't be automated here |
|---|---|
| Install and launch of the dev build | no device/emulator (no KVM) |
| Haptics and click sound | hardware |
| Backgrounding pauses the puzzle (Home button, notification shade, incoming call) | real Android lifecycle |
| Kill from Recents and resume (incl. on the last feedback screen) | real process death |
| Reaction feel and timing | touch latency on real hardware |
| TalkBack and largest system font | real accessibility services |
| Airplane mode for the whole flow | real radio |
| Performance on a low-end phone | hardware |

### Install the dev build
With Flutter 3.50.3, Android Studio (SDK 36) and USB debugging on:
```
git fetch origin && git checkout main && git pull     # after PR #2 is merged
cd app
flutter pub get
flutter devices                                        # the phone must be listed
flutter run --flavor dev                               # installs "Brain Battle Dev"
flutter test integration_test --flavor dev             # optional: automated on-device run
```
Or build and install the APK: `flutter build apk --debug --flavor dev` then `adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk`. The dev app (`com.inodes.brainbattle.dev`) installs next to a future production app.

### 15-minute checklist (updated)
Turn **airplane mode on** for the whole test.
1. Fresh install → onboarding (try Skip on card 1) → Home shows today's UTC date and "New puzzles in …".
2. Play → finish all five puzzles. Check each category, the feedback screen after each (correct answer shown only after Submit) and Results (score, x/5, time, category bars).
3. On two real consecutive days, note the five puzzles: they must be **different** from the previous day's (fix H1). Do not move the phone's date forward to test this: after playing a "future" day, the real day is blocked by the clock-tamper guard ("Check your date") until that date arrives.
4. Settings → Apps → Brain Battle Dev → Storage → Clear. Start again, answer two puzzles, swipe the app away in Recents. Reopen: Home shows "Resume 3/5" and the Daily continues at puzzle 3.
5. **New:** clear storage again, play all five, and on the fifth feedback screen swipe the app away **before** tapping the button. Reopen: Home must show "Done ✓ <score>", not "Resume" (fix H2).
6. **New:** on a Memory grid puzzle, wait until the stars disappear, answer nothing for 3 seconds, swipe the app away, reopen, Resume → Start: the stars must **not** show again and the timer continues (fix M1).
7. During a timed puzzle press Home, wait 30 s, come back: the puzzle is hidden behind "Paused" and the timer has not moved.
8. **New:** in Reaction, right after the fifth tap pull down the notification shade, then return and tap Resume: the feedback screen appears (fix M2).
9. Change theme, sound, vibration and reduced motion; force-stop; reopen: settings kept.
10. Turn on TalkBack and listen to a puzzle; set the largest font size and check nothing is cut off, especially the Memory "Answer:" line (fix M3).

Report anything odd with a screenshot and the date shown on Home.

## 9. Merge conditions (Faiz's Part A §6)

| Condition | Status |
|---|---|
| No unresolved critical or high-priority issues | Met: H1, H2 fixed and tested |
| Automated tests pass | Met: 249/249 |
| Analyzer zero issues | Met |
| Android build checks pass | Met: dev debug, prod debug, prod release |
| GitHub CI passes | Checked on the fix commit before merging |
| Phase 1 review report complete | This document |
| Important fixes committed and pushed | Pushed to the PR #2 branch |
