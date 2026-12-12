#!/usr/bin/env bash
# Runs inside the Android emulator job (.github/workflows/emulator-test.yml).
# Usage: tools/emulator_test.sh <device-name> <font-scale> [robot|scenarios] [gate]
# robot (default): integration_test/robot_test.dart, taps every button (D53).
# scenarios: integration_test/app_test.dart, the fixed walk-through (D16).
# gate "true" makes robot problems fail the run; otherwise they are printed.
# Leaves everything for the run's artifact in build/emulator/<device-name>/.
set -uo pipefail
NAME="$1"
SCALE="${2:-1.0}"
SUITE="${3:-robot}"
GATE="${4:-false}"
TARGET=integration_test/robot_test.dart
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
flutter drive --no-pub \
  --dart-define=ROBOT_GATE="$GATE" \
  --driver=test_driver/integration_test.dart \
  --target="$TARGET" 2>&1 | tee "$OUT/test-log.txt"
STATUS=${PIPESTATUS[0]}
# The robot's findings, one line each, for the run summary.
grep -aoE 'ROBOT .*' "$OUT/test-log.txt" > "$OUT/robot.txt" || true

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

# 4. Crashes and errors from the phone's log.
adb logcat -d > "$OUT/logcat.txt" || true
grep -E "FATAL EXCEPTION|E/flutter" "$OUT/logcat.txt" > "$OUT/errors.txt" || true

adb shell settings put system font_scale 1.0
exit "$STATUS"
