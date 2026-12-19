# Brain Battle – AdMob Plan

Status: Phase 0 plan · Implementation: Phase 4 · Last updated: 2026-12-19
Sources checked 2026-12-19: AdMob Flutter quick start, AdMob Android test ads page, AdMob Flutter UMP (privacy) page, pub.dev `google_mobile_ads` 9.3.0.

## 1. Principles
1. Ads never appear during active gameplay, puzzle intros, answer feedback, or onboarding.
2. Rewarded ads are always optional, explain the reward before showing, and grant the reward only in the `onUserEarnedReward` callback.
3. Ads give no competitive advantage (no effect on daily scores, streaks, freezes, leaderboards).
4. Ad failures are silent: if an ad isn't loaded, the flow continues as if no ad existed.
5. No ads are requested until UMP consent gathering has finished and `ConsentInformation.instance.canRequestAds()` is true.

## 2. Placements

| Placement ID | Format | Where | Rule |
|---|---|---|---|
| `rewarded_practice_hint` | Rewarded | Practice puzzle, "Get a hint" button | Dialog: "Watch a short ad to get 1 hint for this practice puzzle." Grants 1 hint. Max 5/day. |
| `rewarded_practice_retry` | Rewarded | Practice summary, "Retry this puzzle" | Grants 1 retry of a missed practice puzzle. Max 5/day. |
| `interstitial_after_daily` | Interstitial | Results → Home transition after a **completed** Daily 5 | See frequency caps. Never before results are visible. |
| `interstitial_after_practice` | Interstitial | Leaving practice after ≥ 5 puzzles answered | See frequency caps. |
| `banner_leaderboard` | Adaptive anchored banner | Bottom of Leaderboard screen | Layout reserves banner height so it never overlaps the list or nav. |
| `banner_practice_menu` | Adaptive anchored banner | Practice category list | Same as above. |

Not used in v1: banners on Home, Results or any gameplay screen; app open ads; native ads; rewarded interstitials.

## 3. Frequency policy (defaults; tunable by Remote Config, with these as safe local fallbacks)

| Remote Config key | Default | Meaning |
|---|---|---|
| `ads_enabled` | `true` | Kill switch for all ads |
| `interstitial_enabled` | `true` | Kill switch for interstitials |
| `interstitial_min_interval_sec` | `600` | ≥ 10 min between interstitials |
| `interstitial_max_per_day` | `3` | Daily cap |
| `interstitial_grace_sessions` | `3` | No interstitials in a user's first 3 sessions |
| `interstitial_skip_if_rewarded_within_sec` | `300` | No interstitial within 5 min of a rewarded ad |
| `rewarded_max_per_day` | `5` | Per placement |
| `banner_enabled` | `true` | Kill switch for banners |

Client clamps every remote value to a safe range (e.g. interval never below 180 s, daily cap never above 5), so a bad config can't flood users.

## 4. Test vs production setup

- **Development (`dev` flavor):** Google demo ad units only.
  - Android test App ID (from AdMob Flutter quick start): `ca-app-pub-3940256099942544~3347511713`
  - Adaptive banner: `ca-app-pub-3940256099942544/9214589741`
  - Interstitial: `ca-app-pub-3940256099942544/1033173712`
  - Rewarded: `ca-app-pub-3940256099942544/5224354917`
  - Also register physical test devices in AdMob and via `RequestConfiguration.testDeviceIds`.
- **Production (`prod` flavor):** real App ID and unit IDs supplied through `--dart-define-from-file=config/prod.json` (gitignored) and an Android manifest placeholder for the App ID. App and unit IDs are not secrets, but keeping them out of git prevents accidental use of live units in debug builds.
- **Guard:** debug builds assert that unit IDs start with the demo publisher ID; release builds assert they don't.
- **Never** tap live ads on our own devices; internal testers use the `dev` flavor or registered test devices.

## 5. Consent (UMP, included in `google_mobile_ads`)
Startup sequence (non-blocking for offline gameplay):
1. `ConsentInformation.instance.requestConsentInfoUpdate(params, …)` on every launch.
2. On success, `ConsentForm.loadAndShowConsentFormIfRequired(…)`.
3. Then, if `canRequestAds()` → `MobileAds.instance.initialize()` and preload ads. Also check `canRequestAds()` right after step 1 for returning users (guarded by a bool to avoid double init).
4. Settings → "Privacy choices" button shown only when `getPrivacyOptionsRequirementStatus() == required`; it calls `ConsentForm.showPrivacyOptionsForm`.
5. AdMob console: create and publish a GDPR message (EEA/UK/Switzerland) and a US state regulations message under Privacy & messaging. Requires an approved AdMob account.
6. Testing: `ConsentDebugSettings` with `DebugGeography.debugGeographyEea` and test identifiers; `ConsentInformation.instance.reset()` only in dev builds.
7. Analytics consent mode is set from the same outcome (ARCHITECTURE.md §8).

If consent gathering fails or the device is offline, no ads are requested and the game continues.

## 6. Audience and content settings
- Play target audience: 18+ at launch (DECISIONS.md D-14), so no child-directed treatment; if this changes to include under-13s, Families policy and `tagForChildDirectedTreatment` apply and this plan must be redone.
- AdMob: set max ad content rating to **G or PG** and block sensitive categories (gambling, dating, alcohol) to fit a casual brain game.
- Publish `app-ads.txt` on the developer website domain listed in Play Console (Firebase Hosting can serve it).

## 7. Implementation notes
- `AdsService` interface with `NoopAdsService` (tests, consent denied, kill switch) and `AdMobAdsService`.
- Preload one interstitial and one rewarded ad after consent; reload after each show or failure with exponential backoff (max 3 tries per session).
- Dispose ads on screen exit; never hold more than one of each format.
- Interstitial shown only from a navigation transition helper, never from gameplay widgets.

## 8. Release checklist
- [ ] AdMob account approved; app added and linked to Play listing after publish
- [ ] Real ad units created, stored in `config/prod.json` (not in git)
- [ ] GDPR and US state messages published in Privacy & messaging
- [ ] `app-ads.txt` live and verified in AdMob
- [ ] Release build confirmed to use real IDs; debug build confirmed to use demo IDs
- [ ] Manual check: no ad in gameplay/feedback/onboarding; caps respected; ad failure (airplane mode) doesn't block anything
- [ ] Play Data safety form reflects the Mobile Ads SDK's data collection (advertising ID, approximate location, diagnostics per Google's SDK disclosure at the time)
- [ ] Ads declaration in Play Console set to "contains ads"
