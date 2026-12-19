# Phase 1 Report – Flutter Foundation + Offline Daily 5

Date: 2026-12-19 · Status: **Delivered, awaiting Faiz's review.** Phase 2 has not started.

> Superseded in parts by the independent final review: see [PHASE1_FINAL_REVIEW.md](PHASE1_FINAL_REVIEW.md) (2 high and 4 medium defects fixed, Daily selection rule D-28, 249 tests).
Branch: `claude/project-thread-rbwwcd` · Base: `main` @ `2288343` (Phase 0 merge).

## 0. Pre-flight (done before writing app code)
| Check | Result |
|---|---|
| PR #1 merged into `main` | Yes, merge commit `2288343`. All 10 docs on `main` byte-identical to the approved copies in project files. |
| Flutter / Dart | Flutter **3.50.3** stable (rev 493b58a7f9, 2026-12-10), Dart **3.14.3**, installed from the official release archive |
| Android SDK | Not preinstalled. Installed command-line tools to `/opt/android-sdk` after `dl.google.com` was allowed. Gradle then installed platform 36, build-tools 36.0.0, NDK 28.2.13676358, CMake 3.22.1. Java: OpenJDK 21.0.13 |
| Throwaway `material_ui` APK | `flutter create` (imports `package:material_ui/material_ui.dart`) → `flutter build apk --debug` → **✓ Built app-debug.apk** (AGP 9.3.1, Gradle 9.5.0, Kotlin 2.4.20, minSdk 24, targetSdk 36) |
| `material_ui` fallback needed? | **No.** D-2 stands (DECISIONS.md "Phase 1 additions") |

## 1. Features implemented
- **Five playable categories** (`features/puzzles/`): Memory (grid "tap the stars" with partial credit, and sequence "which was N-th?"), Number Logic (sequences, missing sign, arithmetic chains), Visual Odd-One-Out (3×3/4×4 vector shapes differing by form, fill, count or rotation), Logical Reasoning (text MCQ), Reaction/Speed (5 trials, false starts, misses, median).
- **Daily 5**: deterministic offline set per UTC date (GDD §4), fixed category order, weekday difficulty bands, same set for every player on the same bank.
- **Scoring engine** (GDD §5, integer math, max 1,000) with per-puzzle base + speed, partial credit, timeouts, reaction median with P=250/L=800.
- **Timer and answer validation**: monotonic timer that excludes pauses; time-up auto-submits; Memory display time not counted; select → Submit for every answer.
- **Feedback** after each puzzle: icon + words (never colour only), points, correct answer only after submission, explanation.
- **Results**: score count-up (static with reduced motion), accuracy x/5 and %, total time, streak change, Brain Score, per-category bars.
- **Offline persistence** (Drift/SQLite) of sessions and per-puzzle results, **resume** of interrupted sessions including the elapsed time of the current puzzle, pause on backgrounding with content hidden, exit confirmation.
- **Progression shown on Home/Results**: streak (with GDD freeze rules), Brain Score (provisional < 3 days), next reset countdown in local time, clock-tamper guard.
- **Onboarding** (3 cards, Skip on each), **Settings** (theme System/Light/Dark, sound, vibration, reduced motion, How to play, About with app ID, bank and scoring versions).
- **Light and dark themes**, Nunito font, WCAG AA colours (tested), semantics labels on shapes, tiles, timer, progress and results; 48 dp+ targets, 56 dp answers; text scale 2.0 without overflow; 600 dp centred column on tablets; portrait only.
- **Puzzle bank**: 150 puzzles (30 per category), loaded off the UI isolate and validated on every launch; build-time generator + validator; CI checks.
- **Android**: `com.inodes.brainbattle` (prod) / `com.inodes.brainbattle.dev` (dev flavor), branded launch background, no INTERNET permission in release.

Not built (out of Phase 1 scope): Practice, friend challenges, leaderboards, achievements UI, Firebase, AdMob, analytics.

## 2. Architecture and folder structure
Follows ARCHITECTURE.md §3–4. `domain/` and `core/` have **zero** Flutter/Riverpod/Drift imports (checked with grep).
```
.github/workflows/ci.yml     analyze, tests, bank + vectors freshness, debug APK
app/lib/{app,core,domain,data,features,services}   see app/README.md
app/assets/puzzles/bank_v1.json · app/assets/fonts/Nunito-Variable.ttf (+OFL)
app/tool/generate_bank.dart · app/tool/validate_bank.dart
app/drift_schemas/drift_schema_v1.json
app/test/ (unit + widget) · app/integration_test/ (device)
content/logic_v1.json (hand-written) · content/README.md
shared-test-vectors/*.json + generate_vectors.py (independent Python reference)
```
State: Riverpod 3 (`AsyncNotifier` `DailyController` orchestrates; rules live in `domain/`). Navigation: go_router (`/`, `/onboarding`, `/daily`, `/results/:dateKey`, `/settings`) with an onboarding redirect.

## 3. Important files
| File | Role |
|---|---|
| `domain/scoring.dart`, `domain/grading.dart` | GDD §5 scoring; grading per answer format |
| `domain/daily_selection.dart`, `core/hashing.dart`, `core/date_keys.dart` | GDD §4 selection, FNV-1a + Mulberry32, UTC day keys |
| `domain/puzzle_validator.dart` | GDD §3 validator (shared by app, CLI, tests) |
| `domain/progression.dart`, `domain/puzzle_timer.dart` | streaks/freezes, Brain Score, clock guard; pausable monotonic timer |
| `features/daily/daily_controller.dart` | session create/resume, timing, submit, persist, complete |
| `data/db/app_database.dart`, `data/progress_repository.dart` | Drift schema v1 and repository |
| `app/theme/brain_colors.dart` | design tokens incl. AA adjustments |
| `android/app/build.gradle.kts` | application ID, dev/prod flavors |
| `docs/DECISIONS.md`, `docs/UI_UX_SPEC.md`, `README.md` | appended Phase 1 sections only; Phase 0 text untouched |

## 4. Database schema and migrations
Drift schema **version 1** (`brain_battle.sqlite`), exported to `app/drift_schemas/drift_schema_v1.json`. `PRAGMA foreign_keys = ON`.
- `daily_sessions`: `date_key` TEXT PK (UTC `YYYY-MM-DD`), `bank_version`, `scoring_version`, `puzzle_ids` (JSON array), `current_index` (0–5), `current_elapsed_ms`, `status` (`in_progress`/`completed`), `mode` (`local`), `total_score` NULL, `started_at`, `completed_at` NULL.
- `puzzle_results`: PK (`date_key` → `daily_sessions` ON DELETE CASCADE, `position` 0–4), `puzzle_id`, `category`, `c_num`, `c_den`, `time_ms`, `timed_out`, `base_score`, `speed_score`, `answer_json` NULL, `answered_at`.
- Writes are idempotent: starting a session twice keeps the first; recording a position twice keeps the first result; result + index advance run in one transaction.
- Migrations: none yet (v1). `onUpgrade` is in place; future versions add steps and a new schema dump.
- Settings live in shared_preferences (`settings.theme|sound|haptics|reducedMotion`, `onboarding.seen`).

## 5. Packages added (resolved versions)
Runtime: `material_ui` 1.14.0, `flutter_riverpod` 3.5.0, `go_router` 18.2.1, `drift` 2.36.0, `drift_flutter` 0.3.1 (bundles `sqlite3` 3.9.3), `shared_preferences` 2.5.6, `package_info_plus` 10.2.2, `clock` 1.1.3 (fakeable time; already a Flutter transitive dependency).
Dev: `drift_dev` 2.36.0, `build_runner` 2.17.2, `flutter_lints` 6.0.0, `fake_async` (test clock), `integration_test` (SDK).
`flutter pub outdated`: all direct dependencies up to date. `url_launcher` (listed for Phase 1 in the plan) was not needed yet, so it was not added.

## 6. Commands executed (from `app/` unless noted)
```
flutter --version; flutter doctor
sdkmanager --licenses; sdkmanager platform-tools
flutter create --platforms=android mui_check && flutter build apk --debug      # throwaway, /tmp
flutter create --platforms=android --org com.inodes --project-name brain_battle app   # repo root
flutter pub add ... ; flutter pub get
dart run tool/generate_bank.dart
dart run tool/validate_bank.dart
dart run build_runner build
dart run drift_dev schema dump lib/data/db/app_database.dart drift_schemas/
python3 -I shared-test-vectors/generate_vectors.py        # repo root
flutter analyze --fatal-infos
flutter test
flutter build apk --debug --flavor dev
flutter build apk --debug --flavor prod
flutter build apk --release --flavor prod
aapt2 dump badging build/app/outputs/flutter-apk/<apk>
# Integration tests (Linux desktop build of the same app, under Xvfb; see §7):
xvfb-run flutter test integration_test/app_test.dart -d linux
```

## 7. Test results (all actually executed on 2026-12-19)
| Suite | Result |
|---|---|
| `flutter analyze --fatal-infos` | **No issues found** (0 errors, 0 warnings, 0 infos) |
| Unit tests (core, domain, data, contrast) | **75 passed**, 0 failed |
| Widget tests (Daily 5 flows, screens, memory view) | **14 passed**, 0 failed |
| Every-puzzle widget test (all 150 bank puzzles rendered on 360×640 and answered through the UI) | **150 passed**, 0 failed |
| **Total `flutter test`** | **239 passed, 0 failed, 0 skipped** (~25 s) |
| Puzzle bank validation (`tool/validate_bank.dart`) | **OK**, 150 puzzles, 0 issues |
| Shared vectors cross-check | Dart matches the independent Python reference for hashing, scoring (13 cases incl. GDD worked example 178) and daily selection (10 dates incl. DST dates and leap day) |
| Integration tests (`integration_test/app_test.dart`, 2 tests) | **2 passed** on a **Linux desktop** build (real engine, real time) under Xvfb. **Not run on Android**: no emulator (no KVM) and no device here |

What the tests cover: all five categories (every bank puzzle), Daily 5 completion and exact scoring (990 for a scripted run, 0 for wrong answers), timeouts, pause (content hidden, no timeout while paused), feedback only after submit, kill-and-relaunch resume at puzzle 3, completed state after restart, clock-moved-back guard, onboarding persistence, settings persistence, theme switching, 2.0 text scale on 360×640 and 480×1000 through a whole Daily 5, tablet max width, WCAG contrast, Drift repository behaviour, streak/freeze/Brain Score rules, UTC/DST/leap-year day keys.

Offline: the app has no network code; the release APK has **no INTERNET permission** (`aapt2` output). All tests run with no network access.

A real bug was found and fixed during testing: the Memory grid briefly showed stars on every tile during the display phase (found from screenshots; now covered by `test/features/memory_view_test.dart`).

## 8. Android build result
| Build | Result | Application ID | Label | min/target SDK | Size |
|---|---|---|---|---|---|
| `flutter build apk --debug --flavor dev` | **✓ Built** `app-dev-debug.apk` | `com.inodes.brainbattle.dev` | Brain Battle Dev | 24 / 36 | 178 MB (debug, 3 ABIs) |
| `flutter build apk --debug --flavor prod` | **✓ Built** `app-prod-debug.apk` | `com.inodes.brainbattle` | Brain Battle | 24 / 36 | 178 MB |
| `flutter build apk --release --flavor prod` | **✓ Built** `app-prod-release.apk` | `com.inodes.brainbattle` | Brain Battle | 24 / 36 | 58.6 MB (universal; per-ABI split or AAB will be ~20 MB) |
APKs contain `libsqlite3.so` for arm64-v8a, armeabi-v7a, x86_64, the bank and the font. Release builds are signed with the debug key until Phase 5 (do not upload them).

## 9. Evidence of working UI
Screenshots captured from the real app (Linux desktop build at a 412×892 dp phone size, 2× scale) during a scripted Daily 5: `docs/phase1-screens.png` (contact sheet) and the 18 full-size PNGs in the project files under `brain-battle/phase1-screenshots/`: onboarding, Home (dark/light, before/after), intro, Memory display/answer, feedback (correct/wrong), Number Logic, Odd-One-Out, Logic, pause, Reaction, Results, Settings.

## 10. Known bugs and unresolved issues
- **Not yet run on an Android device or emulator.** Android builds succeed, but on-device behaviour (haptics, sound, lifecycle pause, performance, TalkBack) needs Faiz's phone — steps in §14.
- **Puzzle content needs human review** (TEST_PLAN §8). The 150 items are marked `approved` so they are playable, but they were drafted by Claude (Logic by hand, others by the generator).
- Reaction timing resolution is one frame (~8–16 ms); fine for a casual offline score.
- Reaction is not fully screen-reader accessible (as planned); the alternate cue is a vibration/click when the target appears.
- Sound is the platform click only; no bundled sound effects.
- App icon is still the Flutter default (store assets are Phase 5).
- An unfinished Daily 5 from a previous UTC day is not resumable after midnight (it simply doesn't count); a Daily 5 started before midnight can be finished.
- Golden (pixel) tests from TEST_PLAN §3 are not added yet; screenshots and layout/overflow tests cover the UI for now.

## 11. Security and performance
- Public repo: no keys, credentials, signing files or config committed; `.gitignore` covers `key.properties`, keystores, `config/*.json`, service accounts. No network code, no analytics, no ads, no Firebase.
- Release manifest requests no permissions besides the AndroidX dynamic-receiver one; no INTERNET.
- Offline results are local only (`mode = local`) and never competitive (D-7). Clock moved back cannot start a new daily.
- Bank parsing and validation run in a background isolate; 150 puzzles validate in milliseconds. DB writes are small transactions. Timer ticks at 5 Hz only while a puzzle is running.
- CI (`.github/workflows/ci.yml`) installs Flutter from Google's official archive (no third-party actions besides `actions/checkout` and `actions/setup-java`), with read-only permissions.

## 12. GitHub
Branch `claude/project-thread-rbwwcd`, commit `87fa939` (plus this report update), PR [#2](https://github.com/saleleadsnet/brain-battle/pull/2) against `main`. Not merged; waiting for approval.

## 13. Phase 1 acceptance checklist
| Item | Status |
|---|---|
| Flutter foundation, approved folder structure | ✓ |
| Theme + reusable components (PrimaryButton, SecondaryButton, StatCard, CategoryChip, PuzzleTimerBar, ProgressDots, AnswerOption, StateView, ShapeView) | ✓ |
| Navigation and screens | ✓ |
| Drift/SQLite database | ✓ |
| Puzzle bank loading + validation | ✓ |
| Memory · Number Logic · Odd-One-Out · Logic · Reaction playable | ✓ (all 150 puzzles tested) |
| Daily 5, deterministic UTC selection | ✓ |
| Scoring (max 1,000) | ✓ |
| Timer + answer validation | ✓ |
| Results with score, accuracy, time, category breakdown | ✓ |
| Offline persistence + resume | ✓ |
| Onboarding + settings | ✓ |
| Light + dark themes | ✓ |
| Responsive + accessibility foundations | ✓ |
| `flutter pub get`, `flutter analyze` 0 issues | ✓ |
| Unit, widget, bank validation tests | ✓ 239 passed |
| Integration tests | ✓ on Linux desktop; Android run pending (§14) |
| Android debug APK built, package ID verified | ✓ |
| On-device check of all categories, restart and offline | Pending Faiz (§14) |

## 14. Manual actions for Faiz
1. Review and approve/merge the Phase 1 PR (not merged by Claude).
2. On-device check (≈15 minutes), with Flutter 3.50.3 and Android Studio installed:
   ```
   git fetch origin claude/project-thread-rbwwcd && git checkout claude/project-thread-rbwwcd
   cd app && flutter pub get
   flutter run --flavor dev                         # phone connected with USB debugging
   flutter test integration_test --flavor dev       # automated on-device run
   ```
   Or install the debug APK directly: `flutter build apk --debug --flavor dev` then `adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk`.
   Then by hand, with **airplane mode on** the whole time:
   - Fresh install → onboarding (try Skip) → Play → finish all five puzzles; check each category, the feedback screens and the Results screen.
   - Clear the app's storage (Settings → Apps → Brain Battle Dev → Storage → Clear), start again, answer two puzzles, then swipe the app away in recent apps. Reopen: Home must show "Resume 3/5", and the Daily 5 must continue at puzzle 3.
   - During a timed puzzle press Home, wait, come back: the puzzle is hidden behind "Paused" and the timer has not moved.
   - Change theme, sound, vibration and reduced motion in Settings, force-stop the app, reopen: the choices are kept.
   - Turn on TalkBack and listen to a puzzle; set the system font size to the largest and check nothing is cut off.
3. Review the 150 puzzles (`app/assets/puzzles/bank_v1.json`, or `content/logic_v1.json` for Logic) and tell Claude which to change.
4. Optional: enable GitHub secret scanning and push protection on the public repo (Settings → Code security).

## 15. Phase control
Phase 2 has **not** started. No Phase 2 code (practice, friend challenges, achievements UI, sharing) was written. Development is stopped pending review.
