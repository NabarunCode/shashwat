#!/usr/bin/env bash
# Replays the review checks (view diff + purpose check) on the commits where
# Nabarun found a flaw by eye, and reports which finds they flag.
# A check that misses his past finds is not trusted (12 Dec 2026).
#
#   tools/review/replay_finds.sh            # all finds in past_finds.tsv
#   tools/review/replay_finds.sh 0d79f6a    # one commit only
#
# Needs Flutter on PATH and full git history (git fetch --unshallow).
set -uo pipefail
repo=$(git rev-parse --show-toplevel)
here="$repo/tools/review"
work=${REPLAY_DIR:-/tmp/replay}
mkdir -p "$work"
files="test/support/view_facts.dart test/support/view_diff.dart test/support/purpose_check.dart test/view_diff_test.dart test/control_purpose_test.dart"
harness_from=42bfb45   # first commit with test/support/ui_harness.dart (D27)

commits=$(grep -v "^#" "$here/past_finds.tsv" | cut -f2 | sort -u | tr "\n" " ")
[ $# -gt 0 ] && commits="$*"

for c in $commits; do
  out="$work/$c.txt"
  if [ ! -s "$out" ]; then
    wt="$work/wt-$c"
    rm -rf "$wt"; git -C "$repo" worktree prune
    git -C "$repo" worktree add --detach "$wt" "$c" >/dev/null 2>&1
    for f in $files; do mkdir -p "$wt/$(dirname "$f")"; cp "$repo/$f" "$wt/$f"; done
    [ -f "$wt/test/support/ui_harness.dart" ] ||
      git -C "$repo" show "$harness_from:test/support/ui_harness.dart" > "$wt/test/support/ui_harness.dart"
    ( cd "$wt" && flutter pub get >/dev/null 2>&1
      flutter test test/view_diff_test.dart test/control_purpose_test.dart -r expanded > "$out" 2>&1 )
    git -C "$repo" worktree remove --force "$wt" >/dev/null 2>&1
  fi
done

hit=0; total=0
printf '%-4s %-8s %-6s %s\n' id commit result find
while IFS=$'\t' read -r id c sig what; do
  case "$id" in \#*|'') continue;; esac
  echo " $commits " | grep -q " $c " || continue
  total=$((total+1))
  if grep -Eq -- "$sig" "$work/$c.txt"; then r=CAUGHT; hit=$((hit+1)); else r=missed; fi
  printf '%-4s %-8s %-6s %s\n' "$id" "$c" "$r" "$what"
done < "$here/past_finds.tsv"
echo "Hit rate: $hit of $total"
