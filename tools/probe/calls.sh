#!/usr/bin/env bash
# Headset button soon after the start, and many calls, with times.
set -uo pipefail; OUT=build/emulator/$1; mkdir -p "$OUT"; . tools/probe/common.sh; root; quiet_phone
adb install -r build/new.apk > /dev/null; adb logcat -G 8M; sleep 40; prefs en simple ""; launch 10; tap Listen --exact; wait_sound on 60; sleep 20
bad=0
for i in $(seq 16); do
  prefs en simple ""; launch 5; adb logcat -c; adb shell input keyevent KEYCODE_HOME >/dev/null 2>&1; adb shell am start -n $PKG/.MainActivity > /dev/null; sleep 1
  tap Listen --exact; wait_sound on 40 || { say "round $i: no start"; continue; }
  sleep $(python3 -c "print([0,0.3,0.7,1.2,2,3][$i%6])"); adb shell input keyevent KEYCODE_HEADSETHOOK; sleep 3
  if sounding; then bad=$((bad+1)); say "headset round $i: STILL SOUNDING, app got pause: $(plog | grep -c 'player pause')"; plogt | tail -12 | sed 's/^/PROBE   log /'; adb logcat -d | grep -iE "MediaSession|MediaButton|KEYCODE_HEADSET" | tail -8 | cut -c1-240 | sed 's/^/PROBE   sys /'; else say "headset round $i: paused"; fi
done
say "headset: $bad of 16 not paused"
prefs en simple ""; launch 6; tap Listen --exact; wait_sound on 40; adb shell input keyevent KEYCODE_HOME; badc=0
for i in $(seq 12); do
  wait_sound on 20 || adb shell input keyevent KEYCODE_MEDIA_PLAY; sleep 4; adb logcat -c
  adb emu gsm call 5551234 > /dev/null; sleep 6; adb shell input keyevent KEYCODE_CALL; sleep 5; during=$(sounding && echo SOUND || echo silent)
  adb emu gsm cancel 5551234 > /dev/null; ok=no; for s in $(seq 60); do sounding && { ok=$s; break; }; sleep 0.5; done
  say "call $i: during $during, back after check $ok; $(plogt | grep -E 'phone|player' | tr '\n' ';')"; [ $ok = no ] && badc=$((badc+1)); [ $during = SOUND ] && badc=$((badc+1))
done
say "calls: $badc faults in 12"; exit 0
