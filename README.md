# Brain Battle – Daily Mind Arena

Android-first casual brain-training game: a Daily 5 puzzle set, streaks, friend challenges and (later) verified leaderboards.

**Current phase:** Phase 1 (Flutter foundation + offline Daily 5) – in review. Phase 0 approved 2026-12-19.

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
dart run tool/validate_bank.dart             # puzzle bank validator
dart run tool/generate_bank.dart             # regenerate the bank from content/ (authoring only)
dart run build_runner build                  # after changing the Drift schema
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

## Layout
`app/` Flutter app · `content/` puzzle authoring sources · `shared-test-vectors/` scoring/selection vectors shared with the future backend · `.github/workflows/ci.yml` CI. `firebase/` arrives in Phase 3. See ARCHITECTURE.md §3.

## Secrets
Never commit service-account keys, signing keys, `config/*.json` with real IDs, or `key.properties`. See `.gitignore`.
