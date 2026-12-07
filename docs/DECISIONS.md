# Decisions log

Every locked decision, newest at the bottom, with its date and reason.
Change a locked decision only by adding a new entry that replaces it.
Reasons and research behind the early decisions are in `docs/HANDOFF.md`.

## Locked

### D1. App name: Shashwat (7 Dec 2026)
- Name "Shashwat" (eternal). Store title "Shashwat: Bhagavad Gita Daily".
- Clear on Google Play (only unrelated school apps) and in WIPO's global
  trademark database (only an Indian class 9 mark for switchgear).
- Rejected: Nitya (Play already has "Nitya Gita - Daily Shloka"), Svadhyaya
  (hard to say), Sarathi (crowded), Forever, Ananta, Akshara, Sada (taken),
  Gita Path, Gita Daily, Gita Today, Shloka (generic or taken).

### D2. Framework: Flutter (7 Dec 2026)
- Flutter, not Kotlin. One codebase leaves the door open for iPhone later.

### D3. Launch languages: English, Hindi, Bengali (7 Dec 2026)
- Bengali copy in Kolkata-style Bengali.

### D4. Manusmriti: not in v1 (7 Dec 2026)
- Left out of the first release. Any later inclusion only as history with
  context, never as daily advice.

### D5. Translations: own work and public domain only (7 Dec 2026)
- Never use, and never ask permission for, modern copyrighted translations
  or commentaries.
- English base text: Annie Besant's translation, 1922 Madras edition
  (public domain).
- Claude writes original plain-English renderings from the Sanskrit (other
  translations read only for understanding, never copied) and simplified
  modern versions of Besant.
- Status: a pilot of about 15 verses is under review. Which style becomes the
  default is still pending (see Pending below).

### D6. Google Play developer account (7 Dec 2026)
- Created on shashwatgitaapp@gmail.com (separate from the personal Gmail).
- Personal account, developer name "Shashwat App", $25 one-time fee paid.
- Declared as a non-trader for the EU. No website listed for now.

### D7. Source of truth: this repo (7 Dec 2026)
- This private GitHub repo (NabarunCode/shashwat) holds the current docs and
  code. The old folder on the PC is not kept in sync.
- Every locked decision is recorded in this file.

### D8. App id: in.shashwat.gita (7 Dec 2026)
- Android application id and package name `in.shashwat.gita`, used by the
  Flutter app (PR #2). It is permanent once the first build is uploaded to
  Google Play.

## Pending (not locked)
- English translation default: waiting on the pilot review (D5).
- Placeholder English text in the app until the translation is chosen.
- On-device build route (how test APKs are built on the PC).
