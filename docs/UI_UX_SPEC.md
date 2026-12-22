# Brain Battle – UI/UX Specification

Status: Phase 0 draft · Last updated: 2026-12-19

## 1. Visual direction
Premium, playful, calm. Think "smart arcade", not casino: deep indigo backgrounds, one bright energetic accent, rounded cards, generous spacing, no flashing, no coins raining. Each category has a signature icon **and** colour (icon carries meaning; colour is secondary).

## 2. Design system

### Colour tokens (dark theme default; light theme in Phase 1 too)
| Token | Dark | Light | Use |
|---|---|---|---|
| `bg` | #12122A | #F7F7FC | screen background |
| `surface` | #1E1E3F | #FFFFFF | cards |
| `primary` | #7C5CFF | #5B3DF5 | main actions |
| `accent` | #FFC83D | #E0A100 | streak, highlights |
| `success` | #34D399 | #059669 | correct (+ ✓ icon) |
| `error` | #F87171 | #DC2626 | incorrect (+ ✕ icon) |
| `textHigh` | #FFFFFF | #14142B | |
| `textMid` | #B8B8D9 | #4E4B66 | |
| Category | Memory #38BDF8 (brain) · Number #A78BFA (#) · Odd-One-Out #F472B6 (eye) · Logic #34D399 (puzzle piece) · Reaction #FBBF24 (bolt) | | |

All text/background pairs must meet WCAG 2.2 AA (4.5:1 body, 3:1 large text). Verified with a contrast test in Phase 1.

### Typography
One variable font bundled (candidate: Inter or Nunito, open licence; decided in Phase 1). Scale: Display 40 · H1 28 · H2 22 · Title 18 · Body 16 · Label 14 · Caption 12. Respects system text scaling up to 200% without clipping (layouts tested at 1.0, 1.3, 2.0).

### Spacing, shape, elevation
4-pt grid (4, 8, 12, 16, 24, 32, 48). Corner radius: cards 20, buttons 16, chips 12. Minimal shadows; depth via surface tone.

### Components
`PrimaryButton` (56 dp tall, full width), `SecondaryButton`, `IconButton` (48×48 min touch), `StatCard`, `CategoryChip`, `PuzzleTimerBar`, `ProgressDots` (n/5), `AnswerOption` (states: idle, selected, correct, incorrect, disabled), `StateView` (loading / empty / error / offline with retry), `ResultCard` (share image), `BannerSlot` (reserves height).

### Motion & feedback
Durations 150–300 ms, ease-out. Correct: small scale pulse + light haptic + optional sound. Incorrect: gentle shake (replaced by a static outline when reduced motion is on). Respects system "remove animations" and an in-app Reduced Motion toggle. Sound and haptics individually toggleable; both default on, sound respects device silent mode.

## 3. Screen map

```
Splash ─▶ (first run) Onboarding ─▶ Home
Home ─┬─▶ Daily 5: Puzzle intro ⇄ Gameplay ─▶ Feedback ─▶ … ×5 ─▶ Results ─▶ Share / Challenge
      ├─▶ Practice: Category list ─▶ Puzzle loop ─▶ Practice summary
      ├─▶ Challenge a Friend: Create (code + share) │ Enter code ─▶ Details ─▶ Play ─▶ Comparison
      ├─▶ Leaderboard (Daily | Weekly)                    [Phase 3]
      ├─▶ Achievements / Profile
      └─▶ Settings ─▶ Account (link, delete) · Privacy choices · Help & legal · About
Deep link /c/:code ─▶ Challenge details
```

## 4. Screens and states

| Screen | Key content | States |
|---|---|---|
| **Splash** | Logo; loads settings, DB, bank (all local, < 1 s target). Network/consent work starts in background, never blocks. | loading; fatal error (corrupt DB → offer reset with confirmation) |
| **Onboarding** | 3 swipe cards: Daily 5 · Score & streaks · Challenge friends. "Skip" on every card. | — |
| **Home** | Hero card: "Today's Daily 5" with big **Play** (or "Resume 3/5", or "Done ✓ 812 — new puzzles in 07:42"). Row: Streak 🔥, Brain Score. Buttons: Practice, Challenge a Friend, Leaderboard. Offline badge when relevant. | not started / in progress / completed; offline |
| **Puzzle intro** | Category icon + name, one-line rule, time limit, Start. | — |
| **Gameplay** | Prompt, puzzle area, timer bar (with numeric seconds for accessibility), progress dots, pause button. | playing; paused (content hidden); time up |
| **Feedback** | ✓/✕ with label "Correct"/"Not quite", correct answer + one-sentence explanation, points earned, Next. | — |
| **Results** | Score (0–1000) count-up, accuracy x/5, time, per-category bars with icons, streak change, buttons: Share, Challenge a Friend, Home. Shows "Verified" or "Offline result" badge (Phase 3). | — |
| **Leaderboard** | Tabs Daily/Weekly, top list, pinned "You" row. | loading skeleton; empty ("Be the first today"); offline ("Connect to see rankings"); signed-out ("Play online once to join — no sign-up needed"); error + retry |
| **Friend challenge** | Create: code in large monospace with copy + share. Enter: 8-char input with auto-format and checksum error message. Details: creator name/score (unverified label for offline codes). Comparison after play. | invalid code; expired (server); update needed (bank version) |
| **Practice** | Category tiles + "Mixed"; summary with accuracy; rewarded hint/retry offers (Phase 4). | — |
| **Profile/Settings** | Display name, avatar picker, sound, haptics, reduced motion, theme, Privacy choices (if required), Account: link Google / Delete account, Help & legal. | signed out / anonymous / linked |
| **Help & legal** | How to play, privacy policy, terms (HTTPS links), contact email, app version + bank version. | offline (show cached text for how-to-play) |

## 5. Accessibility checklist
- Touch targets ≥ 48×48 dp; answer options ≥ 56 dp tall.
- Semantic labels on every icon button, shape and timer; odd-one-out shapes have descriptive labels ("triangle rotated 90°") so TalkBack users can play (Reaction category is flagged as not fully screen-reader accessible and offers an alternate "tap after the sound/vibration" cue).
- Never colour alone: icons + text on correct/incorrect; shapes differ by form, not hue.
- Text scaling to 200%; dark and light themes; reduced motion.
- Timers: Reaction is the only category where speed is the core; others show time but correctness gives the majority of points.

## 6. Responsive layout
Target 360×640 dp to 480×1000 dp phones; tablets get a centered max-width 600 dp column. Portrait only for v1. Test devices/emulators: small (360×640), common (411×891), large (480×1000), tablet (800×1280).

## 7. Store assets (Phase 5)
App icon (adaptive, 512×512 Play icon), feature graphic 1024×500, 4–8 phone screenshots, short and long description. Produced after UI is stable.

## Phase 1 contrast adjustments (2026-12-19)
The Phase 0 table above is unchanged; the app uses these values where it differs, because the spec requires WCAG 2.2 AA (4.5:1 body text, 3:1 icons/large text). `app/test/app/contrast_test.dart` checks every pair.

| Token | Spec | Used | Reason |
|---|---|---|---|
| Dark `primary` | #7C5CFF | **#7552FF** | White button text on #7C5CFF is 4.35:1; #7552FF is 4.76:1 |
| Light `success` | #059669 | **#047857** | #059669 on white is 3.77:1 (fails for text) |
| Light category colours | dark-theme hues | Memory #0369A1 · Number #6D28D9 · Odd-One-Out #BE185D · Logic #047857 · Reaction #B45309 | The dark-theme hues are 1.7–2.7:1 on white, below 3:1 for icons |
| Light `accent` #E0A100 | unchanged | used only as a fill behind dark text (7.96:1), never as text or icon on white | 2.27:1 on white |

Added: `surfaceHigh` (dark #2A2A55, light #EDEBFA) for selected tiles and track backgrounds. Font: Nunito (DECISIONS D-18).

## Phase 3 screens as built (2026-12-21)
Shown only in builds with Firebase settings.
- **Home:** the Daily card opens the online Daily; a Leaderboard button appears.
- **Online Daily:** "Connecting…", then the usual intro with "The clock starts when you tap Start and can't be paused." Feedback shows right or wrong and points, not the answer. No connection: "Try again" or "Play offline instead" with a confirmation.
- **Results badge:** "Verified result", "Verifying…" or "Offline result".
- **Leaderboard:** Daily and Weekly tabs, own row pinned, 50 per page up to 100; empty, offline and signed-out states.
- **Challenge a Friend:** "Verified challenge" from a finished verified Daily; both kinds of code go into the same field. History keeps verified and offline challenges in separate lists.
- **Settings → Account:** profile, "Save your progress" (Google), Sync now, Sign out, Delete account.
