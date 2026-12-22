# Brain Battle – Firebase setup guide (Phase 3)

For the owner. Nothing here has been done yet: no Firebase project exists and nothing is deployed. Menu names were read on Google's pages on 2026-12-21 and 22 and can change.
Until these steps are done, every build of the app works offline exactly as in Phase 2 and shows no online features.

**Never paste these into the repository or a chat:** service-account keys, keystores and their passwords, App Check debug tokens, the real competitive puzzles. No step below needs a service-account key.

## 1. What to create
| | Development | Production |
|---|---|---|
| Firebase project | id must contain `dev`, e.g. `brain-battle-dev-xxxx` | e.g. `brain-battle-xxxx` |
| Android package | `com.inodes.brainbattle.dev` | `com.inodes.brainbattle` |
| Settings file | `config/dev.json` | `config/prod.json` |
| Puzzles | the public test pool | a private pool (§6) |

Do all of development first. Do not create production until development works on a phone.

## 2. Create the project (owner)
1. https://console.firebase.google.com → **Create a project**. Put `dev` in the id, e.g. `brain-battle-dev-xxxx`. Turn Google Analytics **off** (Phase 4 decides about it).
2. Upgrade the project to the **Blaze** plan (Cloud Functions need it). The upgrade offers a budget alert: set **USD 10** a month.
3. Budget alerts only send emails; they stop nothing. Also create a **spend cap budget** for Cloud Functions, which pauses the functions for the rest of the month when it is reached ([Avoid surprise bills](https://firebase.google.com/docs/projects/billing/avoid-surprise-bills)). A cap does not cover Firestore.
4. **Firestore Database** → Create → Standard edition, production mode, location **us-central1**. The location can't be changed later.
5. **Authentication** → Sign-in method → enable **Anonymous** and **Google**. Leave Email/Password off.
6. **Project settings → Your apps → Android**: add package `com.inodes.brainbattle.dev`.
7. In the same place, **Add fingerprint** twice: the SHA-1 and the SHA-256 from §3.
8. Only now press **google-services.json** to download it. It must come after steps 5 and 7, because it then contains the Google client IDs. It stays on the computer; Git ignores it and the app does not contain it.

## 3. Fingerprints of the signing key
Google sign-in needs the **SHA-1** and App Check's Play Integrity the **SHA-256** of the key that signs the app. Development builds are signed with the debug key of the computer that builds them. In a Windows terminal:
```
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android
```
(`android` is the fixed, public password of every debug key. If `keytool` is not found, it is in Android Studio's `jbr\bin` folder. If the keystore does not exist yet, build the app once.)

The test APKs from GitHub are signed with a different key on every run, so Google sign-in can't work in them. Build development versions on your own computer. In Phase 5 the Play Store's own app-signing fingerprints have to be added too.

## 4. Settings file
From the repository folder, once `npm --prefix firebase/functions ci` has run:
```
node firebase/dev.mjs config <path to google-services.json>
```
This writes `config/dev.json` and refuses a project without `dev` in its id, a wrong package, or a file without the Google client IDs. By hand, copy `config/example.json` instead:

| Key | Where | Checked |
|---|---|---|
| `FIREBASE_PROJECT_ID` | Project settings → General → Project ID | ☐ |
| `FIREBASE_API_KEY` | Project settings → General → Web API key | ☐ |
| `FIREBASE_APP_ID` | Project settings → your Android app → App ID | ☐ |
| `FIREBASE_SENDER_ID` | Project settings → Cloud Messaging → Sender ID | ☐ |
| `GOOGLE_SERVER_CLIENT_ID` | Authentication → Sign-in method → Google → Web SDK configuration → **Web** client ID (not the Android one) | ☐ |
| `FIREBASE_EMULATOR_HOST` | leave empty | ☐ |
| SHA-1 and SHA-256 | §3; entered in the console, not in this file | ☐ |

These values identify the project and end up inside the app; they are not passwords, but they stay out of the public repository. What protects the data is the rules, App Check and the functions.

**Why the app needs no `google-services.json`:** the settings are passed to Firebase directly, and Google sign-in gets the Web client ID directly, which is what its Android plugin documents for apps without that file.

The Android build refuses a mix-up: a dev app with another project, a production app with a dev project, a production project in a debug build, or an emulator address anywhere except dev debug.

## 5. Deploy
Needs Node 22. From the repository folder:
```
npm --prefix firebase/functions ci
node firebase/dev.mjs login        (opens the browser; use the account that owns the project)
node firebase/dev.mjs deploy       (shows the account and the project, then deploys)
```
`deploy` only accepts a development project. It uploads the rules, 5 indexes, 4 TTL policies, 11 functions and the account-deletion page. When asked about a cleanup policy for old function images, accept it (it avoids storage cost). There is no production command on purpose.

### Automatic deletion (TTL)
`firebase deploy --only firestore` does create the four policies: they are the `"ttl": true` entries in `firestore.indexes.json`. This was read in the source of the pinned CLI (16.0.1) and is checked by the test `firestore_deploy.test.ts`. Three things it does not do:
- wait: a policy starts as `CREATING` and becomes `ACTIVE` later;
- switch a policy off when its line is removed (that needs `"ttl": false`);
- delete on time: Google removes expired documents usually within a day. The app and functions check dates themselves.

So check the real state after the first deployment:
```
gcloud auth login
gcloud firestore fields ttls list --database="(default)" --project=<project-id>
```
Expected: `expireAt` of `challengeAttempts`, `entries`, `friendChallenges`, `rateLimits`, all `ACTIVE`. If one is missing, create it by hand and check again:
```
gcloud firestore fields ttls update expireAt --collection-group=<name> --enable-ttl --database="(default)" --project=<project-id>
```

## 6. Puzzles for online play
Online play uses its own puzzles, because everything in this repository is public. For development, from `firebase/functions`:
```
gcloud auth application-default login
gcloud auth application-default set-quota-project <dev-project-id>
npm run import-pool -- --project <dev-project-id> --file testdata/competitive_pool.test.json --write
```
The script checks every puzzle, uploads them and publishes the next days. Without a pool, players simply get the offline Daily. It refuses:
- a puzzle of the test pool for a project without `dev` in its id, even if it was renamed;
- a file of real puzzles that Git could commit;
- writing to production without `--production <project-id>`.

The production pool does not exist yet: docs/COMPETITIVE_CONTENT_PLAN.md.

## 7. Check the deployment
```
node firebase/dev.mjs verify
```
It compares region, indexes, TTL and functions with this repository. Then it acts as a stranger with the public API key: signs in as a guest, tries to call a function without App Check and to read puzzles and answers, expects both to be refused, and deletes that guest. Also look at Functions → Logs and Firestore → Usage once.

## 8. App Check and the first run on a phone
1. Firebase console → **Security → App Check → Apps** → register the Android app with **Play Integrity** and its SHA-256.
2. Build and install:
```
cd app
flutter build apk --debug --flavor dev --dart-define-from-file=../config/dev.json
adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk
```
   It must be a **debug** build. A release build asks Play Integrity, which does not accept an app that did not come from the Play Store.
3. Open the app and start the online Daily. It must be **refused**: this phone's debug token is not registered yet (phone test 13).
4. Read the token on the computer: `adb logcat -d | findstr "allow list"`. Add it in App Check → the app's three-dot menu → **Manage debug tokens**. It is a password for this project: don't send it to anyone or paste it in a chat. Each phone, and each reinstall, has its own.
5. Start the online Daily again: now it works.
6. App Check → APIs → **Cloud Firestore → Enforce**, straight away. Anyone can sign up as a guest with the public API key; without enforcement a script could read leaderboards at your cost. The functions always demand App Check; there is no switch to turn that off.

Production never gets a debug token: its builds are release builds and use Play Integrity only (Play Console → App integrity → Play Integrity API → **Link Cloud project**, Phase 5).

Then follow docs/PHASE3_PHONE_TESTS.md.

## 9. Before public release
- In production, restrict the Android API key to the package name and signing fingerprints (Google Cloud console → APIs & Services → Credentials). In development do it only after `verify`, which uses the key from a computer.
- Replace the owner note in `firebase/public/delete-account.html` with a public support address, deploy hosting again, and use `https://<project-id>.web.app/delete-account` in the Play Console's data-deletion field.
- Fill in Play's Data safety form: account id, player name, game results and a Google login identifier are stored; all can be deleted in the app.
- Watch App Check, function errors and usage for the first week.

## 10. If something goes wrong
| Problem | What to do |
|---|---|
| First deploy fails with a permission or "service agent" error | Normal for a new project: wait five minutes and deploy again. If the message names a missing role for the build service account, the project owner grants exactly that role in Google Cloud → IAM |
| "PERMISSION_DENIED" when importing puzzles | Run the two `gcloud auth application-default` commands of §6 again with the owner's account |
| Google sheet closes at once or shows an error | SHA-1 of the computer that built the APK is missing (§3), or the Web client ID is wrong (§4) |
| "The server could not confirm this copy of the app" | The phone's debug token is not registered (§8) |
| Costs rise unexpectedly | Firebase console → Functions: delete the function that is busy, or unlink billing. The app keeps working offline |
| Wrong puzzle published | Never edit a day already being played. Correct the pool file, import again; days already published stay |
| Player with an offensive name | Firestore → `users/<uid>`: set `status` to `banned`, then delete the row under `leaderboards/…/entries/<uid>` |
| Bad release of functions | Check out the last good commit and deploy again |
