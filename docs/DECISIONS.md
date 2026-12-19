# Brain Battle – Decisions, Assumptions, Open Questions

Status: Phase 0 · Last updated: 2026-12-19
Each decision is "proposed" until Faiz approves Phase 0; approval of Phase 0 approves these unless an item is changed.

## Decisions (proposed)

| ID | Decision | Why | Alternatives considered |
|---|---|---|---|
| D-1 | Flutter stable **3.50.x** / Dart 3.14 (3.50.3 current on 2026-12-19) | Latest stable; all chosen plugins support it | Older 3.4x: no benefit |
| D-2 | Use **`material_ui`** package instead of bundled `flutter/material.dart` | Bundled Material is deprecated in Flutter 3.50 (docs.flutter.dev) | Bundled library: works today but needs migration later |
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

## Assumptions
- A1. Faiz will create the Play Console account; account type (personal vs organization) is open (Q3).
- A2. No Firebase project, AdMob account or Play Console app exists yet (none was found or provided). Nothing in these docs claims otherwise.
- A3. Faiz has at least one physical Android phone for device testing; the cloud container has no Android emulator.
- A4. English (en) only at launch; spelling uses neutral/US English and avoids region-specific idioms and units.
- A5. KPI targets in PRD §6 are hypotheses.
- A6. Faiz (or someone Faiz chooses) reviews puzzle content; Claude can draft puzzles for review.
- A7. The GitHub repo is `saleleadsnet/brain-battle` (private), pending creation by Faiz because the GitHub App could not create it.

## Open questions
Not blocking Phase 0. Q1 must be answered before Phase 1 ends; others by the phase noted.

| ID | Question | Needed by | Default if no answer |
|---|---|---|---|
| Q1 | Android package name / application ID (permanent once published), e.g. `com.saleleads.brainbattle`? Do you own a domain to use? | Phase 1 | `com.saleleads.brainbattle` |
| Q2 | Is a single global UTC reset acceptable? (US East players get new puzzles at 7 PM EST / 8 PM EDT.) | Phase 1 | Yes (D-5) |
| Q3 | Play Console account: personal (needs 12-tester/14-day closed test) or organization (needs D-U-N-S)? | Phase 5 | Personal |
| Q4 | Who reviews puzzle content, and is ~600 daily + 300 practice puzzles at launch OK, or start smaller (e.g. 60/category) and grow? | Phase 1 | Start 30/category in Phase 1, reach 120/category by Phase 5 |
| Q5 | Support/contact email to publish in the app and store listing (must not be a personal address you'd rather keep private) | Phase 5 | Placeholder until provided |
| Q6 | Brand: any existing logo/colour preferences, or should Phase 1 use the palette in UI_UX_SPEC.md? | Phase 1 | Use spec palette |

## Deferred features (not in v1)
Real-time multiplayer and live chat · social feed, public messaging, user-generated content · live AI puzzle generation · subscriptions, IAP, virtual currencies · tournaments · native ads, app-open ads · push notifications (strong v1.1 candidate for streak reminders) · iOS release · localisation · remote puzzle CMS/editor UI · avatars beyond a small bundled set · friend lists/follows.
