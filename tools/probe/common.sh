# Throwaway probes for code 50 (branch only, never merged).
PKG=in.shashwat.gita
D=/data/data/$PKG
say() { echo "PROBE $(date -u +%H:%M:%S) $*"; }
root() { adb root > /dev/null 2>&1; sleep 3; adb wait-for-device; }
shot() { adb exec-out screencap -p > "$OUT/phone-$1.png"; }
xy() { # label [--exact]
  local r; for _ in 1 2 3; do adb shell rm -f /sdcard/ui.xml; adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1
    r=$(adb shell cat /sdcard/ui.xml 2>/dev/null | python3 tools/emulator_find.py "$@"); [ -n "$r" ] && break; sleep 1; done; echo "$r"; }
tap() { local r; r=$(xy "$@"); [ -z "$r" ] && { say "no '$1' on screen"; return 1; }; adb shell input tap $r; }
sounding() { local p; p=$(adb shell pidof $PKG | tr -d '\r'); [ -n "$p" ] && adb shell dumpsys audio | grep AudioPlaybackConfiguration | grep "/$p " | grep -q state:started; }
wait_sound() { local e=$((SECONDS + $2)); while [ $SECONDS -lt $e ]; do if sounding; then [ $1 = on ] && return 0; else [ $1 = off ] && return 0; fi; sleep 0.5; done; return 1; }
verse() { adb shell dumpsys media_session | grep -A20 "$PKG/media-session" | grep -oE 'description=[^,]*' | head -1; }
plog() { adb logcat -d | grep PLAYERLOG | sed 's/.*PLAYERLOG/PLAYERLOG/' ; }
plogt() { adb logcat -d | grep PLAYERLOG | awk '{print $2, substr($0, index($0,"PLAYERLOG")+10)}'; }
count() { adb shell "find $D/files/audio/v1 -name '*.opus' 2>/dev/null | wc -l" | tr -d '\r'; }
prefs() { # lang mode extra-xml
  local today o; today=$(adb shell date +%Y-%m-%d | tr -d '\r'); adb shell am force-stop $PKG
  cat > /tmp/p.xml <<X
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <string name="flutter.mode">$2</string>
    <string name="flutter.language">$1</string>
    <string name="flutter.first_launch">2026-12-07</string>
    <string name="flutter.last_verse">4.25</string>
    <string name="flutter.simple_day">$today</string>
    <boolean name="flutter.swipe_hint_seen" value="true" />
    <boolean name="flutter.listen_on_reset" value="true" />
    <boolean name="flutter.listen_continuously" value="true" />
    <boolean name="flutter.mobile_note_seen" value="true" />
$3
</map>
X
  o=$(adb shell stat -c %u $D | tr -d '\r'); adb push /tmp/p.xml /data/local/tmp/p.xml > /dev/null
  adb shell "mkdir -p $D/shared_prefs && cp /data/local/tmp/p.xml $D/shared_prefs/FlutterSharedPreferences.xml && chown -R $o:$o $D/shared_prefs && restorecon -R $D/shared_prefs"; }
launch() { adb shell am force-stop $PKG; adb shell input keyevent KEYCODE_WAKEUP; adb shell wm dismiss-keyguard; adb shell am start -W -n $PKG/.MainActivity > /dev/null; sleep ${1:-8}; }
quiet_phone() { adb shell settings put global hide_error_dialogs 1; adb shell settings put system screen_off_timeout 1800000; }
dl() { # label: Settings groups its rows into one node, so press just above that node's bottom edge
  local b; adb shell rm -f /sdcard/ui.xml; adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1
  b=$(adb shell cat /sdcard/ui.xml | tr '>' '\n' | grep "$1" | grep -oE 'bounds="[^"]*"' | tail -1 | grep -oE '[0-9]+' | tr '\n' ' '); set -- $b
  [ -z "${4:-}" ] && { say "download row not found"; return 1; }; say "download row in $b"; adb shell input tap 500 $(($4 - 90)); }
