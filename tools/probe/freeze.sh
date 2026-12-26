#!/usr/bin/env bash
# The long walk, with a watch on the emulator itself.
set -uo pipefail; OUT=build/emulator/$1; mkdir -p "$OUT"; . tools/probe/common.sh
adb shell settings put system font_scale 1.3; adb logcat -c
(adb logcat -b main,system,crash,kernel > "$OUT/log.txt" 2>/dev/null) & LP=$!
flutter drive --no-pub --dart-define=ROBOT_GATE=false --dart-define=ROBOT_DEBUG=true --driver=test_driver/integration_test.dart --target=integration_test/robot_test.dart > "$OUT/test-log.txt" 2>&1 & T=$!
Q=$(pgrep -f qemu-system | head -1); miss=0
while kill -0 $T 2>/dev/null; do sleep 10
  if timeout 15 adb shell echo ok 2>/dev/null | grep -q ok; then miss=0; else miss=$((miss+1)); say "phone does not answer ($miss)"; fi
  if [ $miss = 2 ]; then
    say "FROZEN; last taps:"; grep -a "ROBOT .* tap" "$OUT/test-log.txt" | tail -2 | cut -c1-200; tail -3 "$OUT/test-log.txt" | cut -c1-200
    say "emulator process: $(ps -o pid,stat,pcpu,rss,etime -p $Q | tail -1)"; say "console: $(timeout 10 adb emu avd status 2>&1 | head -2 | tr '\n' ' ')"
    top -H -b -n1 -p $Q | sed -n 7,22p; sudo dmesg | tail -8
    sudo timeout 90 gdb -p $Q -batch -ex "set pagination off" -ex "thread apply all bt 14" 2>/dev/null | grep -E "^Thread|^#" | cut -c1-170 > "$OUT/bt.txt"
    say "threads: $(grep -c ^Thread "$OUT/bt.txt")"; awk '/^Thread/{if(b!="")c[b]++;b="";n=0;next}{sub(/^#[0-9]+ +(0x[0-9a-f]+ in )?/,"");if(n++<10)b=b"\n    "$0}END{c[b]++;for(k in c)print c[k]" thread(s):"k}' "$OUT/bt.txt" | head -330
    echo "--- phone log"; tail -60 "$OUT/log.txt" | cut -c1-220
    kill $T; sleep 3; break
  fi
done
kill $LP 2>/dev/null; grep -aE "RESULT|problems" "$OUT/test-log.txt" | grep I/flutter | cut -c1-200; [ $miss = 2 ] && { say "RESULT frozen"; sudo kill -9 $Q; } || say "RESULT walked to the end, $(grep -ac 'I/flutter.*ROBOT .* tap' "$OUT/test-log.txt") taps"; exit 0
