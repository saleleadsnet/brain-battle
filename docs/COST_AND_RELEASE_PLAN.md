# Brain Battle – Cost & Release Plan

Status: Phase 0 plan · Last updated: 2026-12-19
Prices and policies below were checked on official pages on 2026-12-19. They change; re-check before spending. The USD 300 ceiling is a planning constraint, not a guarantee.

## 1. Budget (USD)

| Item | Expected | Notes / source |
|---|---|---|
| Google Play developer registration | **25** (one-time) | Play Console Help "Get started with Play Console" (US$25; needs ID + credit card in your legal name; prepaid cards not accepted) |
| Firebase (Spark during Phases 1–2, Blaze from Phase 3) | **0–5 / month** at MVP scale | Cloud Functions require Blaze (Firebase Functions FAQ). Blaze keeps the no-cost quotas. |
| Domain for privacy policy / app links / app-ads.txt | 0–15 / year (optional) | Firebase Hosting default `*.web.app` domain is free and acceptable for privacy policy and deletion page; a custom domain looks more trustworthy and is needed if the AdMob developer website must be a domain you own. |
| GitHub | 0 | Public repo; Actions standard runners free for public repos. Never commit secrets or real ad/Firebase config |
| Fonts, icons | 0 | Open-licence (OFL/Apache) only |
| Test devices | 0 (use own phone) | A low-end used Android phone (~40–70) is a useful optional buy |
| Closed testing (12 testers) | 0 | Friends/family/communities; avoid paid tester services (policy and quality risk) |
| Contingency | remainder | Taxes/currency conversion, unexpected Firebase usage |
| **Planned total** | **≈ 25–110** | Leaves ≥ 190 headroom under the 300 ceiling |

### Firebase usage estimate (counted from the Phase 3 code, not measured)
Per daily active user and day, assuming one verified Daily, 1.5 leaderboard views and 2 syncs: about **165 reads** (Daily 55, leaderboards 90, sync 20), **18 writes**, **16 function calls** (12 for the Daily). This replaces the Phase 0 guess of 90 / 10 / 8.

| DAU | Reads/day | Writes/day | Function calls/month | Expected cost |
|---|---|---|---|---|
| 100 | 17k | 2k | 48k | 0 (inside the free quota) |
| 300 | 50k | 5k | 144k | 0; the read quota is just reached |
| 1,000 | 165k | 18k | 480k | about USD 1–3 / month, reads only |
| 10,000 | 1.65M | 180k | 4.8M | about USD 30–60 / month; review the design before this |

The amounts use Firestore rates of roughly USD 0.03–0.06 per 100k reads and 0.09–0.18 per 100k writes, which were **not** re-checked; look them up for `us-central1` before spending. Free quotas (Firebase pricing page, 2026-12-21): Firestore 50k reads, 20k writes, 20k deletes a day, 1 GiB; Functions 2M calls (then USD 0.40 per million), 400k GB-s, 200k CPU-s a month; Auth 50k monthly users; Cloud Build 120 minutes a day; Cloud Scheduler 3 jobs free per account, then USD 0.10 per job and month (this project has 1). App Check has no charge.

First saving if reads grow: keep the top 50 of each board in one document, refreshed every minute, which cuts leaderboard reads by about 98%.

## 2. Firebase cost controls (Phase 3 setup checklist)
- [ ] Separate `brain-battle-dev` and `brain-battle-prod` projects.
- [ ] Cloud Billing budget with alerts at 25%, 50%, 90%, 100% of **USD 10/month**. These alerts only notify. Cloud Functions also offers a **spend cap budget** that pauses the functions for the rest of the month; set one. Firestore has none.
- [ ] Functions spend cap / `maxInstances` (5–10) per function, small memory, short timeouts.
- [ ] App Check enforced on callable functions (always) and on Firestore **straight after the first phone works**, not weeks later: guests can sign up freely, and Firestore has no spend cap (D-78).
- [ ] No realtime listeners on leaderboards; page size 50; 60 s client cache.
- [ ] Firestore TTL policies for attempts/leaderboards (FIREBASE_SCHEMA.md §5).
- [ ] Remote Config fetch interval ≥ 12 h in production (stays far under 100k/day).
- [ ] Artifact Registry cleanup policy for function images (first 500 MB free).
- [ ] Optional: budget Pub/Sub → function that disables billing at a hard limit (documented Google pattern) — decide at Phase 3.

## 3. Google Play requirements that affect the plan (verified 2026-12-19)
- **Target API level:** new apps and updates must target **Android 16 (API 36)** since 2026-08-31.
- **Personal accounts created after 2023-11-13:** closed test with **≥ 12 testers opted in for 14 consecutive days** before applying for production access; also device verification via the Play Console mobile app. This adds ≥ 2 weeks to launch. (Organization accounts are exempt but need a D-U-N-S number.)
- **Android developer verification:** Play apps must be registered; apps using Play App Signing are claimed automatically.
- **Account deletion:** apps that let users create accounts need an in-app deletion path **and** a web link to request deletion.
- **Data safety form, content rating questionnaire, target audience & content, ads declaration, privacy policy URL** are required before release.

## 4. Release steps (Phase 5)
1. Create Play Console account (personal or organization — DECISIONS.md D-15), pay fee, complete identity + device verification.
2. Create app "Brain Battle – Daily Mind Arena", package `com.inodes.brainbattle` (permanent; chosen 2026-12-19).
3. Generate upload key locally (`keytool`), store it outside the repo with backups; enrol in Play App Signing.
4. Build `flutter build appbundle --release --flavor prod` with R8; check size and that demo ad IDs are absent.
5. Host privacy policy, terms, account-deletion page and `app-ads.txt` on Firebase Hosting (HTTPS).
6. Complete store listing (title ≤ 30 chars, short description ≤ 80, full description, icon, feature graphic, screenshots), Data safety, content rating, target audience 18+, ads = yes.
7. Internal testing track → fix → **closed testing with ≥ 12 testers for 14 days**, collecting feedback and crash data.
8. Apply for production access; staged rollout 10% → 50% → 100% while watching Crashlytics and ANRs.
9. Link app in AdMob after it is live; publish consent messages; verify app-ads.txt.

## 5. Milestones (estimates; depend on Faiz's review speed)

| Phase | Deliverable | Exit criteria | Est. effort |
|---|---|---|---|
| 0 | 9 planning docs | Faiz approves docs and open decisions | done pending review |
| 1 | Flutter foundation + offline Daily 5 | All 5 categories playable offline, scoring tests green, bank ≥ 30/category validated (full 120 by Phase 5) | 1–2 weeks |
| 2 | Streaks, achievements, practice, result card, offline friend codes | Unit/widget tests green; codes round-trip across installs | ~1 week |
| 3 | Firebase: auth, Firestore, Functions, rules, verified submissions, leaderboards, deletion | Rules + function emulator tests green; budget alerts set | 1–2 weeks |
| 4 | AdMob (test), UMP, Remote Config, Analytics, Crashlytics | Ad checks pass; no ads in gameplay | ~1 week |
| 5 | QA, content to full size, store assets, signed build, closed test | Release gate (TEST_PLAN §9); 14-day closed test complete | 1 week + 14 days test |

**Daily content gap (recorded 2026-12-19, Phase 2 final review):** the Daily pool has 150 puzzles (30 per category); the launch target is 600 (120 per category), a gap of **450** (90 per category). Not generated in Phase 2. Planned: Phase 3 decides how Daily content is delivered (bundled or server-only competitive pool) and starts the expansion; Phase 4 finishes it, so the full pool and its human review are done before the Phase 5 closed test. Generated categories (Memory, Number Logic, Odd-One-Out, Reaction) take hours with the generator; about 90 Logical Reasoning items need hand-writing and review. The Daily and Practice pools stay in separate files, and the validator rejects any shared id or content.

## 6. Revenue expectations
None are assumed. AdMob approval and earnings are not guaranteed; conservative ad frequency will produce modest revenue at MVP scale. The first goal is retention evidence (D1/D7), not revenue.
