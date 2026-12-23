# Owner 4. Not built yet, left over, and not checked

Written 23 December 2026, from the code on `main` (code 40, 1.1.62).

## Decided, not in the app yet
| What | Where it stands |
|---|---|
| Continuous listening (D93) | After launch. A switch in Settings ("Listen continuously"), off at first, announced by a first-use tip, at most 2 tips per launch; "Listen to this chapter" on the chapter page, which downloads the whole chapter on mobile data too; the page follows the voice; the tanpura fills the gaps; a bar for the whole session. The daily verse plays one verse only. Stops at the end of the chapter unless a timer runs. While it plays, the Listen button shows the time left with the progress along its edge, and a moon opens "When should Listen stop?" (end of chapter, 15, 30 or 60 minutes); this is the sleep timer, approved 23 Dec |
| Help page for readers (D95) | After launch. Short, visual and intuitive, linked from Settings; separate from this manual, which stays exhaustive. Design not approved: pictures first |
| Tips to support the app (₹100, ₹500, ₹1,000) | After launch |
| Picture-card collection, recall game | Planned; nothing in the app |
| Word and Everyday translations, word meanings | The switch can show them, but no verse has the text yet |
| Faithful in Hindi and Bengali | Not written |
| Scholar's review of the translations | Under way; the app says "draft" |

## Left over in the code
Harmless, never seen by readers:
- 16 texts no screen uses: `navListen`, `navCards`, `listenSoon`, `cardsCount`,
  `cardsRecallSoon`, `audioSoon`, `textBigger`, `sourcesTitle`,
  `sanskritHeading`, `romanHeading`, `meaningHeading`, `groupNote`,
  `helplineBody`, `hardDay`, `tipsWillShow`, `listenLoading`.
- Texts for cases that can't happen with today's data: `modeWord`,
  `modeEveryday`, `wordMeanings`, `wordsNotReady`, `noTranslationYet`,
  `fallbackEnglish`, `fallbackMode`.
- Test builds only: `sampleNotice`, `chapterNotBundled`, and the "Show all
  features now" switch (`revealAll`, `revealAllHint`).

## Worth a look
- **Headphones out right after a phone call.** The sound sometimes stays on
  (seen on test phones, 23 Dec 2026). The fix is planned for the next
  release (D92). Unplugging at other times pauses Listen.
- **The Download all progress bar.** The done part is orange and the part
  still to come is solid teal, so at 2% it looks almost full (see the
  pictures in [lesson 12](12-player-and-downloads.md)). The Listen button's
  line, by contrast, uses a pale teal for what is left.

## Not checked for this manual
Everything else here was read in the code or seen in a picture of the running
app. These were not:
- A real Samsung or Vivo phone: how its maker draws the player and how its
  battery saver treats the reminder.
- The live size of Download all. The approved design says about 65 MB. The
  "64 MB" in the pictures comes from stand-in files.
- TalkBack by ear. The spoken names are in the code; nobody listened to them
  for this manual.
- How each app (WhatsApp, Instagram) treats the shared caption.
- Whether the hosted privacy page matches the app today, and the Play Console
  forms.
- The Google Play update flow end to end. Its three messages come from the
  code; only the first is pictured.
