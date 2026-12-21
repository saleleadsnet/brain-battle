# Brain Battle – Phase 3 Report

Date: 2026-12-21 · Branch `claude/project-thread-wypl0l` · Pull request [#4](https://github.com/saleleadsnet/brain-battle/pull/4) (not merged) · Base: `main` at `5222eef`
Status words: **PASS** = run and passed, **NOT RUN** = nobody ran it, **BLOCKED** = can't be run until the named thing exists.

**In short:** the backend and the online parts of the app are built and pass every test that can run without a Firebase project. Nothing is deployed, and nothing has been tried on a phone or in production. That needs the owner's Firebase project (docs/PHASE3_SETUP.md).

## 1. Phase 2 final acceptance
**ACCEPTED.** The owner approved Phase 2 and its merge on 2026-12-21. PR #3 is merged as `5222eef`, with all four CI jobs green on its last commit `ef1df2e`. Phone smoke test: PASS, reported by the owner. Full record: PHASE2_REPORT §19.

## 2. Phase 2 defects
| Item | Status |
|---|---|
| R6: time of one puzzle carried over to the next after a background switch | FIXED (`f2815e6`) |
| R7: history list missed the word "unverified" | FIXED (`00ecc98`) |
| Nine earlier review defects, challenge-code typos, flagged puzzles | FIXED, rechecked |
| Known open defects | None |
| Daily content: 150 of 600 puzzles | OUTSTANDING, planned before release |
| Phone checks the owner has not confirmed one by one (PHASE2_REPORT §19.6) | NOT RUN |

## 3. Test results
All run on 2026-12-21. "Emulator" is Google's local simulator, **not** production.

| Kind | Command | Result |
|---|---|---|
| App, static | `flutter analyze --fatal-infos` | PASS, no issues |
| App, unit and widget (fake server) | `flutter test` | PASS, **703 passed, 0 failed** |
| Phase 1/2 regression | `main`'s own `app/test` folder against this code | 650 passed, **4 failed as expected**: those four check that the database ends at schema v3; it is now v4. Their v4 versions pass in the suite above |
| Desktop run-through, offline build | `flutter test integration_test/app_test.dart -d linux` (temporary Linux copy) | PASS, 3 passed |
| Functions, types and build | `npm run typecheck`, `npm run build` | PASS |
| Functions, logic | `npm run test:unit` | PASS, 29 passed |
| Functions and rules | `emulators:exec --only firestore … test:emulator` | PASS, 60 passed (**emulator**) |
| Deployed path with Google's client SDK | `… --only auth,firestore,functions … test:e2e` | PASS, 2 passed (**emulator**) |
| The app's controllers against the server | `… test:app` | PASS, 1 long scenario (**emulator**) |
| Do the tests notice broken security? | Checks removed from the code on purpose, tests run, code restored | PASS: 7 tests failed as they should |
| Known vulnerabilities in deployed packages | `npm audit --omit=dev` | PASS, 0 |
| GitHub CI | 5 jobs: `app`, `firebase`, three Android builds | Result of the latest commit is shown on [PR #4](https://github.com/saleleadsnet/brain-battle/pull/4); first runs below |
| Android phone: Google sheet, App Check, plugins | — | **BLOCKED**: needs a Firebase project and a phone |
| Production project | — | **BLOCKED**: does not exist |

Asked-for topics and where they are tested:
| Topic | Tests |
|---|---|
| Sign-in flows | guest first, link keeps the player, existing Google account, cancel, switch, sign out, delete: `leaderboard_account_test`, `sync_test`, `test:app`, `test:e2e` |
| Security rules | every collection and operation: `rules.test.ts` |
| Functions | `attempts.test.ts`, `social.test.ts` |
| Score calculation | shared vectors in Dart, TypeScript and Python |
| Invalid, duplicate, replayed, forged | client scores refused, forged times raised, second answers ignored, 8 submissions at once count once, another player's attempt closed |
| UTC reset | the last and first millisecond of a day, finishing after midnight, ISO week change |
| Leaderboard | order and ties, 120 players over three pages, players without a verified score |
| Offline to online, interruptions | 450 days in parts, lost replies, reply lost on the last step, two phones, wrong phone clock |
| Progress kept | v1, v2 and v3 databases upgraded with their data; sign-out, account change and deletion remove nothing from the phone |

**First CI run:** four of five jobs passed. The release build itself succeeded, but the new permission check stopped it because Google's libraries add five permissions that were not on the list. They were reviewed and listed (D-73). In the second run Maven Central refused the release build's downloads (HTTP 429, too many requests), so the builds now cache them.

APKs from that run ([50906350455](https://github.com/saleleadsnet/brain-battle/actions/runs/50906350455)): dev debug and prod debug 186.3 MB each, prod release 64.8 MB (Phase 2: 60.7 MB); minSdk 24, targetSdk 36.

Line coverage without generated code: domain 94.1%, data 84.3%, features 91.6%, app 96.0%, services 46.5%. The low number is `firebase_backend.dart` (8%): it only runs on a phone and is the least proven part of this phase.

## 4. Architecture
- The app talks to one interface, `Backend`. Without Firebase settings a disabled version is used and the app is the Phase 2 app.
- Online play: the server opens one puzzle at a time, times it, grades each answer and adds up the score. The app never has the right answer and never sends a score.
- Only finished verified Dailies reach the daily and weekly boards, in the same transaction that finishes the attempt.
- Offline play is unchanged and labelled. One Daily per UTC day, online or offline.
- Sync merges finished days; verified beats offline, otherwise the first result stays.
- The approved design had twelve conflicts, all listed with their solutions in PHASE3_PLAN §2. Details: ARCHITECTURE §4–6, GDD §6.4 and §8.2, DECISIONS D-62 to D-73.

## 5. Files changed
| Area | What |
|---|---|
| `firebase/functions/src` | 10 callables, 1 scheduled function, scoring, grading, puzzle pool |
| `firebase/functions/test`, `testdata`, `scripts` | tests, a fake pool of 30 puzzles, the pool import tool |
| `firebase/*.json`, `firestore.rules`, `public/` | rules, indexes, automatic deletion, account-deletion page |
| `app/lib/services/backend` | the server connection |
| `app/lib/features/{account,online,leaderboard}`, `challenges/verified_challenge_screen.dart` | new screens and logic |
| `app/lib/data`, `app/lib/features/{daily,home,results,settings,play,challenges}` | schema v4, links to the online parts |
| `app/android/…/AndroidManifest.xml` | INTERNET permission; plain HTTP in debug builds only. Google's libraries add more permissions without a prompt (D-73) |
| `app/test`, `app/test_emulator` | new tests |
| `.github/workflows/ci.yml` | `firebase` job, exact permission list for the release APK |
| `config/example.json`, `docs/`, `README.md` | settings template, documents |

## 6. Database changes
- **Phone:** Drift schema v3 → v4. Four new empty columns in `daily_sessions`; new tables `cloud_days` and `verified_challenges`. Nothing existing is changed or removed.
- **Server (new):** Firestore collections as in FIREBASE_SCHEMA §1, 4 indexes, 4 automatic-deletion policies.

## 7. Configuration and deployment
Step by step in docs/PHASE3_SETUP.md. Not deployed. No key or real project id is in the repository.

## 8. Security review and remaining risks
| Check | Result |
|---|---|
| Client can't write scores, attempts or boards | PASS (emulator) |
| Answers never leave the server | PASS (emulator) |
| Replays, duplicates and forged times | PASS (emulator) |
| Every function checks sign-in, account status and input | PASS (emulator) |
| Rate limits on starting, ranks, lookups, creations, names and sync | PASS (emulator) |
| App Check demanded by every deployed callable | PASS in the configuration; real enforcement BLOCKED |
| No secrets in the app or repository | PASS (search of the tree) |
| Deletion removes everything on the server | PASS (emulator) |

Remaining risks:
1. **Memory, Odd One Out and Reaction can be solved by a modified app**, because the app has to draw them. App Check makes that harder, not impossible. Medium.
2. 3 seconds of slack in timing, and a Reaction set can be restarted by closing the app. Low to medium.
3. One person can play as several guests, or with several Google accounts. Medium.
4. Synced offline history is the phone's claim. It is private and never ranked. Low.
5. If the app is killed while an answer is being sent, the puzzle may reopen with its clock running. Low.
6. Guests who never return are not cleaned up. Low; costs a little storage.
7. Custom names pass a word list, not a person. Medium; an owner can ban (PHASE3_SETUP §10).
8. The Firebase plugins have not run on a phone with this code. **High until the steps in §10 are done.**

## 9. Cost
Expected USD 0 a month up to about 300 daily players, then a few dollars at 1,000 (estimate counted from the code, COST_AND_RELEASE_PLAN §1). Needs the Blaze plan with a card. Set the budget alert **and** the spend cap for functions: alerts alone stop nothing.

## 10. Manual checks for the owner
**A. Now, without Firebase (test APK from CI, about 10 minutes).** Remove the old "Brain Battle Dev" first; this deletes its test data.
1. Open the app: everything looks as in Phase 2, with no Leaderboard and no Account.
2. Airplane mode: play a full Daily; the streak goes up.
3. Practice, and an offline challenge with a friend's phone.

**B. After PHASE3_SETUP §2–8, on a phone with the development project.**
1. Home → Daily: plays online; after each puzzle right or wrong is shown, not the answer. The result says "Verified result".
2. Leaderboard: your row is there under Daily and Weekly.
3. Settings → Account → "Save your progress": choose a Google account; name and score stay the same.
4. Second phone, or after reinstalling: sign in with the same account; streak and results come back.
5. The next day, start the Daily in airplane mode → "Play offline instead": the result says "Offline result" and is not on the board.
6. Turn off the internet during puzzle 3, answer, turn it on again: "Try again" continues the game.
7. Share a verified challenge and open it on the other phone.
8. Leave the app during a puzzle for 10 seconds: the clock has moved on.
9. Settings → Delete account: you disappear from the leaderboard; progress stays on the phone.
10. In the Firebase console, try to find an answer or an email address in `users` or `leaderboards`: there is none.

## 11. Acceptance checklist
| Requirement | Status |
|---|---|
| A. Dev and prod separation, no credentials in the repository | PASS |
| A. Real Firebase projects connected | BLOCKED (owner, Q9) |
| B. Guest play, Google sign-in, sign-out, profile | PASS with fake server and emulator; on a phone BLOCKED |
| B. Guest → Google keeps the player and local progress | PASS (emulator) |
| B. Email/password, registration, password reset | Not built: owner chose Google only |
| C. Server scoring, no trust in the client | PASS (emulator) |
| C. Ids, answers, attempts and times validated; no duplicates or replays | PASS (emulator) |
| C. Reset at 00:00 UTC | PASS (emulator) |
| C. Offline play kept; offline and verified clearly separate | PASS |
| C. No answers or secrets sent to the client | PASS (emulator); see risk 1 |
| C. Real competitive puzzles | OUTSTANDING (Q10); only a public test pool exists |
| D. Daily and weekly boards, pages, own rank, players without a score | PASS (emulator) |
| D. Friends' offline claims separate from verified scores | PASS |
| E. Sync safe to interrupt and repeat; nothing newer overwritten | PASS |
| E. Phase 1 and 2 data kept | PASS |
| F. Rules, authorisation, validation, rate limits | PASS (emulator) |
| F. Account deletion in the app and web page | PASS (emulator); page needs a support address |
| Tests on an Android phone with Firebase | BLOCKED |
| Deployed and tested in production | BLOCKED |
| Phase 4 not started, PR not merged | PASS |

## 12. Branch and pull request
Branch `claude/project-thread-wypl0l`, [pull request #4](https://github.com/saleleadsnet/brain-battle/pull/4), ready for the owner's review. It must not be merged without the owner's approval.
