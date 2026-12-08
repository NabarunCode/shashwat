#!/usr/bin/env bash
# Runs inside the Android emulator job (.github/workflows/emulator-test.yml).
# Usage: tools/emulator_test.sh <device-name> <font-scale>
# Leaves everything for the run's artifact in build/emulator/<device-name>/.
set -uo pipefail
NAME="$1"
SCALE="${2:-1.0}"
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
  --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart 2>&1 | tee "$OUT/test-log.txt"
STATUS=${PIPESTATUS[0]}

# 2. Install the normal app, start it fresh like a new user, and capture the
#    whole phone screen (status bar, real font size) after a cold start.
flutter build apk --debug --no-pub > /dev/null
adb install -r build/app/outputs/flutter-apk/app-debug.apk > /dev/null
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
