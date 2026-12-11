# Experience, final check (11 Dec 2026, main at bdfdee5)

Read from code and test bodies. One test run: `one_verse_screen_test.dart --plain-name 'every Full entry point en'` passes (3 s). No device, so everything marked "device" is unverified.

## Every way into a verse (current code)

Widgets: S2 = `SimpleHome` pager (`simple_home.dart`, one `_SimpleVersePage`). S9 = `VerseScreen` (`verse_screen.dart`). The widget is the same in en, hi, bn (only text, digits and fonts change; no per-language branch in the flow).

| Entry | Renders | Header | Prev / Next / swipe | Listen | Star | Scope of Next | Back lands |
|---|---|---|---|---|---|---|---|
| Simple home / reopen | S2 | app name + date, Language, A+, Settings | yes / yes / yes | yes | yes (heading) | whole path (Wisdom or Full), crosses chapters | exits app |
| Simple > Chapters > chapter > verse | S2 (`openVerse` pops to first route, `verse_screen.dart:40-46`) | as S2 | as S2 | as S2 | as S2 | whole path (list is closed) | exits app |
| Simple > Chapters > Wisdom path > chapter > verse | S2 (same call) | as S2 | as S2 | as S2 | as S2 | whole path | exits app |
| Simple > Chapters > Favourites > verse | S2, `within` and `title` thrown away | as S2 | as S2 | as S2 | as S2 | **whole path, not the favourites** | exits app |
| Simple "Read the full passage" | S2 on passage's first verse (`full_home.dart:~590`, `simple_home.dart:84-85`) | as S2 | as S2 | as S2 | as S2 | **follows Wisdom path, not the passage** | exits app |
| Simple > Feelings | none: Simple has no way to Feelings or the helpline | | | | | | |
| Full Today card | `TodayVerseCard` (dashboard, not a verse page) | app name + date, Language, A+, Settings, "Simple view" pill | **no / no / no** | yes (small) | **no** | n/a | exits app |
| Full Today > Read the verse / Continue card | S9, `within` null = whole path, title = chapter name | Back, chapter name, Language, A+, Settings | yes / yes / yes | yes | yes | whole path | Today tab |
| Full Today > Continue the reading | S9, `within` = passage, title "Passage a to b" | as above | stops at passage ends | yes | yes | passage | Today tab |
| Full Read tab > chapter > verse | S9, `within` null (was chapter-bounded) | as above, title follows chapter of the verse | yes, runs on into next chapter | yes | yes | whole path | chapter list (of the first chapter, even after Next crossed into another) |
| Full Read tab > Wisdom path > chapter | S9, same | same | same | same | same | Wisdom path | chapter list |
| Full Favourites > verse | S9, `within` = favourites | as above | favourites only | yes | yes | favourites | Favourites list |
| Full Feelings > verse | S9, `within` = 3 to 4 verses | as above | stops after them | yes | yes | feeling's verses | Feelings tab |
| Full passage (Today) | S9 | as above | passage only | yes | yes | passage | Today tab |

Differences between two entries in the same view:
- Simple: Favourites and passage entries do not behave as D46 says ("stay bounded lists"); Full does. Same entry, two behaviours by view. Finding N1.
- Full: Today card vs S9 (no Prev/Next/star on Today): decided, D46 ("Today stays a dashboard").
- S2 vs S9 body (decided in D46 as "Full extras"): S2 always shows Plain at `size+2` (22 at 1x), S9 shows the chosen mode at 19x scale (19 at 1x); S2 has the "Today" jump and "Wisdom path" label and "Read the full passage" link, S9 has none of them; picture radius 20 vs 18; S2 has the Chapters and Full-view row, S9 has a Back arrow instead. A reader who switches view mid-verse sees different type sizes for the same verse. Not a bug but this is what "three verse screens" will still look like to him. Needs his eyes on one S2 vs S9 pair at 1x.

## Other walks
- First install: Welcome (mode) then home replaces it. New install gets Wisdom path (`app_state.dart:42-50`, only when `first_launch` is absent, so no existing user flips). Good.
- Reinstall: `AndroidManifest.xml:21-24` `allowBackup="false"`, `fullBackupContent="false"`, `dataExtractionRules` excluding root/file/database/sharedpref in cloud-backup and device-transfer. Test exists, string-level only.
- View switch mid-verse: `state.mode =` swaps `home`; Simple to Full shows today's verse plus a Continue card for the verse being read; Full to Simple opens on `lastVerseId`. Listen is stopped by `main.dart:45-52`. Settings mode switch pops to first (`settings_screen.dart:43`).
- Language switch mid-verse: text switches at once, Listen stops (`main.dart:45-52`). Sanskrit voice switch mid-Listen does not stop it (old voice finishes this verse; harmless).
- Leave app during Listen: foreground media service (manifest `service` with `mediaPlayback`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `MainActivity : AudioServiceActivity`, `ic_stat_listen` present). Notification Stop calls `listen.stop()` then `super.stop()` (`media_session.dart:88-92`), which resets the controller to idle, so the app shows the idle Listen button on return. Notification Pause sets `paused`; the app button then looks like idle "Listen" (not "Stop") and a tap resumes (`listen_button.dart:23-26`, `listen_controller.dart:277`). Swipe-away stops (`onTaskRemoved`). Works in code and in `media_session_test`; device unverified.
- Next morning: `refreshIfNewDay` on resume (`app.dart:96-108`). Only on resume: an app left on screen across midnight stays on yesterday until it is backgrounded once. Simple keeps showing the verse he was reading (by design) with a "Today" button.
- 18.78 then Next: button greyed, no message (`simple_home.dart:~243`, `verse_screen.dart` `onTap: null`). 1.1 Previous: greyed, fine. On the Wisdom path the last wisdom verse is the end.

## Owner finds

| Find | Status | Where | Proof |
|---|---|---|---|
| F7 reopen at last verse | FIXED in Simple, PARTLY in Full (opens Today with a Continue card, one tap more; D21 wording says "reopen") | `simple_home.dart:78-80` reads `lastVerseId`; saved on commit `:93-110`, S9 `verse_screen.dart:~118` | `widget_test.dart :: Simple swipe follows the finger and settles on the next verse` (starts from `last_verse 2.47`, asserts saves). Full Continue card: `one_verse_screen_test` only if the card is a VerseScreen entry, and that branch is `if (...isNotEmpty)`, so it can skip silently. No test that Full Today shows the Continue card. |
| F11 favourites (entry) | PARTLY. Star works in S2 and S9; list is two taps deep (Chapters > Favourites) in both views; Full Today has no star (decided); Simple Favourites does not walk the favourites (N1) | `reading_controls.dart:109-129`, `read_screen.dart` FavouritesScreen | `app_state_test.dart :: remembers the last verse and favourites` (state only). `one_verse_screen_test` opens Full Favourites but never taps the star in a screen assert. **No test** that the star toggles from S2/S9 or that Simple Favourites opens. Propose: tap `Icons.star_outline_rounded` in S2, open Chapters > Favourites, expect the row, tap it, expect S2 on that verse. |
| F19 third verse screen / stray "Tt" | FIXED (Simple lists pop to S2). `Icons.text_fields` is still on Full Today's "Simple view" pill (`full_home.dart:~143`), which is not a verse screen | `verse_screen.dart:40-46` | `widget_test.dart :: a verse picked in Simple view opens in Simple view (D44)` (asserts no VerseScreen, no AppBar). Covers Wisdom path > chapter in en only; no hi/bn, no Favourites, no passage. |
| F22 still three verse screens | PARTLY. Entry points are now two widgets (S2 in Simple, S9 in Full) plus the Today dashboard; control set is identical, body and header frame are not (see differences above) | `verse_screen.dart:128-210`, `simple_home.dart:134-310` | `one_verse_screen_test.dart :: Simple home en/hi/bn`, `every Full entry point en/hi/bn`, `a chapter verse runs on into the next chapter (D46)`; passes. Too weak to stop a fourth variant: checks widget *types* only (`LanguageButton`, `BigButton` x2, `ListenButton`, `VerseHeading`), not the Simple entries at all (Chapters, Favourites, passage), not Today, not `FavouriteButton`, not Back destination, and the Continue entry is conditional. |
| F23 no Previous/Next on Full Today | DECIDED-OTHERWISE (D46: Today stays a dashboard, "Read the verse" opens S9) | `full_home.dart:396-582` | `one_verse_screen_test` asserts S9 after "Read the verse". No test that Today stays without Prev/Next (intended). He asked for this twice; make sure he has seen D46's wording. |
| F25 settings survive reinstall | FIXED in code | `AndroidManifest.xml:21-24`, `res/xml/data_extraction_rules.xml` | `android_backup_test.dart :: Android backup and device transfer are off` (reads the files; not run on a device). Device step still needed: uninstall, reinstall, expect Welcome. |

## Round-1 items

| Item | Status | Where | Proof |
|---|---|---|---|
| 11 One verse screen per view + parity test (EXP-01, EXP-02, UX-05) | PARTLY (see F22) | as F22 | as F22 |
| 13 Passage scope, off-path splice, chapter end (EXP-07, DAT-03, EXP-08) | EXP-08 FIXED (chapter rows open with whole path, `read_screen.dart:~140` `openVerse(context, rows[i])`). DAT-03 FIXED in S9 (`verse_screen.dart:97-104`), Simple needs none. **EXP-07 NOT FIXED in Simple** | `verse_screen.dart:40-46` drops `within` | EXP-08: `one_verse_screen_test :: a chapter verse runs on into the next chapter (D46)`. DAT-03: **no test** (`reading_groups_test` Next-from-1.1 is the nearest; propose opening an off-path verse on Wisdom path and asserting Next goes to its neighbour, not 1.1). EXP-07: no test. |
| 15 Refresh on new day (DAT-01) | FIXED | `app.dart:96-108`, `app_state.dart:52-59` | `widget_test.dart :: back in the morning: Today moves on without a restart` (Full, resume event). Not covered: Simple, app foreground across midnight. |
| EXP-01 Today Prev/Next/star | DECIDED-OTHERWISE (D46) | | |
| EXP-02 one header set | PARTLY: Language, A+, Settings and star on S2/S9; S9 lacks the "Today" jump | `verse_screen.dart:171-211` | one_verse_screen_test (types only) |
| EXP-03 backup | FIXED | manifest | android_backup_test |
| EXP-04 audio after leaving app | DECIDED-OTHERWISE and FIXED (D47: keeps playing, Pause/Stop) | `media_session.dart`, manifest | `media_session_test.dart :: phone controls show the verse with Pause/Play and Stop`; `listen_test.dart` pause/stop tests. No lifecycle or manifest test; **device only** for Stop from the notification. |
| EXP-05 stop Listen on language/view/voice change | PARTLY: language and mode yes, bed-off yes, Sanskrit voice no | `main.dart:45-60` | **no test** (logic is inline in `main()`, not testable). Move into `AppState`/`ListenController` and test. |
| EXP-06 theme flip | PARTLY. Navigator survives (GlobalKey); the comment at `app.dart:62-66` and the test claim repaint, but see N3 | `app.dart:55-70` | `widget_test.dart :: light/dark flip repaints in place: the open screen stays` (asserts Settings stays and scaffold colour flips; does not check text or Palette colours inside the open screen) |
| EXP-07 | NOT FIXED (see 13) | | |
| EXP-08 | FIXED | | see 13 |
| EXP-09 end of book | NOT FIXED (parked) | `simple_home.dart` `next == null ? null` | no test |
| EXP-10 Feelings/helpline from Simple | NOT FIXED (parked, owner choice) | | no test |
| EXP-11 Simple 8 s rule | NOT FIXED (parked) | `simple_home.dart:98-106` | no test |
| EXP-12 captive network wait | PARTLY: manifest from disk, 25 s per-file deadline (`listen_controller.dart:fileDeadline`); each attempt 5 s connect + 5 s stall, 3 attempts (`audio_store.dart:64-66`). Offline first Listen can still show 0% for up to 25 s | `listen_controller.dart:~299` | `listen_timing_test.dart` (timing with fakes); device unverified |

## New findings (ranked)

1. [N1] P1, S. `verse_screen.dart:40-46`, `simple_home.dart:84-85`. In Simple, "Read the full passage" and Favourites open S2 but Previous/Next ignore the list: from a passage's first verse Next skips the passage's non-Wisdom verses (the button promised all of them), and from Favourites Next walks the whole path, not the starred verses. D46 says these "stay bounded lists"; in Simple they do not. Same entry, different behaviour by view, exactly the kind of thing he finds. Fix: `SimpleHome` keeps an optional `_scope` (verse ids + title) set by `openVerse`, used by `previousGroup/nextGroup`, cleared by the "Today" button or when Previous/Next runs off its ends; show the scope title in the heading label. Test: Simple, open passage 1.1 to 1.11 on Wisdom path, tap Next, expect 1.2.
2. [N2] P1, S. `test/one_verse_screen_test.dart`. The parity test is the only guard for his repeated complaint and it cannot see the two cases he hit: Simple entries (never opened) and the Today card. Make it assert, for every entry in the table above in en/hi/bn: same set of keyed controls (give `LanguageButton`, `TextSizeButton`, `SettingsButton`, `FavouriteButton`, `ListenButton`, Previous, Next keys), Back destination, and Next scope; remove the `if (...isNotEmpty)` skip. Add a Simple Chapters, Favourites and passage walk.
3. [N3] P1, S, unverified. `app.dart:55-70`. `KeyedSubtree(key: ValueKey(dark))` sits above the GlobalKey Navigator, so the navigator and open pages are reparented, not rebuilt. Const pages (`const SettingsScreen()`) and widgets that read static `Palette.*` without `Theme.of` are not rebuilt, so after a sunset flip an open screen can keep light-mode text on a dark background or the reverse. The test only checks the scaffold colour. Fix: after a flip, force a rebuild of the tree (visit `markNeedsBuild` post-frame, or read `Palette.isDark` through an InheritedWidget). Test: open Settings, flip, assert a `Palette.text` coloured `Text` inside changed colour.
4. [N4] P1, S. `listen_controller.dart`, `lib/audio/*` (no `AudioSession` use). A phone call, unplugged headphones or another app's audio pauses just_audio by itself; the controller still says `playing`, so the button shows "Stop" and the notification shows Pause over silence. Also on notification Pause the in-app button looks identical to idle (headphones, "Listen"), mid-verse. Fix: subscribe to `playerStateStream.playing` in `JustAudioBackend` and call `pause()/resume()` on the controller; label the paused button "Resume" or keep the Stop look dimmed. Test: fake backend emits playing=false, expect `listen.paused`.
5. [N5] P1, S, device. `AndroidManifest.xml`. No `POST_NOTIFICATIONS` and no runtime request. On Android 13+ the media notification may be hidden, so "stop from the notification" may not be reachable for a new user. Not verified (media-session notifications may be exempt; check on an Android 13/14 phone before upload). Also `androidStopForegroundOnPause: true` means a paused verse can be killed in the background; resume then does nothing visible. Add a manifest test (service, `mediaPlayback` type, the two permissions) beside `android_backup_test`.
6. [N6] P2, S. `simple_home.dart:~243`, `verse_screen.dart` Next. At the last verse Next is silently greyed; finishing the book feels like a dead end. Fix: on the last page Next reads "Begin again" (jumps to 1.1 or the first Wisdom verse) with one line "You have read to the end." Same as EXP-09; log in DESIGN.md.
7. [N7] P2, S. `simple_home.dart:98-106`. Simple counts a verse read only on Next or Listen to the end; no 8 s rule (Full has it). Someone who reads today's verse and closes the app gets no active day and an empty wheel when they open Full. Same for Simple having no Feelings/helpline route (EXP-10; ask him).
8. [N8] P2, S. `main.dart:45-60`, `app.dart:96-108`. Mid-Listen stop on language/view is wired inline in `main()` with no test, and the Sanskrit voice change is missed. The new-day refresh runs only on resume, so an open screen across midnight stays on yesterday. Fix: move the listener into `AppState`/`ListenController`, add voice, add a one-shot timer at local midnight; test both.

## Keep
- Welcome as one question; Simple pager with soft settle and Today jump; D45 Wisdom default for new installs only; resume at last verse in Simple; Continue card in Full; chapter rows run on across chapters; media notification with Pause and Stop; the new `android_backup_test`.

## What he will notice first on the next build
1. Simple Favourites or passage Next going to a verse outside the list (N1).
2. S2 and S9 showing the same verse in different type sizes and frames after a view switch.
3. A dark-mode screen with light-mode text after sunset (N3), if the cause is as read.
4. Pause from the notification leaving the in-app button looking idle (N4).
