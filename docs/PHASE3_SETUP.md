# Brain Battle – Firebase setup guide (Phase 3)

For the owner. Nothing here has been done yet: no Firebase project exists and nothing is deployed. Menu names were read on Google's pages on 2026-12-21 and can change.
Until these steps are done, every build of the app works offline exactly as in Phase 2 and shows no online features.

**Never paste these into the repository or a chat:** service-account keys, keystores and their passwords, App Check debug tokens, the real competitive puzzles. No step below needs a service-account key.

## 1. What to create
| | Development | Production |
|---|---|---|
| Firebase project | id must contain `dev`, e.g. `brain-battle-dev-xxxx` | e.g. `brain-battle-xxxx` |
| Android package | `com.inodes.brainbattle.dev` | `com.inodes.brainbattle` |
| Settings file | `config/dev.json` | `config/prod.json` |
| Puzzles | the public test pool | a private pool (§7) |

Do all of development first. Do not create production until development works on a phone.

## 2. Create the project
1. https://console.firebase.google.com → **Create a project**. Turn Google Analytics **off** (Phase 4 decides about it).
2. Upgrade the project to the **Blaze** plan (Cloud Functions need it). The upgrade offers a budget alert: set **USD 10** a month.
3. Budget alerts only send emails; they stop nothing. Also create a **spend cap budget** for Cloud Functions, which pauses the functions for the rest of the month when it is reached ([Avoid surprise bills](https://firebase.google.com/docs/projects/billing/avoid-surprise-bills)). A cap does not cover Firestore.
4. **Firestore Database** → Create → Standard edition, production mode, location **us-central1**. The location can't be changed later.
5. **Authentication** → Sign-in method → enable **Anonymous** and **Google**. Leave Email/Password off.
6. **Project settings → Your apps → Android**: add the package name from §1. Skip the `google-services.json` download; the app does not use it.

## 3. Fingerprints of the signing key
Google sign-in and App Check only accept an app signed with a known key. On the computer that builds the app:
```
cd app/android
gradlew signingReport        (Windows)     ./gradlew signingReport   (Mac/Linux)
```
Add the **SHA-1** and **SHA-256** of the variant you install under Project settings → your Android app → **Add fingerprint**.

The test APKs from GitHub are signed with a different key on every run, so Google sign-in can't work in them. Build development versions on your own computer. In Phase 5 the Play Store's own app-signing fingerprints have to be added too.

## 4. Settings files
Copy `config/example.json` to `config/dev.json` and fill in:
| Key | Where |
|---|---|
| `FIREBASE_PROJECT_ID` | Project settings → General → Project ID |
| `FIREBASE_API_KEY` | Project settings → General → Web API key |
| `FIREBASE_APP_ID` | Project settings → your Android app → App ID |
| `FIREBASE_SENDER_ID` | Project settings → Cloud Messaging → Sender ID |
| `GOOGLE_SERVER_CLIENT_ID` | Authentication → Sign-in method → Google → Web SDK configuration → Web client ID |
| `FIREBASE_EMULATOR_HOST` | leave empty |

Git ignores these files. The values identify the project and end up inside the app; they are not passwords. What protects the data is the rules, App Check and the functions.

## 5. App Check
1. Firebase console → **Security → App Check → Apps** → register the Android app with **Play Integrity** and its SHA-256.
2. Development builds use a debug token instead: run the app once, go online, find "Enter this debug secret into the allow list" in the log (`adb logcat`), and add the token under the app's three-dot menu → **Manage debug tokens**.
3. For production: Play Console → your app → Release → App integrity → Play Integrity API → **Link Cloud project**.
4. After a few days of normal traffic, turn on **enforcement for Firestore** in App Check. The functions already demand it; there is no switch to turn that off.

## 6. Deploy
Needs Node 22. From the `firebase` folder:
```
npm --prefix functions ci
npx --prefix functions firebase login
npx --prefix functions firebase deploy --project <project-id> --only firestore,functions,hosting
```
This uploads the rules, indexes, automatic-deletion (TTL) policies, 11 functions and the account-deletion page. When asked about a cleanup policy for old function images, accept it (it avoids storage cost). Check afterwards: Functions lists 11 entries in us-central1; Firestore → Indexes shows "Enabled"; Firestore → TTL shows 4 policies.

## 7. Puzzles for online play
Online play uses its own puzzles, because everything in this repository is public. From `firebase/functions`, after `gcloud auth application-default login`:
```
npm run import-pool -- --project <dev-project-id> --file testdata/competitive_pool.test.json --write
```
The script checks every puzzle, uploads them and publishes the next days. It **refuses** the test pool for a project without `dev` in its id. The production pool does not exist yet (DECISIONS Q10). When it does, keep it in `firebase/functions/private/` (ignored by Git) with a backup outside the repository. Without a pool, players simply get the offline Daily.

## 8. Run the app against it
```
cd app
flutter run --flavor dev --dart-define-from-file=../config/dev.json
```

## 9. Before public release
- Replace the owner note in `firebase/public/delete-account.html` with a public support address, deploy hosting again, and use `https://<project-id>.web.app/delete-account` in the Play Console's data-deletion field.
- Fill in Play's Data safety form: account id, player name, game results and a Google login identifier are stored; all can be deleted in the app.
- Watch App Check, function errors and usage for the first week.

## 10. If something goes wrong
| Problem | What to do |
|---|---|
| Costs rise unexpectedly | Firebase console → Functions: delete the function that is busy, or unlink billing. The app keeps working offline |
| Wrong puzzle published | Never edit a day already being played. Correct the pool file, import again; days already published stay |
| Player with an offensive name | Firestore → `users/<uid>`: set `status` to `banned`, then delete the row under `leaderboards/…/entries/<uid>` |
| Bad release of functions | Check out the last good commit and deploy again |
