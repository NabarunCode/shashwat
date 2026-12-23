#!/usr/bin/env bash
# Docs freshness check (D49). Run on a pull request:
#   tools/docs/check_docs_fresh.sh <base-sha>
# 1. A PR that changes lib/ must also change docs/STATUS.md, and the
#    manual (docs/GUIDE.md or docs/guide/, D94).
# 2. A PR whose added lines (outside docs/) mention a decision number above
#    the highest one in the base docs/DECISIONS.md must add that "### D<n>."
#    entry to docs/DECISIONS.md.
set -euo pipefail
base=$(git merge-base "$1" HEAD)
changed=$(git diff --name-only "$base" HEAD)
fail=0

if echo "$changed" | grep -q '^lib/'; then
  if ! echo "$changed" | grep -qx 'docs/STATUS.md'; then
    echo "::error file=docs/STATUS.md::This PR changes lib/ but not docs/STATUS.md. Say what this PR moves forward (Done or In progress)."
    fail=1
  fi
  if ! echo "$changed" | grep -qE '^docs/(GUIDE\.md|guide/)'; then
    echo "::error file=docs/GUIDE.md::This PR changes lib/ but not the manual. Update the lesson in docs/guide/ that describes what changed (D94)."
    fail=1
  fi
fi

max=$(git show "$base:docs/DECISIONS.md" | grep -oE '^### D[0-9]+\.' | grep -oE '[0-9]+' | sort -n | tail -1)
new=$(git diff "$base" HEAD -- . ':(exclude)docs/**' \
  | grep -E '^\+[^+]' | grep -oE '\bD[0-9]+\b' | grep -oE '[0-9]+' | sort -nu \
  | awk -v m="$max" '$1 > m' || true)
# (|| true: a diff that adds no D-number makes grep exit 1, which pipefail
# and set -e turned into a failed check.)
for n in $new; do
  if ! grep -qE "^### D$n\." docs/DECISIONS.md; then
    echo "::error file=docs/DECISIONS.md::The code mentions D$n but docs/DECISIONS.md has no '### D$n.' entry. Log the decision (check open PRs for the next free number)."
    fail=1
  fi
done

[ "$fail" = 0 ] && echo "Docs are current: STATUS.md touched where needed, decisions up to D${max}${new:+ plus $new} logged."
exit "$fail"
