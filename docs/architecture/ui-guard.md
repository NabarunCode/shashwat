# UI guard

How an approved design is kept from changing by accident. Decision: D27.
It was added after a change to round the header buttons also shrank Simple
view's buttons from 56 to 48 dp, and Nabarun had to catch it himself.

## Two checks on every app pull request

```
pull request
   │
   ├─ 1. Design lock   test/design_lock_test.dart
   │      approved numbers typed in by hand, each with its decision:
   │      header buttons 56 dp circles (D25), tap targets ≥ 48 dp and
   │      text ≥ 14 dp (D23), Simple reading text 19 to 24 dp (D21),
   │      text steps 1x to 1.75x (D21), one saffron main button (D23),
   │      three-tab bottom bar (D23), picture heights, AA contrast,
   │      Sanskrit always shown (D18)
   │      → fails if app code changes any of them
   │
   └─ 2. Golden screenshots   test/goldens_test.dart, test/goldens/*.png
          88 approved pictures: Simple, Full and the verse screen in
          English, Hindi and Bengali, dark and light, phones from 320 dp
          to 448 dp, 7 and 10 inch tablets, big system text, 1.75x text,
          Read, Feelings, Settings, Welcome, first-use tips
          → any pixel change fails until the new picture is committed
                 │
                 ▼
   ui-guard.yml posts a comment on the PR with before and after pictures
   of every changed screen, so the change can be seen without running
   anything
                 │
                 ▼
   Nabarun says OK in chat (2 or 3 clear pairs) ── then merge
```

## Rules (also in CLAUDE.md, for every AI on the repo)

- Read the decisions a change touches, and the locked numbers, before
  changing UI.
- Run both checks locally before pushing. Look at every changed golden
  yourself; only intended changes are re-approved with `--update-goldens`,
  and the PR says which screens changed and why.
- A locked value changes only with Nabarun's OK, a new DECISIONS.md entry
  and the new number in the design lock, all in the same PR.
- Never merge with the guard red. Approval is his chat OK; there is no
  label to click any more (D37 removed label-triggered runs).

## Known exceptions

When the guard was added it found 40 older breaks (for example 12 dp labels
on the translation chips). They are listed in the design lock test. The
list can only shrink: a new break fails, and a fixed one must be removed
from the list.

## Why it is built this way

- **Numbers, not pictures alone.** Goldens catch that something moved; the
  design lock says which approved rule broke and why it matters.
- **Sizes are minimums in dp.** 56 dp is about 9 mm on any phone. Bigger is
  fine (tablets, big system text); smaller fails.
- **Tablets.** The app is laid out at most 600 dp wide and centred, so lines
  stay readable; phones are all narrower and unaffected.
- **Cost.** The guard runs once per PR push and cancels older runs (D37).
