#!/usr/bin/env bash
# From code 48 to 50 on one phone.
set -uo pipefail; OUT=build/emulator/$1; mkdir -p "$OUT"; . tools/probe/common.sh; root; quiet_phone
pull() { rm -rf /tmp/v1; adb pull $D/files/audio/v1 /tmp/v1 > /dev/null 2>&1; python3 -I tools/probe/verify.py /tmp/v1 "$1"; }
adb install -r build/old.apk > /dev/null; adb logcat -G 8M
L=VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu
prefs bn simple "    <string name=\"flutter.favourites\">$L![&quot;2.47&quot;,&quot;12.13&quot;,&quot;18.66&quot;]</string>
    <string name=\"flutter.read_verses\">$L![&quot;2.47&quot;,&quot;4.24&quot;]</string>
    <string name=\"flutter.active_days\">$L![&quot;2026-12-20&quot;,&quot;2026-12-24&quot;]</string>
    <long name=\"flutter.text_step\" value=\"1\" />
    <string name=\"flutter.theme\">dark</string>
    <boolean name=\"flutter.reminder_on\" value=\"true\" />
    <long name=\"flutter.reminder_minutes\" value=\"420\" />"
launch 10; say "old version: $(adb shell dumpsys package $PKG | grep -m1 versionName)"
tap শুনুন --exact; wait_sound on 60 && say "48: Listen sounds, $(verse)"
for _ in $(seq 40); do n=$(count); [ "$n" -ge 80 ] && break; sleep 2; done; say "48: chapter saved, $n files"
adb shell input keyevent KEYCODE_MEDIA_PAUSE; sleep 2; shot 48-listen
# Download all, killed part-way.
tap সেটিংস; sleep 3; for _ in 1 2 3 4 5 6; do [ -n "$(xy 'সব অডিও ডাউনলোড')" ] && break; adb shell input swipe 500 1500 500 800 400; sleep 1; done; adb shell input swipe 500 1500 500 900 400; sleep 2
dl 'সব অডিও ডাউনলোড'; sleep 0.5; shot 48-settings
for _ in $(seq 200); do n=$(count); [ "$n" -ge 450 ] && break; sleep 0.3; done; adb shell am force-stop $PKG; say "48: closed by force with $n files, download half done"
pull 48-half; adb shell cat $D/shared_prefs/FlutterSharedPreferences.xml | sort > "$OUT/prefs48.txt"
adb shell svc wifi disable; adb shell svc data disable; sleep 5
adb install -r build/new.apk; say "new version: $(adb shell dumpsys package $PKG | grep -m1 versionName)"
adb logcat -c; launch 10; shot 50-offline-open; pull 50-offline-before-listen
tap শুনুন --exact; wait_sound on 40 && say "50 offline: Listen sounds, $(verse)" || say "FAIL 50 offline: no sound"
sleep 20; say "50 offline: later $(verse), sounding $(sounding && echo yes || echo no)"; shot 50-offline-listen
plogt | grep -vE "^$" | tail -60 | sed 's/^/PROBE   log /'
adb shell am force-stop $PKG; adb shell cat $D/shared_prefs/FlutterSharedPreferences.xml | sort > "$OUT/prefs50.txt"; diff "$OUT/prefs48.txt" "$OUT/prefs50.txt" | sed 's/^/PROBE   prefs /'
# Mobile data only: nothing replaced by itself, a tapped verse is.
adb shell svc data enable; sleep 15; launch 25; pull 50-mobile-open
tap শুনুন --exact; wait_sound on 40; sleep 15; pull 50-mobile-listen; adb shell input keyevent KEYCODE_MEDIA_PAUSE; sleep 1
adb shell svc wifi enable; sleep 20; launch 10; for _ in $(seq 12); do sleep 5; done; pull 50-wifi-replaced
tap সেটিংস; sleep 3; for _ in 1 2 3 4 5 6; do [ -n "$(xy 'সব অডিও ডাউনলোড')" ] && break; adb shell input swipe 500 1500 500 800 400; sleep 1; done; adb shell input swipe 500 1500 500 900 400; sleep 2
dl 'সব অডিও ডাউনলোড'; sleep 2; shot 50-all-start; for _ in $(seq 60); do n=$(count); [ "$n" -ge 1403 ] && break; sleep 3; done; sleep 6; shot 50-all; pull 50-all
adb shell svc wifi disable; adb shell svc data disable; sleep 4; launch 10; tap শুনুন --exact; wait_sound on 30 && say "50 all saved, offline: sounds" || say "FAIL 50 all saved, offline: silent"; shot 50-all-offline
adb logcat -d | grep -E "FATAL|E/flutter|E flutter" | head -5 | sed 's/^/PROBE   error /'
exit 0
