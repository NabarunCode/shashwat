#!/usr/bin/env bash
# Checks Listen's player in the notification shade and on the lock screen of
# a real Android system (D90), on the release build. Runs inside the emulator
# job (.github/workflows/emulator-test.yml).
# Usage: tools/player_test.sh <name>   (needs build/player.apk)
# Starts Listen, leaves the app, then presses Pause, Play and Stop where a
# reader would, with notifications off (a fresh install) and on. After each
# press it asks Android whether the sound really stopped or carried on.
# Findings: build/emulator/player-<name>/player.txt, "PLAYER ok ..." or
# "PLAYER FAIL ..."; any FAIL exits 1.
set -uo pipefail
PKG=in.shashwat.gita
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
# the screen may still be moving).
find_xy() {
  local xy
  for _ in 1 2 3; do
    adb shell rm -f /sdcard/ui.xml
    adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1
    xy=$(adb shell cat /sdcard/ui.xml 2>/dev/null | python3 tools/emulator_find.py "$@")
    [ -n "$xy" ] && { echo "$xy"; return; }
    sleep 1
  done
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
# Starts Listen in the app on a long page (4.25 to 4.30), then goes Home.
listen_and_leave() {
  local today xy owner
  adb shell cmd statusbar collapse
  adb shell am force-stop $PKG
  today=$(adb shell date +%Y-%m-%d | tr -d '\r')
  cat > /tmp/player-prefs.xml <<XML
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <string name="flutter.mode">simple</string>
    <string name="flutter.language">en</string>
    <string name="flutter.first_launch">2026-12-07</string>
    <string name="flutter.last_verse">4.25</string>
    <string name="flutter.simple_day">$today</string>
    <boolean name="flutter.swipe_hint_seen" value="true" />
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
# press <label> <button> <sound expected after: on/off>
press() {
  local xy
  xy=$(find_xy "$2" --exact)
  if [ -z "$xy" ]; then say "FAIL $1: no $2 button"; return 1; fi
  adb shell input tap $xy
  if wait_sound "$3" 15; then say "ok $1: $2 works (sound $3)"
  else shot "${1// /-}-$2-failed"; say "FAIL $1: $2 pressed, sound is not $3"; return 1; fi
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
# The progress bar moves by itself and follows a finger (D92). Run while
# paused, so the position only changes when the bar is used.
drag_bar() {
  local box x1 y1 x2 y2 y before after
  box=$(find_xy media_progress_bar --id)
  if [ -z "$box" ]; then shot "${1// /-}-no-bar"; say "FAIL $1: no progress bar"; return; fi
  read -r x1 y1 x2 y2 <<< "$box"
  y=$(((y1 + y2) / 2))
  before=$(position)
  [ "${before:-0}" -gt 0 ] && say "ok $1: the bar moved on while playing ($before ms)" \
    || say "FAIL $1: the bar is at '$before' after playing"
  adb shell input swipe $((x1 + (x2 - x1) / 4)) $y $((x1 + (x2 - x1) * 3 / 4)) $y 800
  sleep 2
  after=$(position)
  shot "${1// /-}-dragged"
  [ "${after:-0}" -gt $((${before:-0} + 1000)) ] \
    && say "ok $1: dragging the bar jumps ($before to $after ms)" \
    || say "FAIL $1: dragging the bar did nothing ($before to $after ms)"
}

for perm in off on; do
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
    [ -n "$(find_xy 'Shashwat · Bhagavad Gita')" ] && say "ok $n: the player names the app" \
      || say "FAIL $n: the player does not name the app"
    if press "$n" Pause off; then
      # Long enough for Android to treat the app as idle in the background.
      sleep 20
      if [ $place = lock ]; then open_lock; fi
      shot "$f-paused"
      drag_bar "$n"
      press "$n" Play on
      press "$n" Stop off
      gone "$n"
      shot "$f-stopped"
    fi
  done
done
# Blocked, Listen started, then allowed without restarting the app (Nabarun's
# order on 22 Dec 2026).
adb shell pm revoke $PKG android.permission.POST_NOTIFICATIONS
if listen_and_leave "allowed-while-playing"; then
  adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
  sleep 2
  open_shade
  shot "allowed-while-playing"
  press "allowed while playing" Pause off \
    && press "allowed while playing" Stop off \
    && gone "allowed while playing"
fi
# Stop straight after starting, a few times: a leftover player once stayed.
for i in 1 2 3 4; do
  listen_and_leave "quick-stop-$i" || continue
  open_shade
  press "quick stop $i" Stop off && gone "quick stop $i"
done
adb shell cmd statusbar collapse
adb logcat -d > "$OUT/logcat.txt"
echo "--- phone log"
grep -iE "audio_?service|ForegroundService.*$PKG|media controls|FATAL" "$OUT/logcat.txt" | grep -v "AudioServiceStub" | tail -40
! grep -q "PLAYER FAIL" "$R"
