# Brain Battle – Phone tests with the development project

Needs: PHASE3_SETUP §2–8 done, phone A, and phone B for tests 7 and 10. Both need the debug APK built on the owner's computer.
Status words: **PASS**, **FAIL**, **NOT RUN**, **BLOCKED** (waits for something that does not exist yet). A test is only PASS after somebody did it on a phone.

**State on 2026-12-22: all 15 are BLOCKED.** There is no Firebase project yet. The "Already tested" column is about emulators and automated tests, not phones.

Do them in this order; it needs one phone reinstall and two different days.

| # | Test | Steps | Expected | Who | Already tested without a phone | Phone result |
|---|---|---|---|---|---|---|
| 13 | Unregistered debug token | First start after installing, before adding the token: Home → Daily | Online play refused with a message; "Play offline instead" is offered. Don't take it, or today's Daily is used up | Owner | Every deployed function demands App Check (unit test) | BLOCKED |
| 12 | Registered debug token | Add the token (SETUP §8), then Daily again | The online Daily opens | Owner | – | BLOCKED |
| 1 | Guest is created | Look at Firebase → Authentication | One anonymous user, no email | Owner, Claude reads the console output | Emulator | BLOCKED |
| 5 | Online Daily, all five categories | Finish it. Memory, number, odd one out, logic, reaction | Right or wrong after each, never the answer; "Verified result" | Owner | Emulator | BLOCKED |
| 2 | Restart keeps the session | Close the app from recent apps, open it | Same name; Daily shown as done | Owner | Fake server | BLOCKED |
| 6 | Leaderboards | Leaderboard → Daily, then Weekly | Your row with the same score on both | Owner | Emulator | BLOCKED |
| 3 | Google keeps the guest | Settings → Account → "Save your progress", choose a Google account | Same name, score and leaderboard row; still one user in Authentication | Owner | Emulator (with a simulated Google token) | BLOCKED |
| 7 | Verified challenge | Phone A: create and send the code. Phone B: enter it and play | Both scores on both phones, marked as checked by the server | Owner, 2 phones | Emulator | BLOCKED |
| 4 | Google account that already exists | Phone B, as a guest: choose the same Google account | The app asks first. After "yes": A's account and progress, B's guest is gone | Owner | Emulator | BLOCKED |
| 10 | Sync to another phone | Phone B after test 4; also remove and reinstall on A, add the new token, sign in | Streak and results return after signing in | Owner | Fake server, 450 days | BLOCKED |
| 9 | Connection breaks | Next day, online Daily: airplane mode during puzzle 3, answer, airplane mode off, "Try again" | The game continues; the score counts once | Owner | Fake server and emulator | BLOCKED |
| 8 | Offline Daily | Phone B, next day: airplane mode, "Play offline instead" | "Offline result", not on the leaderboard | Owner | Fake server | BLOCKED |
| 15 | Server away, app fine | Airplane mode: Practice, offline challenge, streaks, settings, leaderboard | All local parts work; the leaderboard says you are offline | Owner | Fake server | BLOCKED |
| 14 | Answers can't be read | `node firebase/dev.mjs verify` | "Puzzles and answers cannot be read by a player" PASS | Claude, on the owner's computer | Emulator (rules) | BLOCKED |
| 11 | Delete the account (last) | Settings → Delete account, then look at the leaderboard on the other phone and at Authentication | Row and user are gone; progress stays on the phone | Owner | Emulator | BLOCKED |

**Reinstall note for test 10:** Android can restore an app's data from the Google backup of the phone. If results are back *before* signing in, that was Android, not our sync. Phone B is the clean proof.

**When something fails:** note the test number, what the screen says and the time. Claude reads the function log for that time. Don't send debug tokens or screenshots that show an email address.
