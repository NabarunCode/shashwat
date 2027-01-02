# Owner 4. Not built yet, left over, and not checked

This page is an honest list of what the app does not have yet, what is left over in its code, and
what nobody has checked. It was written on 23 December 2026 from the code on `main`. The newest
build was then code 42, version 1.1.65; it is updated with every change since (D94).

## Decided, but not in the app yet

### Everything else
| What | Where it stands |
|---|---|
| Living Listen (D119) | Picked on 2 January 2027 for code 52. While Listen plays, the picture fills the screen and the buttons fade until you touch. Its details and its speed are still being checked. |
| A simpler first open (D119) | Picked for code 52. The first screen asks only for the language, then today's verse opens in Simple view. |
| The Gita in 18 days (D119) | Picked for code 52. One chapter's key verses a day, started from a card in Chapters. |
| A help page for readers (D95) | Planned for after the launch. It will be short and visual, and Settings will link to it. This manual stays separate and complete. The design is not approved yet, and you will see pictures first. |
| Tips to support the app (₹100, ₹500 and ₹1,000) | Planned for after the launch. |
| A collection of picture cards, and a game to recall verses | Planned. Nothing of it is in the app. |
| The Faithful translation in Hindi and Bengali | Not written yet. |
| The review of our translations by a Sanskrit scholar | Under way. Until it is finished, the app calls them a draft. |

## Decided against
- **The Everyday translation and the meaning of each Sanskrit word (D117).** Plain and Faithful
  already give the meaning. The app's code could still show them, but the texts will not be written.
- **Learn by heart (D119).** Hearing a line, repeating it and hiding the words, step by step.

## Festival dates to check
- The festival card (D118) has dates for 2027 to 2029. The years after that must be added to
  `lib/data/festivals.dart`, or the card shows only on 23 and 26 January.
- Saraswati Puja 2028 is set to 31 January. Check it against the West Bengal holiday list for 2028.
- Ram Navami 2029 is left out, because the sources do not settle the day.
- No date was checked against a printed panjika.

## Left over in the code
These pieces do no harm, and readers never see them.
- 16 texts are not used by any screen: `navListen`, `navCards`, `listenSoon`, `cardsCount`,
  `cardsRecallSoon`, `audioSoon`, `textBigger`, `sourcesTitle`,
  `sanskritHeading`, `romanHeading`, `meaningHeading`, `groupNote`,
  `helplineBody`, `hardDay`, `tipsWillShow`, `listenLoading`.
- These texts are for cases that cannot happen with the verses we have today: `modeWord`,
  `modeEveryday`, `wordMeanings`, `wordsNotReady`, `noTranslationYet`,
  `fallbackEnglish`, `fallbackMode`.
- These appear only in test builds: `sampleNotice`, `chapterNotBundled`, and the "Show all
  features now" switch (`revealAll`, `revealAllHint`).

## Worth a look
- **The tablet layout on a real tablet.** We checked it on drawn screens of 7 and 10-inch tablets, in
  all three languages and both ways up (D109). Nobody has tried it on a real tablet yet.
- **Unplugging the headphones right after a phone call.** On 23 December 2026 a sound continued
  twice on test phones when Listen should have paused. It did not happen again in 98 repeats, so we
  do not know the cause (D92). The app now guards its pause more strictly.
- **Listen after a phone call longer than 10 minutes.** In one 12-minute call on our Android 17
  test phone, Listen stayed paused afterwards and Play brought the sound back (D97). We have not
  tested a call that ends just after 10 minutes, opening the app later, or a real phone.
- **A headset's Play button after the sleep timer.** When the timer stops Listen, the phone's
  player is removed, so a headset press then does nothing in the app (D111 covers only the Listen
  button). We have not checked whether Android still passes that press to the app.
- **Buttons on the lock screen.** Android 16 sometimes takes a press for an accidental touch and
  does not pass it on to the app (D92). We saw this with presses made by a script, and have not
  checked how often it happens with a real finger.

## Not checked for this manual
Everything else in this manual was read in the code or seen in a picture of the running app. These
things were not checked:
- **Real Samsung and Vivo phones.** We do not know how they draw the player, or whether their
  battery saver holds back the reminder.
- **The real size of Download all audio.** The approved design says about 65 MB. The "64 MB" in the
  pictures comes from files that were made only for the test.
- **How TalkBack sounds.** The spoken names are in the code, but nobody listened to them for this
  manual.
- **What other apps do with a shared verse.** WhatsApp and Instagram may or may not show the message and
  its link (D110), or may trim the tall picture.
- **The privacy policy on the web and the forms in Play Console.** We did not compare them with the
  app as it is today.
- **A complete update through Google Play.** The three messages come from the code, and only the
  first one has a picture.
