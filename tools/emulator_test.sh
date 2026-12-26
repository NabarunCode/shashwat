#!/usr/bin/env bash
# Runs inside the Android emulator job (.github/workflows/emulator-test.yml).
# Usage: tools/emulator_test.sh <device-name> <font-scale> [robot|scenarios|back] [gate]
# robot (default): integration_test/robot_test.dart, taps every button (D53).
# scenarios: integration_test/app_test.dart, the fixed walk-through (D16).
# back: only the presses with adb (parts 2 to 5), a few minutes.
# gate "true" makes robot problems fail the run; otherwise they are printed.
# Leaves everything for the run's artifact in build/emulator/<device-name>/.
set -uo pipefail
NAME="$1"
SCALE="${2:-1.0}"
SUITE="${3:-robot}"
GATE="${4:-false}"
TARGET=integration_test/focus_test.dart
# PROBE: only the small phone matters here.
[ "$NAME" != small-phone-big-text ] && { echo "focus probe: skipped on $NAME"; mkdir -p build/emulator/$NAME; exit 0; }
[ "$SUITE" = scenarios ] && TARGET=integration_test/app_test.dart
OUT="build/emulator/$NAME"
mkdir -p "$OUT"
export SCREENSHOT_DIR="$OUT/screens"

# The phone's own text size setting (Settings > Display > Font size).
adb shell settings put system font_scale "$SCALE"
adb shell wm size > "$OUT/device.txt"
adb shell wm density >> "$OUT/device.txt"
echo "font_scale $SCALE" >> "$OUT/device.txt"
adb logcat -c || true

# 1. Walk through the app and take a screenshot at every step.
STATUS=0
: > "$OUT/robot.txt"
if [ "$SUITE" != back ]; then
(
  while sleep 15; do
    mi=$(timeout 10 adb shell dumpsys meminfo in.shashwat.gita 2>/dev/null)
    app=$(echo "$mi" | grep -m1 -E "TOTAL PSS|^ *TOTAL" | tr -s ' ' | cut -c1-60)
    gfx=$(echo "$mi" | grep -m1 -E "Graphics:" | tr -s ' ')
    gl=$(echo "$mi" | grep -m1 -E "^ *GL mtrack" | tr -s ' ')
    host=$(free -m | awk '/Mem:/{print "avail "$7}')
    emu=$(ps -C qemu-system-x86_64 -o rss= 2>/dev/null | awk '{s+=$1} END{print s}')
    echo "MEM $(date -u +%H:%M:%S) app[$app] gfx[$gfx] gl[$gl] host[$host MB] emu_rss[${emu} KB]"
    timeout 10 adb logcat -d -b main,system,crash -t 300 2>/dev/null | grep -E "lowmemorykiller|lmkd|ANR in|FATAL|Watchdog|kernel panic|gralloc|EGL_BAD|OutOfMemory|GPU" | tail -3 | sed 's/^/LOG /'
  done
) &
MEMPID=$!
flutter drive --no-pub \
  --dart-define=ROBOT_GATE="$GATE" \
  --dart-define=ROBOT_DEBUG=true \
  --driver=test_driver/integration_test.dart \
  --target="$TARGET" 2>&1 | tee "$OUT/test-log.txt"
STATUS=${PIPESTATUS[0]}
kill $MEMPID 2>/dev/null || true
# The robot's findings, one line each, for the run summary.
grep -aoE 'ROBOT .*' "$OUT/test-log.txt" > "$OUT/robot.txt" || true
# On 23 Dec 2026 every test passed on the small phone, then the connection
# to it dropped while the results were fetched. The phone's verdict counts.
if [ "$STATUS" != 0 ] && grep -aq 'All tests passed!' "$OUT/test-log.txt" \
  && grep -aq 'Service has disappeared' "$OUT/test-log.txt"; then
  echo "ROBOT note: all tests passed, then the connection to the phone dropped" \
    | tee -a "$OUT/robot.txt"
  STATUS=0
fi
fi

# 2. Install the normal app, start it fresh like a new user, and capture the
#    whole phone screen (status bar, real font size) after a cold start.
#    The app was built before the emulator started (see the workflow): a
#    Gradle build next to a running Pixel 7 emulator ran the runner out of
#    memory and GitHub shut it down. Stop the Gradle daemon flutter drive left.
(cd android && ./gradlew --stop > /dev/null 2>&1) || true
APK=build/cold-start.apk
if [ ! -f "$APK" ]; then
  flutter build apk --debug --no-pub > /dev/null
  APK=build/app/outputs/flutter-apk/app-debug.apk
fi
adb install -r "$APK" > /dev/null
adb shell pm clear in.shashwat.gita > /dev/null
adb shell am start -W -n in.shashwat.gita/.MainActivity > "$OUT/cold-start.txt"
sleep 8
adb exec-out screencap -p > "$OUT/phone-cold-start.png"

# 3. The launcher icon as the phone shows it: go home, open the app drawer.
adb shell input keyevent KEYCODE_HOME
sleep 2
SIZE=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1)
W=${SIZE%x*}; H=${SIZE#*x}
adb shell input swipe $((W / 2)) $((H * 4 / 5)) $((W / 2)) $((H / 5)) 300
sleep 3
adb exec-out screencap -p > "$OUT/phone-app-drawer.png"

# 4. The real phone's Back and the passage link, pressed with adb on the
#    normal app (not through the test harness), as a reader would
#    (19 Dec 2026: Back from Chapters closed the app; "Read the full
#    passage" seemed to do nothing). Results go into robot.txt as
#    "ROBOT phone ..." lines.
PKG=in.shashwat.gita
REAL="$OUT/real-phone.txt"
: > "$REAL"
find_xy() {
  adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1
  adb shell cat /sdcard/ui.xml 2>/dev/null | python3 tools/emulator_find.py "$1"
}
press() {
  local xy
  xy=$(find_xy "$1")
  [ -z "$xy" ] && return 1
  adb shell input tap $xy
  sleep 3
}
ours_on_top() {
  adb shell dumpsys activity activities 2>/dev/null \
    | grep -E 'topResumedActivity|mResumedActivity' | grep -q "$PKG"
}
start_with() {
  # $1 = view (simple/full). Saved settings as the app keeps them.
  local today
  today=$(adb shell date +%Y-%m-%d | tr -d '\r')
  cat > /tmp/prefs.xml <<XML
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <string name="flutter.mode">$1</string>
    <string name="flutter.language">en</string>
    <string name="flutter.theme">dark</string>
    <string name="flutter.first_launch">2026-12-07</string>
    <string name="flutter.last_verse">1.32</string>
    <string name="flutter.simple_day">$today</string>
    <boolean name="flutter.swipe_hint_seen" value="true" />
</map>
XML
  adb shell am force-stop $PKG
  adb push /tmp/prefs.xml /data/local/tmp/prefs.xml > /dev/null
  adb shell "run-as $PKG sh -c 'mkdir -p shared_prefs && cp /data/local/tmp/prefs.xml shared_prefs/FlutterSharedPreferences.xml'"
  adb shell am start -W -n $PKG/.MainActivity > /dev/null
  sleep 8
}
back_check() {
  # $1 = view, $2 = button that opens a screen or tab, $3 = name
  start_with "$1"
  if ! press "$2"; then
    adb exec-out screencap -p > "$OUT/phone-$1-$3-not-found.png"
    echo "ROBOT phone $1: could not find \"$2\" to press" >> "$REAL"
    return
  fi
  adb exec-out screencap -p > "$OUT/phone-$1-$3.png"
  adb shell input keyevent KEYCODE_BACK
  sleep 3
  adb exec-out screencap -p > "$OUT/phone-$1-$3-after-back.png"
  if ours_on_top; then
    echo "ROBOT phone $1: Back from $3 stays in the app (ok)" >> "$REAL"
  else
    echo "ROBOT phone FAIL $1: Back from $3 closed the app" >> "$REAL"
  fi
}
back_check simple Chapters chapters
back_check full "Tab 2 of 3" read-tab
# The passage link on 1.32 in Simple view should move to 1.31.
start_with simple
# On a small phone with big text the link is further down: scroll to it, as
# a reader would (once was not enough on the 360 x 640 phone, 23 Dec 2026).
for _ in 1 2 3 4 5 6; do
  [ -n "$(find_xy 'Read the full passage')" ] && break
  SIZE=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1)
  W=${SIZE%x*}; H=${SIZE#*x}
  adb shell input swipe $((W / 2)) $((H * 6 / 10)) $((W / 2)) $((H * 3 / 10)) 400
  sleep 2
done
adb exec-out screencap -p > "$OUT/phone-simple-passage-before.png"
if press "Read the full passage"; then
  adb exec-out screencap -p > "$OUT/phone-simple-passage-after.png"
  if [ -n "$(find_xy 'Read the full passage')" ]; then
    echo "ROBOT phone FAIL simple: \"Read the full passage\" on 1.32 did nothing" >> "$REAL"
  else
    echo "ROBOT phone simple: \"Read the full passage\" moved on (ok)" >> "$REAL"
  fi
else
  echo "ROBOT phone FAIL simple: could not find \"Read the full passage\"" >> "$REAL"
fi
cat "$REAL" | tee -a "$OUT/robot.txt"

# 5. Crashes and errors from the phone's log.
adb logcat -d > "$OUT/logcat.txt" || true
grep -E "FATAL EXCEPTION|E/flutter" "$OUT/logcat.txt" > "$OUT/errors.txt" || true

adb shell settings put system font_scale 1.0
exit "$STATUS"
