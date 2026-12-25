# Shashwat (free Bhagavad Gita app): full handoff from the planning chat

> **Historical record (7 Dec 2026).** Kept for the research and reasons.
> Many plans here were decided differently later, for example: no F-Droid
> (D66), bundled JSON instead of SQLite, Qwen-Image for pictures (D26),
> the repo is public (D67). Where this file and `docs/DECISIONS.md`
> differ, DECISIONS.md wins.

Written 7 Dec 2026, from a claude.ai chat with Nabarun. This file carries the whole
conversation's context into the Claude Code project. Read it with `CLAUDE.md`.

- Plan page (live): https://claude.ai/artifact/F2UhxUBW3PJXD2Kn8vzCGs (copy in `docs/plan.html`)
- Home screen mockups (live canvas): https://claude.ai/artifact/SqWpRs99AAEurczeKbcMbm
  (source in `design/`)

---

## 1. What we are building and why

A completely free Bhagavad Gita app for Android, published on Google Play. It is meant
to be a free alternative to the paid "Bhagavad Gita For All" app, and as good or
better. "Free" means free forever: no payment is ever required, no feature is locked.

No code has been written yet. The research and plan are done.

## 2. Research on "Bhagavad Gita For All" (the paid app)

Two different apps use that name:
- **BGFA (Bhagavad Gita For All | Video)**, Faith Tech Labs Pvt Ltd, Thane. Package
  `com.bgfa`. This is the paid one.
- A separate, free iPhone app "Bhagavad Gita for All" with audio in 11 Indian
  languages, including Bengali (different developer).

BGFA facts (store listings, checked 7 Dec 2026):
- Sells a cinematic video per shloka in Hindi and English, browsing by life topic
  (anxiety, grief, leadership), six layers per verse, a "My Krishna" AI chat, and a
  gold-gilded hardcover book that unlocks lifetime app access.
- 7-day free trial, then subscription. The store page lists no plan prices.
  Reviewers report yearly charges of about ₹694 to ₹697, plus a ₹5 mandate the
  developer says is refunded. The book's price was not found.
- 1M+ Android downloads; 4.6 stars from about 11.5K reviews on Play (the listing
  itself claims 4.8). iPhone: 4.7 from 3.3K ratings.
- Complaints: auto-charged after the trial with no reminder; free version very
  limited; Hindi narration hard to follow without subtitles.

## 3. The other Gita apps (11 reviewed)

| App | Where | Price | Strength | Gap |
|---|---|---|---|---|
| BGFA | Android, iPhone | Trial then paid | Video per shloka, topics, AI chat | Paywall, surprise charges |
| Bhagavad Gita for All (audio) | iPhone | Free | 11 Indian languages | No Android listing found |
| JKYog Krishna Bhakti | Android (~238K installs), iPhone | Free, no ads | Badges, treasure hunts, leaderboards | One teacher's commentary; 179 MB |
| Bhagavad-gita As It Is (BBT) | iPhone | $4.99 | Prabhupada purports | Paid, one tradition |
| 10 Minute Gita | iPhone | Free | 239 daily readings, word highlighting | English only; readings take 20 to 30 min per a reviewer |
| Updesh Daily | iPhone | Free | 22 commentaries, widget, reading paths | No Android listing found |
| GitaVani | iPhone | Free, no tracking | Sanskrit chant of every verse | No Android listing found |
| Arutra | Android (100K+) | Free, some books paid | Naam jap mala, streaks | Gita is one part of many |
| BhagavadGita.io | Web + open-source Flutter app | Free, nonprofit | Open API and dataset | Weak English commentary (one Reddit user) |
| Dharmik / WirelessAlien | F-Droid | Free, GPL | No ads, offline | Plain UI, Hindi and English only |
| Small ad readers | Both | Ads | Basic | Ads inside scripture |

Gap: a neutral, multi-commentary, regional-language, ad-free daily Gita app for
Android. Most polished free ones found are iPhone-only ("no Android listing found"
is not proof none exists).

## 4. What users want (from reviews and posts)

1. No tricks with money. 2. Know where to start (beginners give up at chapter 1).
3. Verses for a hard day (by feeling). 4. Small daily pieces with audio.
5. Clear narration in their language. 6. Large text for older eyes.
7. Depth when wanted (Sanskrit, word meanings, several commentaries).
8. Read together with friends or family.

Personas (illustrative): casual commuter listener; serious student memorising;
someone on a hard day; elder Bengali reader in Kolkata (large text, no accounts).

## 5. Decisions made in the chat

### Free forever
- No paywall, trial, subscription, ads or locked feature. No account. Offline.
- Tips come after launch, not in the first release (zero purchases at launch makes
  "free" impossible to doubt).
- Tips use Google Play Billing only: one-time consumable products ₹100, ₹500,
  ₹1,000; repeatable; unlock nothing; called "tips", not donations.
- Google's rule: inside an app, you may not lead users to a payment method other
  than Play Billing (tax-exempt donations are an exception, a personal tip is not).
  One developer reported a policy warning for a donation button. So the "buy me a
  coffee" link goes only on the website, GitHub and the F-Droid build.
- Costs of tips: about 15% Google service fee (15% tier for the first $1M a year,
  must enrol); new Indian merchant accounts must verify with BillDesk (KYC); the
  Play listing will show "In-app purchases", so the description's first line must
  say everything is free and the only purchase is an optional tip.
- Tip screen only in Settings, and once after finishing all 18 chapters.

### Distribution
- APK sharing works in India today, but: each phone must allow installs from that
  source once; APKs don't auto-update; "install this APK" is a common scam pattern,
  so elders are rightly wary.
- Android developer verification went live 30 Sep 2026 in Brazil, Indonesia,
  Singapore and Thailand; global rollout in 2027; no India date announced. After
  that, sideloaded apps on certified phones need a verified developer.
  Free "limited distribution" accounts reach only 20 devices. Full distribution
  outside Play costs the same $25.
- Google Play: $25 one-time registration (covers all apps; one Play account also
  covers verification for apps outside Play). Fee lost if ID is invalid; accounts
  can be closed for inactivity. Nabarun is getting a developer ID.
- New personal Play accounts: closed test with at least 12 testers opted in for
  14 straight days before production (organisation accounts are exempt but need a
  D-U-N-S number).
- F-Droid: free, must be open source, no Google/Firebase/proprietary libraries.
- Indus Appstore (PhonePe): 12 Indian languages; listing was free in year one,
  then a "nominal annual fee"; current fee not found, check before relying on it.
- Plan: APK on GitHub for testers now; F-Droid and maybe Indus at launch; Play as
  the main store.

### Features
- Translation mode per verse: Sanskrit (roman letters) / Word by word / Faithful /
  Plain / Everyday. Plain-English Gita apps already exist (The Gita Project, Gita
  for Gen Z), so this is a setting, not the app's identity.
- "Today" = one verse (about 1 minute of audio) by default, plus "Continue the
  reading" for the full passage (e.g. 2.54 to 2.72, 3 to 7 minutes).
- Two modes, chosen at first launch, changeable in Settings:
  - **Simple** (elders, any age): today's verse, picture, meaning in one language,
    big Listen, Previous and Next. Text 19 to 24 px with a size button. Nothing else.
  - **Full**: reveals features gradually (weekly rhythm after day 3, picture cards
    after week 1).
- Read-only by design (Nabarun does not want to type or record in the app).
- MVP: 700 verses (Devanagari, Bengali script, roman), word meanings, translation
  mode, picture cards for the 108 best-known verses, listen mode (background,
  speed, sleep timer, chapter downloads), reading paths (21-day essence, full Gita
  in about 240 readings, Gita for hard days), feelings finder, bookmarks, share
  cards, wheel, weekly rhythm, one reminder, font size, dark mode.
- Wave 2: all 700 picture cards, recall game, tips, chant along, memorise mode,
  public-domain commentaries side by side, widget, more audio languages.
- Wave 3: library expansion, Chanakya wisdom shelf, "Ask the Gita" (answers only
  quote and cite verses, never speak as Krishna, daily cap), Gita Jayanti
  challenge, iPhone.

### Gamification
- Research: habits took 66 days on average (range 18 to 254) to feel automatic and
  one missed day did not change the outcome (Lally et al.); broken long streaks push
  engagement below baseline (Silverman et al., 2023); people start caring about the
  streak more than the activity. The Gita's own 2.47 (act without clinging to
  results) points the same way.
- Weekly rhythm: 5 of 7 days keeps the week (2 rest days built in, never sold).
- 18-spoke chapter wheel (each spoke a chapter); picture-card collection; recall
  game (see picture, recall verse, flip); milestones of meaning; optional private
  circles; seasonal challenges.
- Never: public leaderboards, paid streak repair, points for speed, guilt wording.

### Reminders
- One a day at the user's chosen time. Ask for notification permission after the
  first verse (Android 13+ needs it), not at install.
- Show a line of the verse, never "you'll lose your streak".
- After 3 ignored days offer to move or pause; after 7 stop.
- No exact-alarm permission: Android 14 denies it to new installs by default, and
  Play limits USE_EXACT_ALARM to alarm and calendar apps. A 10-minute window is fine.
- Festival nudges (Gita Jayanti, Ekadashi, Janmashtami) opt-in only.

### Picture cards (Nabarun's idea)
- Picture superiority effect: pictures are remembered better than words, but only
  when they look distinct; similar pictures lose the effect. So 700 chariot scenes
  would fail.
- Use the Gita's own images first: 2.22 changing clothes; 2.58 tortoise drawing in
  its limbs; 2.70 rivers into a full ocean; 3.38 fire hidden by smoke, mirror by
  dust; 5.10 lotus leaf water cannot wet; 6.19 lamp in a windless place; 15.1 tree
  with roots above.
- Symbols for abstract verses; battlefield map for chapter 1.
- Krishna shown symbolically (flute, chariot, peacock feather, silhouette), never a
  generated face. Every card checked by hand.
- Made in Nabarun's home lab: ComfyUI + FLUX.1 [schnell] (Apache 2.0, commercial
  use allowed). Not FLUX.1 [dev] (non-commercial licence; risky once tips exist).
  One style LoRA so all cards match.
- About 150 KB each as WebP: 700 cards is about 105 MB, downloaded per chapter.

### Content and licensing (biggest risk)
- India copyright: author's life plus 60 years.
- Safe: Sanskrit text; Edwin Arnold (1885) and K. T. Telang (1882) translations;
  Arnold's LibriVox audio; the app's own translation.
- Check: gita/gita dataset (Unlicense, but bundles modern translators; check each);
  Swami Sivananda (died 1963, likely free in India since 2024, confirm the edition);
  Vedic Scriptures API (free for non-monetised apps, same translator checks);
  chanting audio (record with signed releases; IIT Kanpur's Gita Supersite got a
  swami's permission the same way); Indic Parler-TTS (AI4Bharat, supports Sanskrit,
  Bengali, Hindi; read its licence).
- Avoid without written permission: BBT (Prabhupada), JKYog (Mukundananda),
  Chinmaya, Gita Press.
- Write the app's own plain translation, reviewed chapter by chapter by a named
  Sanskrit scholar shown in the app.

### Name and library
- Brand should not say "Gita" so it can grow. DECIDED 7 Dec 2026: **Shashwat**
  (eternal). Store title "Shashwat: Bhagavad Gita Daily". Clear on Google Play
  (no Gita app with that name) and no conflicting mark in WIPO's global brand
  database. Rejected: Nitya (Play already has "Nitya Gita - Daily Shloka"),
  Svadhyaya (hard to say), Sarathi (crowded); Ananta, Akshara, Sada taken.
  Avoid Sutra, Updesh, Arutra (existing Gita apps).
- Later Hindu texts: Upanishads (Katha shares lines with the Gita), Ashtavakra
  Gita, Yoga Sutras, Hanuman Chalisa. Label commentaries by tradition.
- Chanakya's sayings on a separate wisdom shelf, "traditionally attributed".
- Manusmriti: undecided. The most disputed Hindu text in India (caste and women's
  rights; Ambedkar burned it on 25 Dec 1927); others read it as a record of its
  time. If added, as history with context, not daily advice.

### Ideas considered and parked (with reasons)
- Combining Gita, Quran, Bible and others: already done by several apps (Coexist,
  Sacred Verse, Faith Explorer, WorldWisdom); blurs the focus; risks offending
  believers. Maybe later as a separate sister app with scholars from each faith.
- Family voice recordings of verses: Nabarun wants a read-only app.
- AI chat in the MVP: running token cost conflicts with free forever.
- Festival greetings (Nabarun, 25 Dec 2026: "at the back burner"). On about
  eight Hindu festival days a year the home screen greets the reader, with a
  picture and a matching Gita verse. Not agreed for a release, not built.
  Samples in `design/festivals/`, with checked verses: Saraswati Puja 4.38,
  Janmashtami 4.7, Diwali 10.11. Two layouts: a small card with a close
  button, or (Claude's suggestion) the festival's verse and picture take the
  place of the verse of the day. No choice made yet.
  - Dates change every year. Proposal: put about ten years of checked dates
    in the app, separate for Bengali and Hindi where the customs differ, so it
    works offline and without updates. Corrections could come with the audio
    list the app already fetches. After the last known date, no greeting.
  - The dates need a check against a printed panjika. Example: for Kolkata in
    2028, Saraswati Puja could be 31 January or 1 February.

## 6. Tech plan (pending confirmation)
- Flutter recommended (iPhone later from the same code; the open-source
  BhagavadGita.io Flutter app is a reference). Kotlin + Compose is the alternative.
- All text in a bundled SQLite file (a few MB), offline from day one.
- Audio and pictures on Cloudflare R2: 10 GB free storage, free egress. Audio
  sizing: 40 s per verse at 64 kbps is about 320 KB; 700 verses about 224 MB per
  voice; six voices about 1.3 GB.
- Progress stored on the phone; optional sign-in later only for circles and sync.
- Privacy page on GitHub Pages. Year-one required cost: $25.

## 7. Mockups (design/ folder, and the live canvas)
- `Main.dc.html`, Full mode home (dark peacock teal #071c1f ground, saffron
  #f5a83a accent, teal #63c6cb; Gotu titles, Hind body): today's verse 2.58 with
  tortoise picture card, Devanagari text, working translation-mode switch,
  "Listen · 1 min" and "Read the verse", "Continue the reading: 2.54 to 2.72",
  chapter wheel (5 of 18, sample), weekly rhythm (4 of 5, sample), picture cards
  (38 of 700, sample), bottom bar Today / Read / Listen / Cards / Feelings.
- `Simple.dc.html`, Simple mode in Bengali (Hind Siliguri): big text, picture,
  Sanskrit in Bengali script, Kolkata Bengali meaning, big Listen, Previous / Next,
  read-the-full-passage link, text-size button.
- These are Claude Design canvas files (they need that canvas's runtime to render);
  treat them as visual specs. Translations on them are drafts for review.
- Feedback history: Nabarun asked that the translation chips read clearly as a
  mode switch (done); caught "Listen · 4 min" for a single verse (wrong, fixed to
  1 min); asked that the app not overwhelm elders (Simple mode added).

## 8. Dates
- Gita Jayanti: Sun 20 Dec 2026 (announce, recruit 15+ testers).
- Jan 2027: build MVP, translate and review chapters 1 to 6, make 108 cards.
- Feb 2027: closed test (12+ testers, 14 days). Mar 2027: Play launch (estimate).
- Apr to Jun 2027: wave 2. Gita Jayanti 2027: Thu 9 Dec, first 18-day challenge.

## 9. Open decisions
All five were decided on 7 Dec 2026. See `docs/DECISIONS.md` for the log.
1. ~~Flutter vs Kotlin~~ (decided: Flutter). 2. ~~Translation source~~ (decided:
own + public domain, Besant 1922 as English base; default style pending pilot).
3. ~~Launch languages~~ (decided: English, Hindi, Bengali). 4. ~~App name~~ (decided: Shashwat).
5. ~~Manusmriti~~ (decided: not in v1).

## 10. Suggested next steps
1. ~~Confirm the decisions above~~ (done 7 Dec 2026).
2. ~~Search Play and the trademark registry for the name~~ (done).
3. ~~Create the Play developer account~~ (done 7 Dec 2026).
4. Line up a Sanskrit reviewer and a Bengali reader.
5. Mock up the verse screen (translation mode and card flip in detail).
6. Then start the Flutter project skeleton.

## 11. Sources
- BGFA Play: https://play.google.com/store/apps/details?id=com.bgfa
- BGFA App Store: https://apps.apple.com/in/app/id6504813763
- JKYog app stats: https://appgoblin.info/apps/org.jkyog.radhakrishnabhakti
- gita/gita licence: https://awesome.ecosyste.ms/projects/github.com%2Fgita%2Fgita
- Translation copyright question: https://www.github.com/orgs/vedicscriptures/discussions/5
- India copyright terms: https://blogs.ashmolean.org/commons.wikimedia.org/wiki/Commons_Copyright_rules_by_territory/India.html
- Play 12-tester rule: https://support.google.com/googleplay/android-developer/answer/14151465
- Play payments policy: https://support.google.com/googleplay/android-developer/answer/10281818?hl=en
- Play service fee: https://support.google.com/paymentscenter/answer/112622
- BillDesk KYC: https://support.google.com/paymentscenter/answer/7421525?hl=en
- Developer verification: https://developer.android.com/developer-verification
- Verification India timeline: https://www.medianama.com/2025/08/223-google-blocks-android-apk-sideloading-2026/
- Android Developer Console fee: https://support.google.com/android-developer-console/answer/16640817
- F-Droid inclusion policy: https://www.f-droid.org/en/docs/Inclusion_Policy/
- Indus Appstore: https://www.phonepe.com/press/phonepe-announces-the-launch-of-the-indus-appstore-developer-platform/
- Exact alarms: https://developer.android.com/about/versions/14/changes/schedule-exact-alarms
- Cloudflare R2 pricing: https://developers.cloudflare.com/r2/pricing
- Picture superiority: https://en.wikipedia.org/wiki/Picture_superiority_effect
- FLUX.1 schnell licence: https://huggingface.co/black-forest-labs/FLUX.1-schnell/discussions/55
- Streak research: https://thedecisionlab.com/insights/consumer-insights/streak-creep-the-perils-of-too-much-gamification
- Manusmriti debate: https://www.outlookindia.com/national/manusmriti-explained-why-an-ancient-text-still-shapes-modern-political-debates
- Gita Jayanti 2026: https://hindutone.com/festivals/gita-jayanti-2026-date-mokshada-ekadashi/
