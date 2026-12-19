# Phase 0 Report – Discovery, PRD/GDD, Architecture

Date: 2026-12-19 · Status: **Delivered, awaiting Faiz's approval.** Phase 1 has not started.

## Findings

**What exists**
- The brief (`Brain_Battle_Claude_Development_Master_Prompt.docx`) in the project files. Its START PROMPT matches the chat message.
- GitHub: none of the 10 repositories visible to this session is a Brain Battle repo. No code, Firebase project, AdMob account or Play Console app was found or provided.
- Dev container: Linux, 4 CPUs, 15 GB RAM, Node 22, OpenJDK 21, Python 3.13, git. Network can reach pub.dev, npm and the Flutter SDK download bucket.

**What is missing**
- Flutter SDK, Android SDK, Firebase CLI (installable in Phase 1/3).
- No KVM in the container, so no Android emulator here. Device and integration testing needs Faiz's machine/phone.
- The GitHub repo: Claude could not create it (GitHub App lacks repo-creation permission); Faiz created `saleleadsnet/brain-battle` and the docs were pushed on branch `phase-0-docs`.

**Blockers**
- None.

**Notable current facts (verified 2026-12-19)**
- Flutter stable 3.50.3 / Dart 3.14.3; bundled Material library deprecated in 3.50 → use `material_ui` (re-verified after review, with a dependency-resolution check; see DECISIONS.md "Verification: D-2").
- Google Play requires target API 36 for new apps/updates (since 2026-08-31).
- Personal Play accounts created after 2023-11-13 need a 12-tester, 14-day closed test before production.
- Cloud Functions require the Blaze plan; budgets alert but don't cap.
- Remote Config fetches above 100k/day are billed since 2026-09-01.

## 1. Files created
`README.md`, `.gitignore`, `docs/PRD.md`, `docs/GDD.md`, `docs/ARCHITECTURE.md`, `docs/FIREBASE_SCHEMA.md`, `docs/ADMOB_PLAN.md`, `docs/UI_UX_SPEC.md`, `docs/TEST_PLAN.md`, `docs/COST_AND_RELEASE_PLAN.md`, `docs/DECISIONS.md`, `docs/PHASE0_REPORT.md`.

## 2. Architecture decisions
See DECISIONS.md D-1 … D-17. Headline: offline-first Flutter app with pure-Dart domain logic; UTC daily reset; integer scoring (max 1000); server-only competitive pool with Cloud Functions recomputing all leaderboard scores; offline friend codes first, server codes later; conservative ads with Remote Config caps.

## 3. Commands run
- Inspected environment (`ls`, `which`, `java -version`, `nproc`, `free`, `/dev/kvm` check).
- Converted the brief with `pandoc` to read it.
- Queried pub.dev and npm registries for current package versions; read the Flutter release index for the current stable.
- `gh api` repo creation (refused, see Blockers).
- `git init`, initial commit pushed to `main`, docs pushed to `phase-0-docs` with a PR.

## 4. Tests and results
None. Phase 0 has no code, so no tests were run.

## 5. Known issues
- `google_sign_in` 7.2.0 was last published 2025-09; compatibility with Flutter 3.50 to be confirmed in Phase 3.
- Firestore per-operation prices for the chosen region not yet confirmed (estimates in COST_AND_RELEASE_PLAN.md are assumption-based).
- Reaction/Speed timing can only be bounded, not proven, server-side (accepted residual risk, ARCHITECTURE.md T3).

## 6. Security / cost implications
No services created, no spend. Phase 3 moves Firebase to Blaze (pay-as-you-go): mitigated by budget alerts, function instance caps, App Check, TTL cleanup. Expected launch spend ≈ USD 25–110 of the 300 ceiling.

## 7. Manual verification steps for Faiz
1. Read DECISIONS.md and answer or accept defaults for Q2–Q6 (Q1 answered: `com.inodes.brainbattle`).
2. Skim GDD.md §5 (scoring) and §8 (friend codes): these are the rules everything else is built on.
3. Check ADMOB_PLAN.md §2–3 match how aggressive you want ads to be.
4. Review and merge the Phase 0 PR.

## 8. Acceptance checklist
- [x] Repository and environment inspected; findings reported
- [x] PRD with MVP / non-MVP scope and user flows
- [x] GDD with loops, categories, scoring, progression, challenges
- [x] Architecture, data flow, dependency plan (versions verified), iOS readiness
- [x] Firestore schema, rules sketch, indexes, retention
- [x] Threat model
- [x] AdMob placements, frequency, consent, test/prod separation
- [x] UI/UX screens, states, design system, accessibility
- [x] Test strategy for all levels
- [x] Cost plan, Firebase controls, Play checklist, milestones
- [x] Decisions, assumptions, open questions, deferred features
- [x] Docs pushed to GitHub (PR open)
- [ ] Faiz's approval

## Review corrections (2026-12-19, after Faiz's review)
1. `material_ui` / Material deprecation re-verified against docs.flutter.dev, the Flutter 3.50 blog and pub.dev, plus a throwaway `flutter create` + `pub get` + `analyze` + `test` on Flutter 3.50.3. Confirmed; D-2 unchanged. Android build check deferred to Phase 1 start (no Android SDK here).
2. DECISIONS.md A7: repository is public (verified via GitHub API); added the secret-handling consequences. Cost and test plans updated for public-repo CI.
3. Q1 answered: package `com.inodes.brainbattle`.
No other decisions changed.

## 9. Handover note for a fresh chat
```
PROJECT: Brain Battle – Daily Mind Arena
CURRENT PHASE: 0
PHASE STATUS: Delivered – awaiting approval
REPOSITORY / BRANCH: saleleadsnet/brain-battle, branch phase-0-docs (PR to main); docs also in project files /brain-battle/
LATEST COMMIT: see phase-0-docs branch
WHAT HAS BEEN COMPLETED: 9 Phase 0 docs + report
FILES / MODULES CHANGED: README.md, .gitignore, docs/*.md
TESTS RUN AND EXACT RESULTS: none (no code)
KNOWN BUGS / BLOCKERS: no emulator in cloud container
DECISIONS APPROVED: none yet (D-1..D-17 proposed)
OPEN QUESTIONS: DECISIONS.md Q2–Q6 (Q1 answered: com.inodes.brainbattle; repo is public)
NEXT AUTHORIZED TASK: none until Faiz approves Phase 0; then Phase 1 (Flutter foundation + offline Daily 5)
```
