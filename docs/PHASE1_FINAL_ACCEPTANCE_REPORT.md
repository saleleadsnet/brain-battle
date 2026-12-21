# Phase 1 – Final Acceptance Report

**Date:** 2026-12-19 · **Reviewed:** `main` at `6291130` (PR #2 merge) · **Reviewer:** Claude (automated checks + code and content review) · **Device testing:** not performed (no Android phone or emulator available; see §6)

Statuses: **PASS** (verified here), **FAIL**, **NEEDS MANUAL TESTING** (needs Faiz's phone), **BLOCKED**, **NOT APPLICABLE**.

## 1. Review summary
Phase 1 on `main` matches the approved PRD/GDD/ARCHITECTURE/UI_UX_SPEC/TEST_PLAN with the amendments recorded in DECISIONS D-18 to D-31. The review earlier today (`docs/PHASE1_FINAL_REVIEW.md`) found and fixed 2 high and 4 medium issues before PR #2 was merged. This acceptance pass re-ran every automated gate on a clean checkout of `main`, re-checked the content, and found **no new code-level bugs** in the merged code. One Phase 2 content item was changed because it resembled a Daily puzzle (see §5); `main` itself needed no fix.

**Recommendation:** Phase 1 is accepted at the code level. Final sign-off still depends on the phone checklist in §6 and on Faiz's decisions on the 9 subjective puzzle items in §5.

## 2. Requirements acceptance checklist
| Area | Status | Evidence |
|---|---|---|
| Five categories (Memory, Number Logic, Odd-One-Out, Logical Reasoning, Reaction) | PASS | `every_puzzle_test` renders and answers all 150 puzzles through the UI; category views covered by widget tests |
| Daily 5 selection, deterministic, one per category | PASS | D-28 rule; `daily_selection_test` + shared vectors (independent Python reference regenerated, no diff) |
| Scoring formula, max 1,000 | PASS | `scoring_test` + `scoring_v1.json` vectors; integration flow scores 990 with fast answers |
| Accuracy, timer, answer validation | PASS | `grading_test`, `puzzle_timer_test`, timeout tests in `daily_flow_test` |
| Feedback and explanations | PASS | `screens_test` feedback states, 2.0× text-scale test |
| Offline saving and session recovery | PASS | kill/resume tests (`daily_flow_test`, integration test 2); D-29 last-result fix |
| Backgrounding / interrupted session | PASS (logic) · NEEDS MANUAL TESTING (real OS) | Kill/resume covered since Phase 1; a lifecycle test (app → inactive pauses the puzzle) was added on the Phase 2 branch because Phase 1 had none. Real Android lifecycle needs the phone |
| Streak and freeze calculation | PASS | `progression_test` (UTC days, missed day, freezes earned per 7 days, max 2, auto-used, clock moved back) |
| Brain Score | PASS | `progression_test`: floor of mean of last 7, provisional < 3, ignores future days |
| Onboarding and settings | PASS | `screens_test` onboarding/settings; persisted in shared_preferences |
| Light and dark themes | PASS (screens) · NEEDS MANUAL TESTING (on device) | `contrast_test` (WCAG AA tokens); Phase 1 screenshots |
| Accessibility and responsive layout | PASS (automated) · NEEDS MANUAL TESTING (TalkBack) | 2.0× text scale and 320 dp width widget tests; semantics labels; TalkBack not testable here |
| Riverpod state management | PASS | Controllers are `Notifier`/`AsyncNotifier`; providers overridden in tests |
| Drift database and repository | PASS | `progress_repository_test`; schema v1 exported in `app/drift_schemas` |
| Android dev and prod flavors | PASS | APKs built and inspected with `aapt2` (§4) |
| Package IDs and app config | PASS | `com.inodes.brainbattle.dev` "Brain Battle Dev", `com.inodes.brainbattle` "Brain Battle"; minSdk 24, targetSdk 36; release APK has no INTERNET permission |
| Error handling | PASS | Bank load error state, DB error states, global error handlers log without PII |
| Dependency health | PASS | `flutter pub get` clean; direct dependencies current (checked in the final review); 3 transitive packages have newer versions blocked by upstream constraints (normal) |
| Physical device behaviour | NEEDS MANUAL TESTING | §6 |
| Content target for launch (120/category Daily) | FAIL (expected at this phase) | 30/category shipped by design (D-26); gap in §7 |

## 3. Bugs found and fixes
| Found in | Issue | Severity | Status |
|---|---|---|---|
| Final review (before merge) | Same Daily puzzle could repeat on consecutive days | High | Fixed (D-28), merged |
| Final review | Closing the app on the last feedback screen could replay puzzle 5 | High | Fixed (D-29), merged |
| Final review | Resume/pause edge cases, Memory sequence overflow at 2.0× text, duplicate Memory item, Brain Score with clock moved back | Medium | Fixed, merged |
| This pass | No new bugs in `main` | – | – |

## 4. Test commands and actual results (run on `main` at `6291130`, 2026-12-19)
Flutter 3.50.3 / Dart 3.14.3, Java 21, Android SDK platform 36, build-tools 36.0.0. Each command was run and its exit code checked.

| Command (from `app/`) | Result |
|---|---|
| `flutter pub get` | exit 0 |
| `flutter analyze --fatal-infos` | **No issues found** |
| `flutter test` | **249 passed, 0 failed** (includes DB/repository tests) |
| `dart run tool/validate_bank.dart` | OK – 150 Daily puzzles (30 per category) |
| `dart run tool/generate_bank.dart` + `git diff --exit-code assets/puzzles` | No diff (bank reproducible) |
| `python3 -I shared-test-vectors/generate_vectors.py` + `git diff --exit-code shared-test-vectors` | No diff (vectors match the independent reference) |
| `flutter build apk --debug --flavor dev` | Built `app-dev-debug.apk` – `com.inodes.brainbattle.dev`, "Brain Battle Dev" |
| `flutter build apk --debug --flavor prod` | Built `app-prod-debug.apk` – `com.inodes.brainbattle`, "Brain Battle" |
| `flutter build apk --release --flavor prod` | Built `app-prod-release.apk` (58.6 MB, debug-signed; no INTERNET permission) |
| GitHub CI on `main` push (run 50493070392) | **success** (app + android-build jobs) |
| Integration tests (`integration_test/app_test.dart`) | Pass on **Linux desktop** (xvfb). Not run on Android (no device) |

## 5. Puzzle content review
All 150 Daily puzzles were solved by hand or by script in the final review earlier today; the content on `main` is unchanged since (generator output identical). This pass re-checked:
- **Correct answers:** every puzzle has exactly one accepted answer that is correct. No wrong keys.
- **Wording and international English:** US spelling used consistently; no currency, units, holidays, sports or region-specific knowledge (scripted scan of all prompts, options and explanations).
- **Duplicates:** no exact duplicates (validator); near-duplicates listed below.
- **Explanations:** match the answers (indices checked by script for Memory/Odd-One-Out).

No objectively incorrect Daily content was found in this pass. The nine subjective items below were listed for Faiz's approval.

**Update 2026-12-19 (Phase 2 final review): Faiz decided all nine items.** They were applied on the Phase 2 branch (commit "Puzzle decisions…", DECISIONS D-53, D-54). IDs are unchanged, each changed puzzle has `rev` 2, and every other Daily puzzle and the whole Practice bank are byte-identical (checked by comparing the generator output before and after). After the change: validator OK, `every_puzzle_test` plays all 150 Daily puzzles, the Daily selection vectors were regenerated by the Python reference (7 lines changed), and the 365-day simulation still has no repeat within 14 days (minimum gap now 15 days).

| # | ID | Faiz's decision | What was done | Evidence |
|---|---|---|---|---|
| 1 | log-000019 | Fix the wording | "If the light is green, cars are allowed to go. Cars are not allowed to go. What follows?" Answer unchanged ("The light is not green"); explanation reworded to match | `content/logic_v1.json` |
| 2 | log-000017 | Clarify the sibling relationship | Prompt now starts "A, B and C are children of the same parents." Answer "Son" unchanged | `content/logic_v1.json` |
| 3 | num-000013 | Difficulty 1 | Label 2 → 1 (2, 4, 8, 16, ?) | `_numberDifficultyOverrides` in `tool/generate_bank.dart` |
| 4 | num-000027 | Reassess; adjust label or design | Reassessed: "7 ? 4 = 28" is a single times-table fact, the same kind as num-000009 ("3 ? 7 = 21", difficulty 1). Label 3 → 1 (design kept) | Same table. Daily Number Logic is now 12/11/7 easy/medium/hard |
| 5 | num-000011 / num-000005 | Correct the labels | Swapped: num-000005 (9, 16, 25, 36) → 2; num-000011 (4, 9, 16, 25) → 1 | Same table |
| 6 | mem-000014, 017, 022, 029 | Ask middle positions; answers unambiguous | Now ask the 3rd, 4th, 3rd and 4th symbol (5, 5, 5 and 6 symbols). All symbols in a sequence are different, so each answer is unique, and the answer is among the four options | `_memoryAskOverrides`; validator checks the answer is the symbol at that position |
| 7 | odd-000004 / odd-000010 | Replace one | odd-000010 is now a heart among hexagons (3×3, tile 7). No other easy odd-one-out uses hexagons or hearts | `_oddOverrides`; new validator rule D-54 |
| 8 | odd-000016 / odd-000020 | Replace one | odd-000020 is now 2 hearts among tiles of 3 hearts (4×4, tile 6). No other count puzzle uses hearts | Same |
| 9 | rea-* | Keep labels if no meaningful distinction | Kept. Reaction difficulty only changes the random waits; there is no meaningful difficulty distinction to fix, so labels stay as generated | No change |

New validation rule (D-54): two Daily odd-one-out puzzles with the same tiles, where only the odd tile moved, now fail validation. Tests: `puzzle_validator_test.dart` ("Daily: the same odd-one-out tiles…", "the shipped Daily bank has no odd-one-out near-repeats").

**Other flagged items, not in the list above (for Faiz's decision, not changed):**
- Practice odd-one-out near-repeats: 5 pairs/groups inside the Practice bank (e.g. podd-000045/046/052) and 9 Practice items with the same tiles as a Daily item in a different position (e.g. podd-000005 vs odd-000001), mostly rotation puzzles, where few shape/rotation combinations exist. Practice puzzles are not exact copies, so the cross-bank rule passes. Changing Practice content now would change which puzzles existing challenge codes show, so it was left for Faiz.
- Practice "missing sign" Number Logic items share the Daily template with different numbers (by design, D-32).
- Practice difficulty labels have not had a human review.

Practice content (Phase 2) was checked the same way against the Daily bank; one Practice logic item (`plog-000019`, "square, circle, triangle, cube") resembled Daily `log-000006` and was replaced on the Phase 2 branch.

## 6. Outstanding manual tests (all need Faiz's phone)
Install: `cd app && flutter run --flavor dev` (USB debugging on), or install `app-dev-debug.apk`. Dev and prod can be installed side by side. About 15 minutes.

| # | Check | Needs phone |
|---|---|---|
| 1 | Install and launch the dev build ("Brain Battle Dev" icon); onboarding shows once | ✅ |
| 2 | Play a full Daily 5; score, accuracy and time look right; Results → Home shows "Done ✓" | ✅ |
| 3 | During puzzle 2, swipe the app away (kill) and reopen: Home offers "Resume 2/5"; the timer did not restart from zero | ✅ |
| 4 | During a puzzle, press Home, wait 30 s, return: the puzzle is paused and resumes | ✅ |
| 5 | Phone call / notification shade during a puzzle (interrupted session) | ✅ |
| 6 | Reaction: taps feel immediate; tapping before green counts as early; no lag on your phone | ✅ |
| 7 | Timer bar runs smoothly; time-up gives 0 for that puzzle | ✅ |
| 8 | Settings → Theme: light and dark both readable; system theme follows the phone | ✅ |
| 9 | Phone font size at largest + display size at largest: no cut-off text on Home, puzzles, Results | ✅ |
| 10 | TalkBack on: Home, a multiple-choice puzzle and Results are readable and operable | ✅ |
| 11 | Small (≈5") and large phones / landscape lock (app is portrait) | ✅ |
| 12 | Results and streak: next UTC day, play again → streak 2; Brain Score shows provisional until 3 days | ✅ (2 days) |
| 13 | Airplane mode: everything works offline | ✅ |

Status on 2026-12-19: **NEEDS MANUAL TESTING** for every item. **Update 2026-12-21:** the owner reported a general pass on a physical phone; the items above were not confirmed one by one (see §11).

## 7. Daily and Practice content gaps (content readiness)
| | Now | Launch target (GDD §2) | Gap |
|---|---|---|---|
| Daily pool | 30 per category = **150** | ≥ 120 per category = **600** | **450 puzzles** (90 per category) |
| Practice pool | 60 per category = **300** (Phase 2 branch) | ≥ 60 per category, separate from Daily | **None** (met in Phase 2; logic items hand-written, others generated; human review still advised) |

- With 30 per category and D-28, a Daily puzzle returns after at least 15 days (simulated; 16 before the label changes of the Phase 2 final review). 120 per category gives about four months without repeats.
- Daily and Practice stay in separate files and the validator rejects any shared id or content (D-32, D-33).
- **Recommendation:** expand the Daily pool **during Phases 3–4 and finish before the Phase 5 closed test**, not in Phase 2. Reasons: Phase 3 adds a server-only competitive pool and may change how Daily content is delivered (remote content, ARCHITECTURE §5.3), so authoring 450 bundled Daily puzzles now risks rework; and every Daily addition changes the selection order, which is harmless before launch but should be done once. Generated categories (Memory, Number Logic, Odd-One-Out, Reaction) can be scaled by the generator in hours; Logical Reasoning needs about 90 hand-written items plus human review, which is the real cost.

## 8. Security and architecture observations
- No secrets in the repository (public repo). No network permission in release builds; no analytics, ads or Firebase.
- Local data is in the app's private SQLite database; nothing leaves the device.
- Offline scores are by design unverifiable; Phase 3 server verification is the planned answer (GDD §6.4). No offline score is presented as verified.
- Architecture follows ARCHITECTURE §4 (Riverpod, go_router, Drift, `material_ui`); domain logic is pure Dart and covered by shared vectors for the Phase 3 TypeScript port.
- No OSV vulnerability scan was possible (osv.dev unreachable from this environment); `flutter pub outdated` showed direct dependencies current.

## 9. Remaining risks
1. Real-device behaviour (lifecycle, Reaction latency, TalkBack) is untested until §6 is done.
2. Daily content is 25% of the launch target (§7).
3. The 150 puzzles were authored and reviewed by Claude; a human pass on the §5 items is still pending.
4. Reaction trials in progress are not checkpointed (resume restarts that puzzle's trials); Memory display restarts on resume. Both documented as acceptable in the Phase 1 report.

## 10. Final recommendation
**Accept Phase 1 at code level (PASS on all automated gates, no open critical/high issues).** Mark it fully accepted after Faiz completes the §6 phone checklist and decides the §5 items. Content expansion of the Daily pool is scheduled for Phases 3–4 (§7).

## 11. Update 2026-12-21 (Phase 2 final acceptance review)
- **Owner Physical Device Smoke Test: PASS (owner-reported).** Faiz ran the current app (Phase 1 and Phase 2 features) on a physical Android phone; it runs correctly and no obvious functional problem was found. Claude did not test on a device.
- **Still not individually confirmed (NOT RUN):** §6 items 3 to 5 (kill, background, phone call), 9 and 10 (largest font, TalkBack), 11 (other phone sizes), 12 (streak over two days), 13 (airplane mode).
- **Regression:** `main`'s 249 Phase 1 tests, unmodified, pass against the Phase 2 code.
- **One Phase 1 defect found and FIXED on the Phase 2 branch:** leaving the app in the moment a Daily answer was being saved carried the old time onto the next puzzle (PHASE2_REPORT §19.3, D-59).
- **The nine puzzle decisions of §5** were checked again in the shipped file: all applied, IDs unchanged.
- **Daily content gap:** 150 of 600; 450 puzzles to add before final release (§7).

**Phase 1 status: accepted** on automated checks and the owner's smoke test. The unconfirmed checks above stay on the list for the Phase 5 device pass.
