# Brain Battle – Daily Mind Arena

Android-first casual brain-training game: a Daily 5 puzzle set, streaks, Practice mode, achievements, offline friend challenges and (later) verified leaderboards.

**Current phase:** Phase 3 (Firebase: accounts, verified Daily, leaderboards, verified challenges, sync) – in review, PR not merged, nothing deployed. Phase 2 merged 2026-12-21; Phase 1 merged 2026-12-19; Phase 0 approved 2026-12-19.

## Build and run (app/)
Requires Flutter 3.50.3 (Dart 3.14.3) and the Android SDK (platform 36).

```bash
cd app
flutter pub get
flutter run --flavor dev                     # com.inodes.brainbattle.dev on a device/emulator
flutter build apk --debug --flavor dev       # build/app/outputs/flutter-apk/app-dev-debug.apk
flutter analyze
flutter test                                 # unit + widget tests (no device needed)
flutter test integration_test --flavor dev   # on a connected Android device/emulator
dart run tool/validate_bank.dart             # validates the Daily and Practice banks (and that they share nothing)
dart run tool/generate_bank.dart             # regenerate both banks from content/ (authoring only)
python3 -I ../shared-test-vectors/generate_vectors.py   # regenerate shared vectors (Daily, scoring, challenge codes)
dart run build_runner build                  # after changing the Drift schema
```

Without a settings file the app is fully offline. For the online features, see [docs/PHASE3_SETUP.md](docs/PHASE3_SETUP.md):
```bash
flutter run --flavor dev --dart-define-from-file=../config/dev.json
```

## Backend (firebase/)
Requires Node 22 and Java 25 for the emulators. No Firebase project is needed for the tests.
```bash
cd firebase
npm --prefix functions ci && npm --prefix functions run build
npm --prefix functions run test:unit
E="npx --prefix functions firebase emulators:exec --project demo-brain-battle"
$E --only firestore "npm --prefix functions run test:emulator"
$E --only auth,firestore,functions "npm --prefix functions run test:e2e"
$E --only auth,firestore,functions "npm --prefix functions run test:app"   # the app against the server
```

Development project, once it exists (it refuses any other project):
```bash
node firebase/dev.mjs config <google-services.json>   # writes config/dev.json (ignored by Git)
node firebase/dev.mjs login
node firebase/dev.mjs deploy
node firebase/dev.mjs verify
```

## Docs
| File | Contents |
|---|---|
| [docs/PRD.md](docs/PRD.md) | Product requirements, MVP scope, user flows, metrics |
| [docs/GDD.md](docs/GDD.md) | Gameplay loops, categories, scoring, progression, challenges |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | App/backend architecture, data flow, threat model, dependencies, analytics |
| [docs/FIREBASE_SCHEMA.md](docs/FIREBASE_SCHEMA.md) | Firestore collections, rules, indexes, retention |
| [docs/ADMOB_PLAN.md](docs/ADMOB_PLAN.md) | Ad placements, frequency, consent, test/prod setup |
| [docs/UI_UX_SPEC.md](docs/UI_UX_SPEC.md) | Screens, states, design system, accessibility |
| [docs/TEST_PLAN.md](docs/TEST_PLAN.md) | Unit, widget, integration, emulator, manual testing |
| [docs/COST_AND_RELEASE_PLAN.md](docs/COST_AND_RELEASE_PLAN.md) | Budget, Firebase cost controls, Play checklist, milestones |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Decisions, assumptions, open questions, deferred features |
| [docs/PHASE0_REPORT.md](docs/PHASE0_REPORT.md) | Phase 0 findings, acceptance checklist, handover |
| [docs/PHASE1_REPORT.md](docs/PHASE1_REPORT.md) | Phase 1 implementation, test results, build evidence, handover |
| [docs/PHASE1_FINAL_REVIEW.md](docs/PHASE1_FINAL_REVIEW.md) | Phase 1 review before merge (fixes, puzzle review) |
| [docs/PHASE1_FINAL_ACCEPTANCE_REPORT.md](docs/PHASE1_FINAL_ACCEPTANCE_REPORT.md) | Phase 1 acceptance on `main`, content readiness, phone checklist |
| [docs/PHASE2_REPORT.md](docs/PHASE2_REPORT.md) | Phase 2 features, schema, challenge codes, tests, builds, manual test steps; final acceptance in §19 |
| [docs/PHASE3_PLAN.md](docs/PHASE3_PLAN.md) | Phase 3 plan and design conflicts |
| [docs/PHASE3_SETUP.md](docs/PHASE3_SETUP.md) | Creating the development project, deploying, TTL, App Check |
| [docs/PHASE3_PHONE_TESTS.md](docs/PHASE3_PHONE_TESTS.md) | The 15 phone tests: who does them and results |
| [docs/COMPETITIVE_CONTENT_PLAN.md](docs/COMPETITIVE_CONTENT_PLAN.md) | How the private online puzzles get written, reviewed and imported |
| [docs/PHASE3_REPORT.md](docs/PHASE3_REPORT.md) | Phase 3 result, tests, security review, manual steps |

## Layout
`app/` Flutter app · `content/` puzzle authoring sources · `shared-test-vectors/` scoring, Daily selection and challenge-code vectors shared with the future backend · `.github/workflows/ci.yml` CI. `firebase/` functions, rules, indexes, account-deletion page · `config/` settings per Firebase project (only the example is committed). See ARCHITECTURE.md §3.

## Secrets
Never commit service-account keys, signing keys, `config/*.json` with real IDs, `google-services.json`, `key.properties`, or a real online puzzle. See `.gitignore`.
