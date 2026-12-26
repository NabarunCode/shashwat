#!/usr/bin/env bash
# A 10 inch tablet: turned while Listen plays, big text, Back.
set -uo pipefail; OUT=build/emulator/$1; mkdir -p "$OUT"; . tools/probe/common.sh; root; quiet_phone
adb install -r build/new.apk > /dev/null; adb logcat -G 8M; adb shell settings put system accelerometer_rotation 0; say "$(adb shell wm size) $(adb shell wm density)"; sleep 30
for c in "en Listen simple 0 1.0" "hi सुनें full 3 1.3" "bn শুনুন simple 3 1.3" "bn শুনুন full 0 2.0" "en Listen full 3 2.0"; do set -- $c; n=$1-$3-$4-$5
  adb shell settings put system font_scale $5; adb shell settings put system user_rotation 0
  prefs $1 $3 "    <long name=\"flutter.text_step\" value=\"$4\" />"; launch 9; tap $2 --exact || { shot $n-nolisten; continue; }
  wait_sound on 60 || say "$n: Listen silent"; p=$(adb shell pidof $PKG)
  for r in 1 0 1 2 3 0 1; do adb shell settings put system user_rotation $r; sleep 4
    say "$n turned to $r: $(verse) sounding $(sounding && echo yes || echo NO) same app $([ "$(adb shell pidof $PKG)" = "$p" ] && echo yes || echo NO)"; shot $n-r$r; done
  adb shell am force-stop $PKG; launch 7
  for tab in "Read Tab" "Feelings Tab"; do [ $1$3 = enfull ] && { tap "$tab"; sleep 2; shot $n-${tab%% *}-sideways; }; done
  adb shell input keyevent KEYCODE_BACK; sleep 2; shot $n-back
done
adb shell settings put system font_scale 1.0; adb logcat -d | grep -E "FATAL|E flutter|overflowed" | head -10 | sed 's/^/PROBE   error /'; exit 0
