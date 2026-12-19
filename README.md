# Brain Battle – Daily Mind Arena

Android-first casual brain-training game: a Daily 5 puzzle set, streaks, friend challenges and (later) verified leaderboards.

**Current phase:** Phase 0 (planning) – awaiting review. No app code exists yet.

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

## Planned layout
See ARCHITECTURE.md §3 (`app/`, `content/`, `firebase/`, `shared-test-vectors/`).

## Secrets
Never commit service-account keys, signing keys, `config/*.json` with real IDs, or `key.properties`. See `.gitignore`.
