#!/usr/bin/env bash
# Checks Listen's player in the notification shade and on the lock screen of
# a real Android system (D90), on the release build. Runs inside the emulator
# job (.github/workflows/emulator-test.yml).
# Usage: tools/player_test.sh <name> <part>   (needs build/player.apk)
# Parts, run on two emulators at once: "buttons" and "everyday"; by hand,
# "living" (D123): the picture on the whole screen; "continuous" (D93): Listen playing on through the end of chapter 12.
# Starts Listen, leaves the app, then presses Pause, Play, Next and Previous
# where a reader would, with notifications off (a fresh install) and on. After each
# press it asks Android whether the sound really stopped or carried on.
# Findings: build/emulator/player-<name>/player.txt, "PLAYER ok ..." or
# "PLAYER FAIL ..."; any FAIL exits 1.
set -uo pipefail
PKG=in.shashwat.gita
PART=$2
OUT="build/emulator/player-$1"
mkdir -p "$OUT"
R="$OUT/player.txt"
: > "$R"
say() { echo "PLAYER $*" | tee -a "$R"; }
shot() { adb exec-out screencap -p > "$OUT/phone-$1.png"; }

adb root > /dev/null; sleep 3; adb wait-for-device
adb install -r build/player.apk > /dev/null || { say "FAIL could not install the app"; exit 1; }
adb shell settings put system screen_off_timeout 1800000
adb shell settings put secure lock_screen_lock_after_timeout 0
adb shell locksettings set-disabled false > /dev/null 2>&1

# Centre of the thing on screen named $1, exactly with --exact (a few tries:
# the screen may still be moving). While Listen plays, the player's bar never
# stops moving and Android won't list the screen, so hold the sound with the
# headset keys meanwhile; the Pause button is then called Play.
find_xy() {
  local xy want=$1 held=
  shift
  if sounding; then
    held=1
    adb shell input keyevent KEYCODE_MEDIA_PAUSE
    wait_sound off 10 > /dev/null; sleep 1
    [ "$want" = Pause ] && want=Play
  fi
  for _ in 1 2 3; do
    adb shell rm -f /sdcard/ui.xml
    adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1
    xy=$(adb shell cat /sdcard/ui.xml 2>/dev/null | python3 tools/emulator_find.py "$want" "$@")
    [ -n "$xy" ] && break
    sleep 1
  done
  if [ -n "$held" ]; then
    adb shell input keyevent KEYCODE_MEDIA_PLAY
    # The button needs a moment to turn from Play back to Pause.
    wait_sound on 10 > /dev/null; sleep 1
  fi
  echo "$xy"
}
# Is the app making sound now? Asks Android's audio service, not the app.
sounding() {
  local pid
  pid=$(adb shell pidof $PKG | tr -d '\r')
  [ -n "$pid" ] && adb shell dumpsys audio | grep "AudioPlaybackConfiguration" \
    | grep "/$pid " | grep -q "state:started"
}
# Waits up to $2 seconds for the sound to be $1 (on/off).
wait_sound() {
  local end=$((SECONDS + $2))
  while [ $SECONDS -lt $end ]; do
    if sounding; then [ "$1" = on ] && return 0; else [ "$1" = off ] && return 0; fi
    sleep 1
  done
  return 1
}
# Every sound Android is playing now, and the app's own log of the voice, the
# tanpura and what the phone asked for, to see which one went wrong.
players() {
  adb logcat -d | grep PLAYERLOG | tail -25
  adb shell dumpsys audio | grep "AudioPlaybackConfiguration"
  adb shell dumpsys audio | grep -iE "focus" | tail -25
}
# STAY=1 stays in the app.
# Starts Listen in the app on a long page (4.25 to 4.30, or on $2), then goes
# Home.
listen_and_leave() {
  local today xy owner
  adb shell cmd statusbar collapse
  adb shell am force-stop $PKG
  today=$(adb shell date +%Y-%m-%d | tr -d '\r')
  # Off unless a check says otherwise. Kept out of the here-document: there,
  # bash drops the quotes inside ${...:-...}, and Android then can't read
  # the file at all (the app opens on its first-launch screen).
  local extra='    <boolean name="flutter.listen_continuously" value="false" />'
  extra=${EXTRA_PREFS:-$extra}
  cat > /tmp/player-prefs.xml <<XML
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <string name="flutter.mode">simple</string>
    <string name="flutter.language">en</string>
    <string name="flutter.first_launch">2026-12-07</string>
    <string name="flutter.last_verse">${2:-4.25}</string>
    <string name="flutter.simple_day">$today</string>
    <boolean name="flutter.swipe_hint_seen" value="true" />
    <boolean name="flutter.listen_on_reset" value="true" />
${extra}
</map>
XML
  owner=$(adb shell stat -c %u /data/data/$PKG | tr -d '\r')
  adb push /tmp/player-prefs.xml /data/local/tmp/p.xml > /dev/null
  adb shell "mkdir -p /data/data/$PKG/shared_prefs && cp /data/local/tmp/p.xml /data/data/$PKG/shared_prefs/FlutterSharedPreferences.xml && chown -R $owner:$owner /data/data/$PKG/shared_prefs && restorecon -R /data/data/$PKG/shared_prefs"
  adb shell input keyevent KEYCODE_WAKEUP
  adb shell wm dismiss-keyguard
  adb shell am start -W -n $PKG/.MainActivity > /dev/null
  # A just-booted emulator can be slow, and can still show the lock screen.
  xy=
  for _ in 1 2 3 4 5 6 7 8; do
    sleep 5
    xy=$(find_xy Listen --exact)
    [ -n "$xy" ] && break
    adb shell wm dismiss-keyguard
  done
  if [ -z "$xy" ]; then shot "$1-no-listen"; say "FAIL $1: no Listen button in the app"; return 1; fi
  adb shell input tap $xy
  if ! wait_sound on 60; then shot "$1-no-sound"; say "FAIL $1: Listen did not start"; return 1; fi
  [ -n "${STAY:-}" ] && return
  adb shell input keyevent KEYCODE_HOME
  sleep 2
}
# A just-started emulator may ignore the first request to open the shade.
open_shade() {
  for _ in 1 2 3 4; do
    adb shell cmd statusbar expand-notifications; sleep 3
    adb shell dumpsys window | grep mCurrentFocus | grep -q NotificationShade && return
  done
  say "note: the shade may not be open"
}
open_lock() {
  adb shell cmd statusbar collapse; sleep 1
  adb shell input keyevent KEYCODE_SLEEP; sleep 6
  adb shell input keyevent KEYCODE_WAKEUP; sleep 3
  adb shell dumpsys activity activities | grep -qiE 'KeyguardShowing=true' \
    || say "note: the lock screen may not be showing"
}
# A press as long as a finger's (an instant tap is 0 ms).
finger() { adb shell input swipe "$1" "$2" "$1" "$2" 90; }
# press <label> <button> <sound expected after: on/off>
press() {
  local xy
  xy=$(find_xy "$2" --exact)
  if [ -z "$xy" ]; then say "FAIL $1: no $2 button"; return 1; fi
  finger $xy
  if wait_sound "$3" 15; then say "ok $1: $2 works (sound $3)"
  else shot "${1// /-}-$2-failed"; say "FAIL $1: $2 pressed, sound is not $3"; players; return 1; fi
}
# After Stop the player must leave the phone, notification included.
gone() {
  sleep 5
  if adb shell dumpsys notification --noredact | grep "NotificationRecord(" \
    | grep -q "pkg=$PKG"; then say "FAIL $1: the notification stayed after Stop"
  else say "ok $1: the player is gone after Stop"; fi
}
evidence() {
  adb shell dumpsys media_session > "$OUT/$1-media_session.txt"
  adb shell dumpsys notification --noredact > "$OUT/$1-notification.txt"
  echo "--- $1: media session"
  grep -A12 "$PKG/media-session" "$OUT/$1-media_session.txt" | grep -E "package=|active=|state=|metadata" 
  echo "--- $1: notifications of the app"
  grep "NotificationRecord(" "$OUT/$1-notification.txt" | grep "pkg=$PKG" || echo "none"
}

# The position in ms the app last gave the phone's player.
position() {
  adb shell dumpsys media_session | grep -A12 "$PKG/media-session" \
    | grep -oE ' position=[0-9]+' | head -1 | cut -d= -f2
}
# The verse the phone's player names now.
verse_shown() {
  adb shell dumpsys media_session | grep -A20 "$PKG/media-session" \
    | grep -oE 'Verse [0-9]+\.[0-9]+' | head -1
}
# What the bar on screen says, such as "0:12 of 0:45": played and total.
bar_time() { find_xy media_progress_bar --id --label; }
# While Listen plays, the bar on screen has a length and moves (D92).
bar_moves() {
  local a b
  a=$(bar_time); sleep 4; b=$(bar_time)
  if ! grep -qE '[1-9]' <<< "${b##* of }"; then
    shot "${1// /-}-bar"; say "FAIL $1: the bar shows no length ('$b')"
  elif [ "$a" = "$b" ]; then
    shot "${1// /-}-bar"; say "FAIL $1: the bar stands still at '$a'"
  else say "ok $1: the bar moves ('$a' then '$b')"; fi
}
# Drags the bar's handle to $1 percent of the verse, as a finger would.
# Android only follows a drag that starts on the handle. Call while paused.
drag_to() {
  local x1 y1 x2 y2 y from times
  read -r x1 y1 x2 y2 <<< "$(find_xy media_progress_bar --id)"
  times=$(bar_time)
  [ -n "${y2:-}" ] || { adb shell dumpsys media_session | grep -A20 "$PKG/media-session" | grep -E 'state=|metadata'; return 1; }
  # The line is inset a little on each side of its box.
  x1=$((x1 + 40)); x2=$((x2 - 40)); y=$(((y1 + y2) / 2))
  # "0:12 of 0:45", or "12 seconds of 45 seconds" on newer Android.
  from=$(python3 -c '
import re, sys
def seconds(t):
    m = re.search(r"(\d+):(\d+)", t)
    if m: return int(m[1]) * 60 + int(m[2])
    return sum(int(n) * (60 if u == "m" else 1) for n, u in re.findall(r"(\d+) (m|s)", t))
a, b = map(seconds, sys.argv[1].split(" of "))
print(a * 100 // b)' "$times") || return 1
  echo "bar $x1-$x2 at $y, '$times', from $from to $1 percent"
  adb shell input swipe $((x1 + (x2 - x1) * from / 100)) $y $((x1 + (x2 - x1) * $1 / 100)) $y 1000
  sleep 2
}
# The bar follows a finger. Run while paused, so the position only changes
# when the bar is used.
drag_bar() {
  local before after to=90
  before=$(position)
  # Far from where it is: these verses play for 15 seconds or more.
  [ "${before:-0}" -gt 9000 ] && to=10
  drag_to $to || { shot "${1// /-}-no-bar"; say "FAIL $1: no progress bar to drag"; return; }
  after=$(position)
  shot "${1// /-}-dragged"
  if [ $((after - before)) -gt 1000 ] || [ $((before - after)) -gt 1000 ]; then
    say "ok $1: dragging the bar jumps ($before to $after ms)"
  else say "FAIL $1: dragging the bar did nothing ($before to $after ms)"; fi
}

# Presses Next or Previous: another verse, still playing, its bar at 0.
# Previous is pressed twice: past 3 seconds the first press goes back to the
# start of this verse, as in any player.
turn() {
  local xy from to at
  xy=$(find_xy "action${2/Previous/Prev}" --id)
  if [ -z "$xy" ]; then shot "${1// /-}-no-$2"; say "FAIL $1: no $2 button"; return; fi
  set -- "$1" "$2" $xy
  from=$(verse_shown)
  finger $((($3 + $5) / 2)) $((($4 + $6) / 2))
  if [ "$2" = Previous ]; then
    sleep 1; finger $((($3 + $5) / 2)) $((($4 + $6) / 2))
  fi
  sleep 3
  to=$(verse_shown); at=$(position)
  if [ "$to" != "$from" ] && sounding && [ "${at:-99999}" -lt 5000 ]; then
    say "ok $1: $2 plays $to after $from"
  else shot "${1// /-}-$2-failed"; say "FAIL $1: $2 went from $from to $to, at '$at' ms"; fi
}
# Paused, the player can be swiped off the shade, as in any app. On the lock
# screen the same swipe did nothing on both test phones (23 Dec 2026), so
# there it is only noted.
swipe_away() {
  local y
  y=$(find_xy 'Verse ' | cut -d' ' -f2)
  for _ in 1 2; do
    adb shell input swipe 850 "$y" 60 "$y" 120; sleep 2
  done
  [ -z "$(find_xy 'Verse ')" ] && say "ok $1: a paused player can be swiped away" \
    || { [ "${1##* }" = lock ] && say "note $1: the paused player stays after a swipe"; } \
    || say "FAIL $1: the paused player stays after a swipe"
}

# Android's lock screen holds back presses it takes for accidental touches,
# and takes many of a script's for that: on Android 16 (23 Dec 2026) 8 of 24
# presses of Next never reached the app, and with this guard off all 24 did.
# Off here, so that this check tests our player and not the guard.
if [ "$PART" = buttons ]; then
  adb shell setprop persist.sys.test_harness 1
  adb shell pkill -f com.android.systemui
  sleep 40
fi
[ "$PART" = buttons ] && for perm in off on; do
  # Off is what a fresh install has: the app has never asked.
  if [ $perm = on ]; then adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
  else adb shell pm revoke $PKG android.permission.POST_NOTIFICATIONS; fi
  for place in shade lock; do
    n="notifications-$perm $place"
    f="notifications-$perm-$place"
    listen_and_leave "$f" || continue
    open_$place
    shot "$f"
    evidence "$f"
    if sounding; then say "ok $n: still playing after leaving the app"
    else say "FAIL $n: the sound stopped after leaving the app"; fi
    [ -n "$(find_xy 'Verse 4.')" ] && say "ok $n: the player names the verse" \
      || say "FAIL $n: no player naming the verse"
    # "Shashwat · Bhagavad Gita", or "6 min left · Shashwat" while Listen
    # plays on (D93), which is the default since D98.
    { [ -n "$(find_xy 'Shashwat · Bhagavad Gita')" ] || [ -n "$(find_xy 'min left · Shashwat')" ]; } \
      && say "ok $n: the player names the app" \
      || say "FAIL $n: the player does not name the app"
    bar_moves "$n"
    if press "$n" Pause off; then
      # Long enough for Android to treat the app as idle in the background.
      sleep 20
      if [ $place = lock ]; then open_lock; fi
      shot "$f-paused"
      drag_bar "$n"
      press "$n" Play on
      turn "$n" Next
      turn "$n" Previous
      press "$n" Pause off
      swipe_away "$n"
      shot "$f-swiped"
    fi
  done
done
# What people expect of any audio player, from outside the app (D92).
expect_sound() { # <name> <on/off>
  if wait_sound "$2" 15; then say "ok $1 (sound $2)"
  else shot "${1// /-}"; say "FAIL $1: sound is not $2"; players; fi
}
# Headphones pulled out: what Android's own audio service sends, in the same
# urgent queue. In the slow queue it once took 10 seconds to arrive, and
# this check blamed the app (Android 13, 23 Dec 2026).
headphones_out() {
  adb shell am broadcast --receiver-foreground \
    -a android.media.AUDIO_BECOMING_NOISY > /dev/null
}
# How often the phone itself has asked for the sound, to ring or for a call.
phone_asks() {
  adb shell dumpsys audio | grep "requestAudioFocus()" \
    | grep -c "AudioFocus_For_Phone_Ring_And_Calls"
}
# Android's protection of a playing app (its foreground service), kept over a
# call and given up at any other pause (D97).
# Android 17 silences an app without it while the app looks as if it plays,
# and says so only in its own list, counted here.
silenced() { adb shell dumpsys audio | grep -c "AudioHardening.*$PKG"; }
protected() { # <name> <kept/given up>
  local now=
  for _ in 1 2 3; do
    if adb shell dumpsys activity services $PKG | grep -q "isForeground=true"
    then now=kept; else now="given up"; fi
    [ "$now" = "$2" ] && { say "ok $1: protection $2"; return; }
    sleep 1
  done
  say "FAIL $1: protection $now"
}
if [ "$PART" = everyday ] && listen_and_leave "everyday"; then
  adb shell input keyevent KEYCODE_HEADSETHOOK
  expect_sound "headset button pauses" off
  adb shell input keyevent KEYCODE_HEADSETHOOK
  expect_sound "headset button plays again" on
  adb shell input keyevent KEYCODE_MEDIA_PAUSE
  expect_sound "Bluetooth pause button" off
  adb shell input keyevent KEYCODE_MEDIA_PLAY
  expect_sound "Bluetooth play button" on
  headphones_out
  expect_sound "headphones out pauses" off
  protected "headphones out" "given up"
  adb shell input keyevent KEYCODE_MEDIA_PLAY
  expect_sound "playing on after headphones out" on
  # A call. Android tells apps to pause when its ringing or the call itself
  # takes the sound. A ring without sound takes nothing, so apps play on
  # until the call is answered (Android 13 emulator, 23 Dec 2026).
  for wait in 1 6; do
    sleep $wait
    asked=$(phone_asks); muted=$(silenced)
    adb emu gsm call 5551234 > /dev/null
    # A busy emulator once took 8 seconds to ring (23 Dec 2026).
    for _ in $(seq 20); do
      ! sounding || [ "$(phone_asks)" != "$asked" ] && break; sleep 1
    done
    if wait_sound off 4; then say "ok a ringing phone pauses Listen (sound off)"
    elif [ "$(phone_asks)" != "$asked" ]; then
      players; say "FAIL a ringing phone took the sound, Listen played on"
    else say "note: Android rang without taking the sound"; fi
    [ $wait = 1 ] && shot "call"
    adb shell input keyevent KEYCODE_CALL
    # Answering can take a few seconds.
    for _ in $(seq 20); do
      sleep 1
      adb shell dumpsys telephony.registry | grep -q "mCallState=2" && break
    done
    adb shell dumpsys telephony.registry | grep -q "mCallState=2" \
      || say "FAIL the test call was not answered"
    expect_sound "an answered call pauses Listen" off
    protected "during a call" kept
    adb emu gsm cancel 5551234 > /dev/null
    sleep 2
    expect_sound "Listen carries on after the call" on
    protected "after the call" kept
    [ "$(silenced)" = "$muted" ] || say "FAIL Android silenced Listen after the call"
  done
  # Twice on 23 Dec 2026 a sound stayed on here, and 98 repeats could not
  # bring it back (D92). If it fails again, the log above says which sound
  # and whether the app got the signal.
  headphones_out
  expect_sound "headphones out right after a call" off
  protected "headphones out right after a call" "given up"
  adb shell input keyevent KEYCODE_MEDIA_PLAY
  expect_sound "playing on after headphones out and a call" on
  # Near the end of the verse: the next one starts, named, from its start.
  # Started afresh, so that the page has a next verse left.
  listen_and_leave "next-verse-start"
  open_shade
  first=$(verse_shown)
  adb shell input keyevent KEYCODE_MEDIA_PAUSE
  wait_sound off 10
  drag_to 95 || say "FAIL next verse: no progress bar to drag"
  adb shell input keyevent KEYCODE_MEDIA_PLAY
  next=$first
  for _ in $(seq 20); do
    next=$(verse_shown); [ "$next" != "$first" ] && break; sleep 1
  done
  at=$(position)
  if [ "$next" != "$first" ] && [ "${at:-99999}" -lt 5000 ]; then
    say "ok next verse: $first then $next, the bar starts again (at $at ms)"
  else say "FAIL next verse: $first then $next, the bar at '$at' ms"; fi
  bar_moves "next verse"
  shot "next-verse"
  # Pause pressed just as one verse ends and the next starts.
  for wait in 0.4 0.8 1.2 1.6 2; do
    adb shell input keyevent KEYCODE_MEDIA_PAUSE; wait_sound off 10
    drag_to 97
    adb shell input keyevent KEYCODE_MEDIA_PLAY; sleep "$wait"
    adb shell input keyevent KEYCODE_MEDIA_PAUSE; sleep 2
    expect_sound "Pause as the verse changes, after $wait s" off
    adb shell input keyevent KEYCODE_MEDIA_PLAY; wait_sound on 10
  done
  # Headphones out just then: the voice, not playing for a moment, once
  # missed it and read on (23 Dec 2026). The first sound off can be the gap
  # between two verses, so it must still be off a little later.
  bad=0
  for wait in 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.3 0.4 0.5 0.6 0.7; do
    adb shell input keyevent KEYCODE_MEDIA_PAUSE; wait_sound off 10
    # The page ends after a few verses: start it again.
    [ "$(verse_shown)" = "Verse 4.29" ] && { listen_and_leave "headphones-change"; open_shade; adb shell input keyevent KEYCODE_MEDIA_PAUSE; wait_sound off 10; }
    drag_to 97
    adb shell input keyevent KEYCODE_MEDIA_PLAY; sleep "$wait"
    headphones_out; sleep 3
    if sounding || { sleep 1; sounding; }; then bad=$((bad + 1)); players; fi
    adb shell input keyevent KEYCODE_MEDIA_PLAY; wait_sound on 10
  done
  if [ $bad = 0 ]; then say "ok headphones out as the verse changes, 12 times (sound off)"
  else say "FAIL headphones out as the verse changes: sound stayed on $bad of 12 times"; fi
  # Swiping the app away from recent apps ends Listen.
  adb shell cmd statusbar collapse; sleep 1
  adb shell input keyevent KEYCODE_APP_SWITCH; sleep 3
  shot "recent-apps"
  # The first swipe may only close Android's own tip.
  adb shell input swipe 540 1200 540 100 200; sleep 2
  sounding && adb shell input swipe 540 1200 540 100 200
  expect_sound "swiping the app away stops Listen" off
  gone "swiped away"
fi
# Blocked, Listen started, then allowed without restarting the app (Nabarun's
# order on 22 Dec 2026).
adb shell pm revoke $PKG android.permission.POST_NOTIFICATIONS
if [ "$PART" = everyday ] && listen_and_leave "allowed-while-playing"; then
  adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
  sleep 2
  open_shade
  shot "allowed-while-playing"
  press "allowed while playing" Pause off \
    && press "allowed while playing" Play on
fi
# Ended straight after starting (a headset's Stop), a few times: a leftover
# player once stayed.
[ "$PART" = everyday ] && for i in 1 2 3; do
  listen_and_leave "quick-stop-$i" || continue
  adb shell input keyevent KEYCODE_MEDIA_STOP
  expect_sound "quick stop $i" off
  gone "quick stop $i"
done
# Living Listen (D123), on a 9:16 screen with animations on: the picture comes,
# the next verse turns on the whole screen, the screen stays on while it shows
# and goes dark as usual once paused; a touch brings the buttons back.
if [ "$PART" = living ]; then
  adb shell wm size 1080x1920
  for s in window_animation_scale transition_animation_scale animator_duration_scale; do
    adb shell settings put global $s 1
  done
  awake() { adb shell dumpsys power | grep -q "mWakefulness=Awake"; }
  on='    <boolean name="flutter.listen_continuously" value="true" />'
  touch_screen() { adb shell input tap 540 500; sleep 1; }
  # Does the app ask for the screen to stay on? (A charging emulator never
  # goes dark by itself unless told to.)
  adb shell settings put global stay_on_while_plugged_in 0
  holds() { adb shell dumpsys window windows | grep -A30 "Window{.*$PKG" | grep -q KEEP_SCREEN_ON; }
  STAY=1 EXTRA_PREFS="$on
    <string name=\"flutter.theme\">dark</string>" listen_and_leave "living" 2.47 || exit 1
  adb shell settings put system screen_off_timeout 15000
  for i in 01 02 03 04 05 06 07 08 09 10 11 12 13 14; do sleep 2; shot "living-dark-$i"; done
  if awake; then say "ok living: the screen stayed on past its 15 s"
  else say "FAIL living: the screen went dark while the picture showed"; fi
  if holds; then say "ok living: the app holds the screen on"; else say "FAIL living: the app does not hold the screen on"; fi
  touch_screen; sleep 1; shot living-touched
  if sounding; then say "ok living: a touch leaves the voice on"
  else say "FAIL living: a touch stopped the voice"; fi
  sleep 8; shot living-back
  touch_screen
  xy=$(adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1; adb shell cat /sdcard/ui.xml | python3 tools/emulator_find.py Pause)
  # The bar on the button moves, so Android may not list the screen: the
  # big Listen button sits in the middle of the bottom row.
  [ -n "$xy" ] || say "note living: Pause not listed, the headset key instead"
  # Looking for the button takes longer than 5 s: the picture is back, and a
  # tap would only bring the buttons (run 53276848877). Touch, then Pause.
  sleep 4; touch_screen
  if [ -n "$xy" ]; then adb shell input tap $xy; else adb shell input keyevent KEYCODE_MEDIA_PAUSE; fi
  sleep 8; shot living-paused
  if sounding; then say "FAIL living: still sounding after Pause"; else say "ok living: paused"; fi
  if holds; then say "FAIL living: paused, but the app still holds the screen on"; else say "ok living: paused, the app lets the screen go"; fi
  sleep 20
  adb shell dumpsys power | grep -iE "wakefulness=|stayon|screenofftimeout|Wake Locks|_LOCK" | head -12
  if awake; then say "FAIL living: paused, but the screen still stays on"
  else say "ok living: paused, the screen goes dark as the phone is set"; fi
  adb shell settings put system screen_off_timeout 1800000
  STAY=1 EXTRA_PREFS="$on
    <string name=\"flutter.theme\">light</string>" listen_and_leave "living light" 2.47
  for i in 1 2 3 4 5 6; do sleep 4; shot "living-light-$i"; done
  STAY=1 EXTRA_PREFS="$on
    <boolean name=\"flutter.living_listen\" value=\"false\" />" listen_and_leave "living off" 2.47
  sleep 8; shot living-off
  STAY=1 EXTRA_PREFS="$on
    <string name=\"flutter.theme\">dark</string>" listen_and_leave "living settings" 2.47
  adb shell input keyevent KEYCODE_MEDIA_PAUSE; sleep 2
  xy=$(find_xy Settings); [ -n "$xy" ] && adb shell input tap $xy
  sleep 2; shot living-settings
  adb shell input swipe 540 1400 540 900 600; sleep 1; shot living-settings-2
  adb logcat -d | grep -iE "FATAL|ANR in $PKG" && say "FAIL living: a crash in the phone's log"
fi
# Continuous listening (D93), in the background: from 12.15 to the end of
# chapter 12 (12.15, 12.16, 12.17, 12.18 with 12.19, 12.20), with Pause,
# Play and Next from the shade during the session, then the stop at the
# chapter's end. Gaps between verses come from the app's own log.
if [ "$PART" = continuous ]; then
  adb logcat -c
  EXTRA_PREFS='    <boolean name="flutter.listen_continuously" value="true" />'
  if listen_and_leave "continuous" 12.15; then
    t0=$SECONDS
    seen="$(verse_shown)"; say "note continuous: started on $seen"
    left_first=$(adb shell dumpsys media_session | grep -A20 "$PKG/media-session" | grep -oE '[0-9]+ min left' | head -1)
    if [ -n "$left_first" ]; then say "ok continuous: the player shows '$left_first · Shashwat'"
    else say "FAIL continuous: no time left on the player"; evidence continuous-no-left; fi
    # Waits for the page to move on by itself, screen off.
    adb shell input keyevent KEYCODE_SLEEP
    next_by_itself() { # <name> <from> <seconds>
      local end=$((SECONDS + $3)) now
      while [ $SECONDS -lt $end ]; do
        now=$(verse_shown)
        if [ -n "$now" ] && [ "$now" != "$2" ]; then
          if sounding; then say "ok $1: $now follows $2 by itself, still sounding"
          else say "FAIL $1: $now follows $2, but no sound"; fi
          echo "$now"; return 0
        fi
        sleep 1
      done
      say "FAIL $1: stayed on $2 for $3 s"; players; return 1
    }
    next_by_itself "continuous screen off" "$seen" 120 > /dev/null
    adb shell input keyevent KEYCODE_WAKEUP; sleep 2
    # The screen went off, so the lock screen is back: the shade, not the
    # lock screen, is what this part presses (release check, 23 Dec).
    adb shell wm dismiss-keyguard; sleep 2
    open_shade
    press "continuous shade" Pause off
    sleep 3
    press "continuous shade" Play on
    turn "continuous shade" Next
    adb shell cmd statusbar collapse
    seen=$(verse_shown)
    # Now on 12.17: plays on, by itself, to 12.20, then stops.
    adb shell input keyevent KEYCODE_SLEEP
    for _ in 1 2 3; do
      now=$(next_by_itself "continuous to the end" "$seen" 120 | tail -1)
      case "$now" in "Verse "*) seen="$now" ;; *) break ;; esac
      [ "$seen" = "Verse 12.20" ] && break
    done
    # Minutes are rounded up, so by the last verse it must say less.
    left_later=$(adb shell dumpsys media_session | grep -A20 "$PKG/media-session" | grep -oE '[0-9]+ min left' | head -1)
    if [ -n "$left_later" ] && [ "${left_later%% *}" -lt "${left_first%% *}" ]; then
      say "ok continuous: time left went down ('$left_first' at 12.15, '$left_later' at $seen)"
    else say "FAIL continuous: time left '$left_first' at 12.15, '$left_later' at $seen"; fi
    [ "$seen" = "Verse 12.20" ] && say "ok continuous: reached $seen by itself" \
      || say "FAIL continuous: stopped at $seen, not 12.20"
    if wait_sound off 150; then
      say "ok continuous: stopped after 12.20, at the chapter's end ($((SECONDS - t0)) s in all)"
      sleep 8
      v=$(verse_shown)
      if sounding || [[ "$v" == "Verse 13."* ]]; then
        say "FAIL continuous: went on into chapter 13 ($v)"
      else say "ok continuous: did not go on into chapter 13"; fi
    else say "FAIL continuous: still sounding after 12.20"; players; fi
    adb shell input keyevent KEYCODE_WAKEUP
    # Gaps: from one verse's voice ending to the next one's starting.
    # Same emulator, the audio list already on the phone, the verses not:
    # a plain Listen tap, then one that plays on, timed alike.
    EXTRA_PREFS= listen_and_leave "plain tap" 14.5 && sleep 6
    EXTRA_PREFS='    <boolean name="flutter.listen_continuously" value="true" />' \
      listen_and_leave "continuous tap" 15.1
    # The moon's sheet, and the phone's Back on it, with the app in front.
    adb shell am start -n $PKG/.MainActivity > /dev/null; sleep 3
    xy=$(find_xy "When should Listen stop?" --exact)
    if [ -z "$xy" ]; then shot "sheet-no-moon"; say "FAIL continuous sheet: no moon on the Listen button"
    else
      finger $xy; sleep 2
      if [ -n "$(find_xy "At the end of the chapter" --exact)" ]; then
        shot "sheet-open"; say "ok continuous sheet: the moon opens the sheet"
      else shot "sheet-not-open"; say "FAIL continuous sheet: the moon opened nothing"; fi
      adb shell input keyevent KEYCODE_BACK; sleep 2
      if [ -z "$(find_xy "At the end of the chapter" --exact)" ] \
        && [ -n "$(find_xy "When should Listen stop?" --exact)" ]; then
        shot "sheet-after-back"; say "ok continuous sheet: Back closes the sheet, the verse page stays"
      else shot "sheet-after-back"; say "FAIL continuous sheet: Back did more than close the sheet"; fi
      if sounding; then say "ok continuous sheet: still playing after Back"
      else say "FAIL continuous sheet: Back stopped the sound"; fi
    fi
    adb shell am force-stop $PKG
    adb logcat -v epoch -d | grep PLAYERLOG > "$OUT/continuous-log.txt"
    python3 - "$OUT/continuous-log.txt" <<'PY' | while read -r line; do say "$line"; done
import re, sys
rows = []
for l in open(sys.argv[1]):
    m = re.match(r"\s*(\d+\.\d+).*PLAYERLOG (.*)", l)
    if m: rows.append((float(m[1]), m[2].strip()))
if not rows:
    print("note continuous: no lines in the app's log"); sys.exit()
t0 = rows[0][0]
for t, what in rows:
    print(f"note log {t - t0:6.1f} s  {what}")
# Each Listen tap to its first sound, and the files it waited for.
tap = None
for t, what in rows:
    if what.startswith("listen tap"): tap = (t, what[len("listen tap "):])
    elif what.startswith("listen: first sound") and tap:
        print(f"note timing: Listen on {tap[1]}: first sound {t - tap[0]:.1f} s after the tap")
        tap = None
# The gaps are for the first session only (12.15 to 12.20).
taps = [i for i, (t, w) in enumerate(rows) if w.startswith("listen tap")]
if len(taps) > 1: rows = rows[:taps[1]]
# Silence from one verse's voice ending to the next one's starting; a
# pause asked for in the test (phone pause) is left out.
# Counted from the first sound: the wait for the first download is not a
# gap between verses.
off = None; gaps = []; asked = False; started = False
for t, what in rows:
    if what.startswith("voice on"): started = True
    if not started: continue
    if what.startswith("voice off"): off = t
    elif what.startswith("voice on") and off is not None:
        if not asked: gaps.append(t - off)
        off = None; asked = False
    elif "pause" in what.lower() or what.startswith("Next"): asked = True
if gaps:
    print("note continuous: gaps between verses (s): " + ", ".join(f"{g:.1f}" for g in gaps))
    print(("ok" if max(gaps) < 3 else "FAIL") + f" continuous: longest gap {max(gaps):.1f} s")
PY
  fi
fi
# A verse longer than the screen, app in front (D100): pictures every 3 s,
# to see the page move up softly with the word being read. For looking at,
# not a pass or fail: the meaning's place depends on the voice.
if [ "$PART" = continuous ]; then
  EXTRA_PREFS='    <boolean name="flutter.listen_continuously" value="true" />
    <long name="flutter.text_step" value="2" />'
  if listen_and_leave "long verse" 1.26; then
    adb shell am start -n $PKG/.MainActivity > /dev/null
    for i in $(seq -w 1 50); do shot "long-$i"; sleep 2; done
    say "note long verse: 50 pictures taken, on $(verse_shown)"
  fi
fi
# A film of the longest title, with Next pressed, to see it on a phone.
if [ "$PART" = buttons ] && listen_and_leave "film" 11.33; then
  open_shade
  xy=$(find_xy actionNext --id)
  adb shell screenrecord --size 540x1200 --bit-rate 900000 --time-limit 22 /sdcard/film.mp4 &
  sleep 13
  set -- $xy
  [ $# = 4 ] && adb shell input tap $((($1 + $3) / 2)) $((($2 + $4) / 2))
  wait $!
  adb pull /sdcard/film.mp4 "$OUT/film.mp4" > /dev/null
  shot "film"
  # Cloud sessions can't fetch artifacts, so the film goes into the log.
  base64 -w 4000 "$OUT/film.mp4" | sed 's/^/FILM /'
fi
adb shell cmd statusbar collapse
adb logcat -d > "$OUT/logcat.txt"
echo "--- phone log"
grep -iE "audio_?service|ForegroundService.*$PKG|media controls|FATAL" "$OUT/logcat.txt" | grep -v "AudioServiceStub" | tail -40
! grep -q "PLAYER FAIL" "$R"
