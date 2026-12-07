# Shashwat: free Bhagavad Gita app for Android

Store title: "Shashwat: Bhagavad Gita Daily". Repo: NabarunCode/shashwat.

Read `docs/HANDOFF.md` first: it holds the full research, every decision and its
reasons, from the planning chat on 7 Dec 2026. `docs/plan.html` is the visual plan.
`design/` holds the home screen mockups (Full mode and Simple mode).

## The promise (never break)
- Free forever: no paywall, trial, subscription, ads or locked feature.
- No account needed. Works offline. No tracking.
- Optional tips only after launch, via Google Play Billing: one-time consumable
  ₹100 / ₹500 / ₹1,000, unlock nothing, called "tips". "Buy me a coffee" link only
  on the website, GitHub and the F-Droid build, never in the Play build.

## Product rules
- All ages. Simple mode (big text, one language, Listen, Previous, Next) and Full
  mode (features revealed gradually), chosen at first launch.
- Read-only: users read and listen; no recording or typing.
- Today = one verse (~1 min audio) + "Continue the reading" for the passage.
- Translation mode per verse: Sanskrit / Word / Faithful / Plain / Everyday.
- Picture card per verse: Gita's own images first, each card distinct, Krishna
  shown symbolically, made with FLUX.1 [schnell] only, checked by hand.
- Gamification: weekly rhythm (5 of 7 days), chapter wheel, card collection,
  recall game. No resetting streaks, leaderboards, paid repairs or guilt.
- One reminder a day, inexact alarm, backs off after 3 ignored days, stops at 7.

## Content rules
- Sanskrit text, own scholar-reviewed translation, and public-domain texts only.
  Keep a source and licence note for every text (India: author's life + 60 years).
- No modern copyrighted commentary without written permission.

## Tech (pending confirmation)
- Flutter recommended. Bundled SQLite for text. Audio and pictures on Cloudflare
  R2, downloaded per chapter. Progress on device. No AI chat in the MVP.
- F-Droid build must avoid Google and Firebase libraries.

## Open decisions
1. Flutter vs Kotlin  2. Translation source  3. Launch languages (EN, HI, BN?)
4. ~~App name~~ DECIDED 7 Dec 2026: Shashwat (eternal). Clear on Play and in
   WIPO's global trademark database.  5. Manusmriti in the library?

## How to work with Nabarun
- Verify facts (Play policy, prices, licences, dates) with a web search before
  stating them; say what could not be verified.
- Answer every question in his message explicitly.
- Flag anything that burns many tokens or adds running costs.
- Push back with reasons; give one recommendation, not a menu.
- No em dashes in app copy. Bengali copy in Kolkata-style Bengali.
- Confirm before any large build or code generation.
