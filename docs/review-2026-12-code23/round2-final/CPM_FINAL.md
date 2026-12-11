# Chief PM: final check of code 23 (11 Dec 2026, main at bdfdee5)

Eight departments re-read main after PRs 40-44, verified every owner find (OWNER_FINDS.md) and last
night's fix list, with the proving test. Reports in this folder.

## Owner finds: verdict
| Find | Verdict | Proof |
|---|---|---|
| F1 Simple heading jumps | Fixed | design lock + goldens |
| F7 reopen at last verse | Fixed (Simple); Full opens Today with a Continue card by design (D21) | app_state_test (getter only); add an end-to-end test |
| F11 favourites | Works; a star saved on a non-first verse of a group can't be removed from the page (DAT-12) | no group test |
| F12 big text, small phones | Fixed for 360 dp at 1.3 + 1.75x | ux_review_test; 320 dp at 1.75x untested |
| F13 56 dp Simple header | Fixed on both home screens | design_lock_test; Full verse page checks A+ only |
| F14 groups, full passage, 18.66 | Fixed in Full; NOT in Simple on the Wisdom path (below, B2) | reading_groups_test (Full only) |
| F15/F27 Listen waits | Fixed for saved verses (11 ms, dead network). First-ever Listen still waited up to 31 s for the file list: FIXED here, 16.6 s to 4.7 s | listen_timing_test "first ever Listen" (fails before, passes after) |
| F16 silent Sanskrit/meaning | Missing file plays the rest with a note; "try again later" wording for never-recorded files remains | listen_timing_test 404 |
| F17 progress | Fixed (line on the button) | golden listen-loading-bn-light |
| F18 tanpura | Plays; stop/volume only checked with a fake player | device check |
| F19, F22 verse screens | Fixed: one frame in both views, every entry point, 3 languages | one_verse_screen_test |
| F23 Previous/Next on Full Today | Decided otherwise (D46: Today stays a dashboard, "Read the verse" opens the verse page) | |
| F24 ring same colour | Ring replaced by a line; label still teal like the border | golden light only |
| F25 settings survive reinstall | Fixed | android_backup_test; device step on first install |
| F26 audio after leaving app | Built as background play with Pause/Stop (D47) | media_session_test (fake player) |
| F21 release notes | Build would have FAILED: notes were 945 characters, Play allows 500. FIXED here (447) + PR check | changelog-check.yml |

## Before code 23 is built (binding)
- B1 (here) Release notes under 500, "last uploaded" = 22, PR check counts characters.
- B2 (verse screens) Simple "Read the full passage" on the Wisdom path skips the passage's non-Wisdom verses
  (D29 promised every verse). New installs start on Wisdom, so most readers hit it.
- B3 (Listen) After a phone call or unplugged headphones the button and notification say "Stop" over
  silence; Pause from the notification leaves the in-app button looking idle. Sync with the player state.
- B4 (owner, Play Console) Foreground service declaration for media playback (App content), with a short
  screen recording, before the upload. Google's help page confirms the declaration is required.

## Checked and not a problem
- POST_NOTIFICATIONS: media-session notifications are exempt on Android 13+ (Android developer docs), so
  Pause/Stop show without it. Manifest service and permissions now locked by a test (here).
- Light/dark flip: the open screen stays and Palette colours repaint (widget_test).

## After code 23 (parked, ranked)
Stop does not cancel the chapter download (by D31 design; ties to the mobile-data choice still open);
25 s file deadline counts queue time; "not recorded yet" wording; Faithful chip in hi/bn; notification
album and channel name English; Tele-MANAS tap to call; 4 small Simple targets (needs pictures);
parity test should check sizes and Back; DAT-12 favourites on groups; EXP-09 end of book.
