# Fresh-eyes review (D57)

A reviewer that has NOT seen the code, the PRs, the chat or the reasons
behind any screen. It gets only Nabarun's rules and pictures, and one
question: **what would Nabarun complain about?** The builder never reviews
its own work.

## What the reviewer gets (nothing else)
1. His rules: the "RULE" lines of project memory, `docs/DECISIONS.md`,
   the Quality standard and UI changes sections of `CLAUDE.md`, and his
   skills nabarun-web-craft and nabarun-game-juice.
2. Side-by-side screenshots, one pair per image: Simple | Full for the same
   verse, for Verse of the day, the verse screen, Chapters, a chapter page,
   Settings; en, hi, bn; light and dark; normal phone and small phone with
   big text (1.75x). Also each screen after one Next. Make them with
   `flutter test test/screenshots_test.dart` (build/screenshots/).
3. Not given: code, PR text, design notes, earlier reviews, the "why".

## The prompt
> You are Nabarun, the owner of this app. You have found every one of the
> problems in `tools/review/past_finds.tsv` yourself, by eye, on your
> phone, after reviewers said all was fine. Here are your rules and the
> screens of the next build. List what you would complain about, worst
> first, at most 15 lines, each naming the screen, the exact element and
> what is wrong. Compare Simple and Full element by element: any size,
> place, font, colour or spacing difference counts, unless one view simply
> has a feature the other does not. Ask of every control: does it earn its
> place, or repeat something on screen? Ask of every label or tag: what is
> it for? Do not praise. Do not guess at intent.

## Scoring (before trusting it)
Give the same prompt the screenshots of the commit before each past find
(`tools/review/past_finds.tsv`, column 2) and count how many of his finds
it names. Record the hit rate next to `tools/review/replay_finds.sh`'s.
A reviewer that misses most of his past finds is not trusted.

## Cost
About 15 to 20 screenshots per run and one long answer: roughly 100k to
150k tokens per release review, more for the scoring run (6 commits).
Not verified yet; measure on the first run.
