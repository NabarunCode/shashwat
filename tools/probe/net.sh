#!/usr/bin/env bash
# PR 127: Download all, 25 s without a connection, must go on to the end.
set -uo pipefail; OUT=build/emulator/$1; mkdir -p "$OUT"; . tools/probe/common.sh; root; quiet_phone
adb install -r build/new.apk > /dev/null; adb logcat -G 8M
U() { adb shell dumpsys package $PKG | grep -oE 'userId=[0-9]+|appId=[0-9]+' | head -1 | cut -d= -f2; }
rule() { for t in iptables ip6tables; do adb shell $t $1 OUTPUT -m owner --uid-owner $(U) -p tcp --dport 443 -j DROP; done; }
state() { adb shell "cat /proc/\$(pidof $PKG)/stat 2>/dev/null | cut -d' ' -f3; dumpsys activity processes $PKG | grep -oE 'isFrozen=[a-z]+|curProcState=[0-9]+' | sort -u" | tr '\r\n' '  '; }
word() { adb shell uiautomator dump /sdcard/u.xml > /dev/null 2>&1; adb shell cat /sdcard/u.xml | grep -oE '(text|content-desc)="[^"]*(ownload|aiting|All audio)[^"]*"' | head -3 | tr '\n' ' '; }
case $1 in
  *-1) net=mobile; where=open;;
  *-2) net=mobile; where=background;;
  *) net=wifi; where=background;;
esac
[ $net = mobile ] && { adb shell svc wifi disable; adb shell svc data enable; } || { adb shell svc wifi enable; adb shell svc data disable; }
sleep 15
say "CASE $net, app $where; app $(adb shell dumpsys package $PKG | grep -m1 versionName | tr -d ' ')"
for how in dead off; do
  adb shell pm clear $PKG > /dev/null; prefs en simple ""; adb logcat -c; launch 8
  tap Settings; sleep 3; for _ in 1 2 3 4 5 6; do [ -n "$(xy 'Download all audio')" ] && break; adb shell input swipe 500 1500 500 800 400; sleep 1; done
  adb shell input swipe 500 1500 500 1100 400; sleep 2; tap 'Download all audio'
  for _ in $(seq 200); do n=$(count); [ "$n" -ge 150 ] && break; sleep 0.2; done
  [ $where = background ] && adb shell input keyevent KEYCODE_HOME
  if [ $how = dead ]; then rule -I; elif [ $net = mobile ]; then adb shell svc data disable; else adb shell svc wifi disable; fi
  say "$how: line lost at $(count) files"
  sleep 24; say "$how: after 25 s $(count) files; $(state)"
  [ $where = open ] && { say "$how: screen $(word)"; shot $how-waiting; }
  if [ $how = dead ]; then rule -D; elif [ $net = mobile ]; then adb shell svc data enable; else adb shell svc wifi enable; fi
  back=$SECONDS; say "$how: line back at $(count) files"
  for i in $(seq 60); do sleep 3; n=$(count); [ "$n" -ge 1402 ] && break; [ $((i % 7)) = 0 ] && say "$how: $((SECONDS - back)) s after: $n files; $(state)"; done
  say "$how: RESULT $n files, $((SECONDS - back)) s after the line came back, nothing tapped"
  if [ $where = background ]; then
    adb shell am start -n $PKG/.MainActivity > /dev/null; o=$SECONDS
    for _ in $(seq 40); do [ "$n" -ge 1402 ] && break; sleep 3; n=$(count); done; say "$how: app opened again: $n files after $((SECONDS - o)) s"
  fi
  sleep 3; say "$how: screen $(word)"; shot $how-end
  plogt | grep -E "pack|failed" | tail -14 | sed 's/^/PROBE   log /'
done
exit 0
