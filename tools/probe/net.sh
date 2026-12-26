#!/usr/bin/env bash
# Code 50 on mobile data that drops out.
set -uo pipefail; OUT=build/emulator/$1; mkdir -p "$OUT"; . tools/probe/common.sh; root; quiet_phone
adb install -r build/new.apk > /dev/null; adb logcat -G 8M
U() { adb shell dumpsys package $PKG | grep -oE 'userId=[0-9]+|appId=[0-9]+' | head -1 | cut -d= -f2; }
dead() { adb shell iptables -I OUTPUT -m owner --uid-owner $(U) -p tcp --dport 443 -j DROP; adb shell ip6tables -I OUTPUT -m owner --uid-owner $(U) -p tcp --dport 443 -j DROP; }
alive() { adb shell iptables -F OUTPUT; adb shell ip6tables -F OUTPUT; }
adb shell svc wifi disable; adb shell svc data enable; sleep 15; say "network: $(adb shell dumpsys connectivity | grep -m1 'Active default network')"
for gap in 8 25 75; do
  adb shell pm clear $PKG > /dev/null; prefs en simple ""; adb logcat -c; launch 8
  tap Listen --exact; wait_sound on 40 && say "Listen gap $gap s: sounds $(verse)"
  sleep 4; dead; say "line dead"
  sleep $((gap + 40)); say "before it returns: $(verse) sounding $(sounding && echo yes || echo no)"; shot listen-dead-$gap
  alive; sleep 45; say "45 s after it returns: $(verse) sounding $(sounding && echo yes || echo no)"; shot listen-back-$gap
  plogt | grep -E "verse|waiting|page|sound|voice" | tail -30 | sed 's/^/PROBE   log /'
done
# Download all on mobile data; the line goes dead for 25 s, then comes back.
for how in dead off; do
  adb shell pm clear $PKG > /dev/null; prefs en simple ""; adb logcat -c; launch 8
  tap Settings; sleep 3; for _ in 1 2 3 4 5 6; do [ -n "$(xy 'Download all audio')" ] && break; adb shell input swipe 500 1500 500 800 400; sleep 1; done
  adb shell input swipe 500 1500 500 900 400; sleep 2; tap 'Download all audio'; sleep 1; shot dl-$how-start
  for _ in $(seq 100); do n=$(count); [ "$n" -ge 200 ] && break; sleep 0.3; done
  say "Download all, line $how at $n files"; [ $how = dead ] && dead || adb shell svc data disable
  sleep 12; shot dl-$how-12s; sleep 13; say "after 25 s: $(count) files; on screen: $(adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1; adb shell cat /sdcard/u.xml | grep -oE '(text|content-desc)="[^"]*(ownload|files)[^"]*"' | head -4 | tr '\n' ' ')"; shot dl-$how-25s
  [ $how = dead ] && alive || adb shell svc data enable; sleep 40; say "40 s after the line returns: $(count) files"; shot dl-$how-back
  adb shell cat $D/shared_prefs/FlutterSharedPreferences.xml | grep -E "mobile_data" | sed 's/^/PROBE   prefs /'
done
exit 0
