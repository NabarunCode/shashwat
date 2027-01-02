#!/usr/bin/env bash
# The home screen widget (D122) on a real Android system: draws every daily
# verse at several sizes (WidgetSweepTest.kt), then, on the release build,
# adds the widget from Settings like a reader, and checks the verse, the
# change at midnight, a tap, and a new language and theme.
# Usage: tools/widget_test.sh <name> <font-scale>
# Needs build/widget-debug.apk, build/widget-tests.apk, build/widget.apk.
# Findings: build/emulator/widget-<name>/widget.txt, "WIDGET ok ..." or
# "WIDGET FAIL ..."; any FAIL exits 1.
set -uo pipefail
PKG=in.shashwat.gita
OUT="build/emulator/widget-$1"
mkdir -p "$OUT"
R="$OUT/widget.txt"
: > "$R"
say() { echo "WIDGET $*" | tee -a "$R"; }
shot() { adb exec-out screencap -p > "$OUT/phone-$1.png"; }
dump() {
  adb shell rm -f /sdcard/ui.xml
  adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1
  adb shell cat /sdcard/ui.xml 2> /dev/null
}
# Centre of the thing named $1, trying for $2 seconds (default 30).
find_xy() {
  local xy end=$((SECONDS + ${2:-30}))
  while :; do
    xy=$(dump | python3 tools/emulator_find.py "$1")
    [ -n "$xy" ] && { echo "$xy"; return; }
    [ $SECONDS -ge $end ] && return 1
    sleep 1
  done
}
tap() {
  local xy
  xy=$(find_xy "$1" "${2:-30}") || { shot "no-${1// /-}"; say "FAIL no \"$1\" on screen"; return 1; }
  # shellcheck disable=SC2086
  adb shell input tap $xy
}
# sees <what> <words> [seconds]
sees() {
  if find_xy "$2" "${3:-30}" > /dev/null; then say "ok $1"; else
    shot "fail-${1// /-}"; say "FAIL $1: no \"$2\" on screen"; return 1
  fi
}
# The home screen page that holds the widget: the phone may have put it on
# the second page.
home() {
  adb shell input keyevent KEYCODE_HOME; sleep 2
  local s w h
  s=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); w=${s%x*}; h=${s#*x}
  for _ in 1 2; do
    [ -n "$(dump | python3 tools/emulator_find.py widget_title --id)" ] && return
    adb shell input swipe $((w * 9 / 10)) $((h * 2 / 5)) $((w / 10)) $((h * 2 / 5)) 200; sleep 2
  done
}
# The title the widget should show on the phone's date, in language $1.
title() {
  python3 - "$1" "$(adb shell date +%Y-%m-%d | tr -d '\r')" <<'PY'
import datetime as d, json, sys
w = json.load(open('assets/data/widget_daily.json'))
n = (d.date.fromisoformat(sys.argv[2]) - d.date.fromisoformat(w['start'])).days
print(w['items'][n % len(w['items'])][sys.argv[1]][0])
PY
}

adb root > /dev/null; sleep 3; adb wait-for-device
adb shell settings put system font_scale "$2"
adb shell settings put system screen_off_timeout 1800000
adb shell settings put global auto_time 0
# A slow test phone says "Pixel Launcher isn't responding" over everything.
adb shell settings put global hide_error_dialogs 1
adb logcat -c || true

# 1. Every daily verse, three languages, several sizes.
adb install -r build/widget-debug.apk > /dev/null && adb install -r build/widget-tests.apk > /dev/null \
  || say "FAIL could not install the tests"
adb shell am instrument -w -e class $PKG.WidgetSweepTest \
  $PKG.test/androidx.test.runner.AndroidJUnitRunner | tee "$OUT/sweep.txt"
adb logcat -d -s WIDGETSWEEP | grep -o 'WIDGETSWEEP.*' | while read -r l; do say "$l"; done
if grep -q '^OK (' "$OUT/sweep.txt"; then say "ok every daily verse fits"; else say "FAIL the sweep"; fi
mkdir -p "$OUT/screens"
adb pull /data/data/$PKG/files/widget "$OUT/sweep" > /dev/null 2>&1 && cp "$OUT"/sweep/*.png "$OUT/screens/"

# 2. The release build, as from Play, for a reader of 4.25 in Full view.
adb uninstall $PKG.test > /dev/null; adb uninstall $PKG > /dev/null
adb install build/widget.apk > /dev/null || { say "FAIL could not install the app"; exit 1; }
cat > /tmp/widget-prefs.xml <<XML
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <string name="flutter.mode">full</string>
    <string name="flutter.language">en</string>
    <string name="flutter.theme">dark</string>
    <string name="flutter.first_launch">2026-12-07</string>
    <string name="flutter.last_verse">4.25</string>
    <boolean name="flutter.swipe_hint_seen" value="true" />
    <boolean name="flutter.listen_on_reset" value="true" />
</map>
XML
owner=$(adb shell stat -c %u /data/data/$PKG | tr -d '\r')
adb push /tmp/widget-prefs.xml /data/local/tmp/p.xml > /dev/null
adb shell "mkdir -p /data/data/$PKG/shared_prefs && cp /data/local/tmp/p.xml /data/data/$PKG/shared_prefs/FlutterSharedPreferences.xml && chown -R $owner:$owner /data/data/$PKG/shared_prefs && restorecon -R /data/data/$PKG/shared_prefs"
adb shell wm dismiss-keyguard
adb shell am start -W -n $PKG/.MainActivity > /dev/null
tap Settings 60 && sleep 2
shot 1-settings
# The row is one thing for a screen reader; its button is at the right end,
# 52 dp in from the edge (20 dp margin, half of the 64 dp button).
if row=$(find_xy "Show it on your home screen" 20); then
  px=$(adb shell wm size | grep -oE '[0-9]+x' | tail -1); px=${px%x}
  dpi=$(adb shell wm density | grep -oE '[0-9]+' | tail -1)
  adb shell input tap $((px - 52 * dpi / 160)) "${row#* }"
  sleep 4; shot 2-add-box
  # The phone's own box: its button's words differ between versions.
  for b in "Add to home screen" "ADD AUTOMATICALLY" "Add automatically" "Add to Home"; do
    xy=$(find_xy "$b" 1) && break
  done
  # shellcheck disable=SC2086
  if [ -n "$xy" ]; then adb shell input tap $xy; else
    dump | grep -o 'text="[^"]*"' | sort -u | head -40; say "FAIL the phone's own box"
  fi
  sleep 4
fi
[ -n "${row:-}" ] || say "FAIL no row in Settings"
sees "Settings shows it was added" "Added" 20 || { shot 3-added; adb logcat -d | grep -iE "widget|FATAL|pin" | tail -30; exit 1; }
shot 3-added
home
shot 4-home
sees "the widget shows today's verse" "$(title en)"

# 3. A tap with the app running, then with the app gone.
# The app's own heading, which the widget does not say.
tap "$(title en)" && sees "a tap opens the verse, app running" "Today's verse" 40
shot 5-tapped
home; sleep 3
adb shell am kill $PKG; sleep 2
adb shell pidof $PKG > /dev/null && say "note: the app was still running"
tap "$(title en)" && sees "a tap opens the verse, app not running" "Today's verse" 60

# 4. Midnight, with the app gone. Nothing but the phone's clock moves it.
home
adb shell "date $(adb shell date +%m%d | tr -d '\r')2358$(adb shell date +%Y | tr -d '\r').30" > /dev/null
sleep 5; adb shell am kill $PKG
before=$(title en)
sees "the widget before midnight" "$before"
sleep 95
after=$(title en)
[ "$before" != "$after" ] || say "FAIL the phone's date did not change"
sees "the verse changed after midnight" "$after" 720
say "note: changed by $(adb shell date +%H:%M:%S | tr -d '\r')"
shot 6-next-day

# 5. A new language and theme chosen in the app.
adb shell am start -W -n $PKG/.MainActivity > /dev/null
tap Settings 60 && sleep 2 && tap "বাংলা" && sleep 2
home
sees "the widget follows the language" "$(title bn)"
shot 7-bengali
adb shell am start -W -n $PKG/.MainActivity > /dev/null; sleep 2
tap "হালকা" 20 && sleep 2
home; sleep 2; shot 8-bengali-light

# 6. After a restart and an update the widget is drawn again by the phone.
adb shell am broadcast -a android.intent.action.MY_PACKAGE_REPLACED -n $PKG/.DailyVerseWidget > /dev/null
sleep 3
sees "the widget after an update" "$(title bn)"
adb logcat -d | grep -E "DailyVerseWidget|FATAL|ANR in" | head -20 | tee "$OUT/errors.txt"
grep -qE "FATAL|ANR in $PKG|widget not drawn" "$OUT/errors.txt" && say "FAIL errors in the phone's log"
if grep -q FAIL "$R"; then exit 1; fi
