# Brain Battle – Daily Mind Arena: Product Requirements (PRD)

Status: Phase 0 draft for review · Last updated: 2026-12-19 · Owner: Faiz

## 1. Summary

Brain Battle is an Android-first casual brain-training game. Each day every player gets the same **Daily 5**: one short puzzle from each of five categories. Players earn a score, keep a streak, compare with friends through a share code, and (once secure validation exists) climb daily and weekly leaderboards.

**Core promise:** Challenge Your Brain. Beat Your Friends. Rule the Arena.

## 2. Goals and non-goals

### Goals (MVP)
1. A complete, stable, offline-capable daily loop: open → play Daily 5 (≈3–5 min) → results → share → come back tomorrow.
2. Fair, deterministic, testable scoring that is identical for every player on the same challenge.
3. Lightweight install (target < 30 MB download, hypothesis) and fast cold start (target < 2 s to interactive Home on a mid-range device, hypothesis).
4. Accessible and welcoming to a worldwide English-speaking audience (USA, UK, Canada, Australia first).
5. Conservative, policy-compliant AdMob monetization that never interrupts gameplay.
6. Total launch spend ≤ USD 300 (see COST_AND_RELEASE_PLAN.md).

### Non-goals (first release) — see DECISIONS.md §Deferred
Real-time multiplayer, chat, social feed, user-generated public content, live AI puzzle generation, subscriptions/IAP/virtual currencies, tournaments, any feature with material backend or moderation cost before retention is proven.

## 3. Target users

| Persona | Need | What we give them |
|---|---|---|
| "Coffee-break Casey" (25–55, commuter) | A quick daily mental workout | Daily 5 in under 5 minutes, streaks |
| "Competitive Chris" (18–35) | Bragging rights | Share codes, leaderboards, Brain Score |
| "Family-group Fatima" (30–60) | Something to share in a group chat | Shareable result card (emoji grid, no spoilers) |

Target audience for Play Console: adults (18+) at launch; see DECISIONS.md D-14. The game is not designed for children.

## 4. Scope

### 4.1 MVP features (by phase)

| # | Feature | Phase | Needs internet? |
|---|---|---|---|
| F1 | Bundled, reviewed puzzle bank (JSON, versioned, validated) | 1 | No |
| F2 | Five categories: Memory, Number Logic, Visual Odd-One-Out, Logical Reasoning, Reaction/Speed | 1 | No |
| F3 | Daily 5 (deterministic per UTC date), offline play | 1 | No |
| F4 | Deterministic scoring, results screen with category breakdown | 1 | No |
| F5 | Design system, navigation, onboarding, settings (sound/haptics/reduced motion) | 1 | No |
| F6 | Daily streaks, achievements, Brain Score progression | 2 | No |
| F7 | Practice mode (replayable, never affects daily/leaderboard) | 2 | No |
| F8 | Shareable result card (text + image) | 2 | No (share sheet) |
| F9 | Friend challenge via offline share code; deep link optional | 2 | No |
| F10 | Optional account: anonymous-first Firebase Auth, link Google account | 3 | Yes |
| F11 | Server-validated daily submissions (Cloud Functions) | 3 | Yes |
| F12 | Daily & weekly global leaderboards | 3 | Yes |
| F13 | Server-backed friend challenges (verified creator score, expiry) | 3 | Yes |
| F14 | Account and data deletion (in-app + web) | 3 | Yes |
| F15 | AdMob: rewarded (practice only), interstitial (natural breaks), banner (non-gameplay screens) + UMP consent | 4 | Yes (ads) |
| F16 | Analytics, Crashlytics, Remote Config | 4 | Yes (queues offline) |
| F17 | QA hardening, store listing, privacy policy, signed release | 5 | — |

### 4.2 Requirements per feature (acceptance level)

**F3 Daily 5**
- Exactly one puzzle per category, in a fixed order: Memory → Number Logic → Visual Odd-One-Out → Logical Reasoning → Reaction/Speed.
- The set for a given UTC date is identical for all players on the same puzzle-bank version (offline) or the same server challenge (online, Phase 3).
- A daily attempt can be completed once per day for competitive purposes. Replays of today's set are allowed only as "practice" and are labelled as such.
- If the app is killed mid-challenge, progress resumes at the current puzzle; a puzzle that was in progress is restarted with its timer reset only in offline mode. In verified online mode (Phase 3) the server clock continues (see GDD §6.4).

**F4 Scoring & results** — formula in GDD.md §5. Results show total score (0–1000), accuracy (x/5), total time, per-category score, streak change, and a Share action.

**F6 Streaks** — a streak day counts when the Daily 5 for that UTC date is completed (all 5 puzzles attempted, regardless of correctness). One "streak freeze" earned per 7-day streak (max 2 held), applied automatically. Rules in GDD.md §7.

**F7 Practice** — choose a category or "mixed"; puzzles drawn from the practice pool; no streak or leaderboard effect; rewarded ad may grant a hint or retry (Phase 4).

**F9 Friend challenge** — creating a challenge produces a short code (e.g. `BB-7K4Q-X9MD`) and share text. The recipient enters/opens the code and plays the identical set. Offline codes carry an unverified creator score for casual comparison; server challenges (Phase 3) carry a verified score.

**F12 Leaderboards** — only shown once F11 is live. Daily (UTC date) and weekly (ISO week, UTC). Top 100 plus the player's own rank. Requires an account (anonymous is fine) and an internet connection; states for loading/empty/offline/signed-out.

**F14 Deletion** — Settings → Account → Delete account removes Auth user, profile, attempts and leaderboard entries; a public web page explains how to request deletion without the app (Play requirement, verified 2026-12-19).

### 4.3 Explicitly out of scope for v1
Listed in DECISIONS.md §Deferred. Native ads, iOS release, localisation beyond English, puzzle editor UI, push notifications (candidate for v1.1 to support streaks).

## 5. User flows

1. **First launch:** Splash → Onboarding (3 cards, skippable) → Home → "Play Daily 5".
2. **Daily loop:** Home → Puzzle intro (category, instructions) → Gameplay → Answer feedback → next puzzle (×5) → Results → Share / Home.
3. **Interrupted play:** app backgrounded → pause overlay on return; app killed → Home shows "Resume Daily 5".
4. **Practice:** Home → Practice → category → puzzle loop → summary (optional rewarded hint/retry, Phase 4).
5. **Friend challenge (send):** Results or Home → Challenge a Friend → code + share sheet.
6. **Friend challenge (receive):** link or Home → "Enter code" → challenge details → play → comparison screen.
7. **Leaderboard (Phase 3):** Home → Leaderboard → Daily/Weekly tabs; signed-out users see a prompt that explains anonymous play is enough.
8. **Account (Phase 3):** Settings → "Save your progress" → link Google → done; Delete account path in same section.

Screen map and states: UI_UX_SPEC.md.

## 6. Success metrics (hypotheses, not guarantees)

| Metric | Initial target (hypothesis) |
|---|---|
| D1 retention | ≥ 30% |
| D7 retention | ≥ 12% |
| Daily 5 completion rate (started → completed) | ≥ 80% |
| Share rate (completions with a share) | ≥ 5% |
| Friend challenge conversion (opened → completed) | ≥ 40% |
| Crash-free users | ≥ 99.5% |
| Rewarded opt-in (offered → completed) | ≥ 20% |
| Ad impressions / DAU | ≤ 4 (cap, not goal) |

Event definitions: ARCHITECTURE.md §8.

## 7. Constraints
- Budget USD 300 ceiling (planning constraint).
- No runtime generative-AI dependency.
- Android first (Play target API 36 required as of 2026-12-19); architecture must allow iOS later without a rewrite.
- App must remain fully usable for offline play when network, Firebase or ads are unavailable.

## 8. Milestones
See COST_AND_RELEASE_PLAN.md §5 for phase-by-phase milestones and exit criteria.
