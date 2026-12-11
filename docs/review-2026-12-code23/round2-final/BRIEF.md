# Final check before building code 23 (11 Dec 2026)

Repo /home/user/shashwat, checked out at origin/main (detached). Read the first brief
docs/review-2026-12-code23/BRIEF.md (product, rules, report format) and the first round's
CPM_DECISIONS.md and round1/<your area>.md. Since then PRs 40-44 merged: Chapters + Wisdom default (D45),
review fixes (41), Listen fixes (42), one verse screen (43, D46), background Listen with Pause/Stop and a
progress line (44). `git log --oneline -15` and `git diff 3706fa9~1 HEAD -- <paths>` show what changed.

## The owner's words (11 Dec)
"Did they come back with any menu issue, which I found out on my own multiple times? I asked you to fix it.
You said it's fixed. Then also, it was never fixed. ... involve all of your departmental heads to do a
thorough checkup so that we are not missing anything."

## Your three jobs, in this order
1. VERIFY every owner find assigned to you in round2-final/OWNER_FINDS.md: read the current code and say
   FIXED / NOT FIXED / PARTLY / DECIDED-OTHERWISE, the file:line that does it, and the test (file + test
   name) that proves it. If no test proves it, say "no test" and propose the test. Do not trust PR
   descriptions, changelogs or comments; read the code and the test body.
2. VERIFY the round-1 fix-list items in your area (CPM_DECISIONS.md items 1-17): fixed or not, with proof.
3. FIND anything new in your area, especially in PRs 40-44 code, walking every flow in Simple and Full,
   en/hi/bn, every way into a verse. Same hunt: hidden constants, races, silent failures, test-only behaviour.

Read-only, write only your report. You MAY run targeted flutter tests to check a claim:
`cd /home/user/shashwat && PATH=/opt/flutter/bin:$PATH flutter test <file> --plain-name '<name>'`
(do not run the whole suite, do not update goldens, do not edit files; git stays on detached main).

## Report: docs/review-2026-12-code23/round2-final/<area>.md
# <Area>, final check
## Owner finds: table | Find | Status | Where (file:line) | Proof (test file :: name, or "no test") |
## Round-1 items: table, same columns
## New findings (max 8, ranked): [ID] P0-P3, effort. file:line. Problem for the user. Fix.
Final message: the two tables' NOT FIXED / PARTLY / no-test rows, then the new findings. Keep about 80k tokens.
