# Issues Nabarun found himself (8-11 Dec 2026). Each must be VERIFIED on main: fixed? which test proves it?

Code 3 / 1.0.0 phone test (D17): F1 Simple heading jumped between verses (must be two fixed lines);
F2 Sanskrit split mid-pada; F3 Listen claimed audio before it existed; F4 hi/bn silently showed English
(fallback must be labelled); F5 "Continue the reading" missing on some verses; F6 vague placeholder pictures.
Code 7 / 1.0.1 phone test (D21): F7 app did not reopen at the last verse; F8 no swipe in Simple;
F9 text size not shared across views / not shown on A+; F10 verse lists showed Sanskrit only;
F11 no favourites; F12 buttons of different shapes/sizes per view, Bengali labels clipped, "Shashw/at" title
wrapped, Simple Previous wrapped in Bengali, meaning hidden on small phone with big text.
9 Dec: F13 PR 17 shrank Simple header buttons 56 -> 48 dp as a side effect (locked 56 dp, D25/D27).
F14 ChatGPT (D29): grouped verses not one page in Full; "Read the full passage" showed only one verse on
Wisdom path; picture too tall at big text on short phones; 18.66 "do not grieve" wrong in hi/bn.
Code 21 (10 Dec): F15 Listen took 20-60 s (hidden 30 s timeout, never-cancelled prefetch, group waited for
every file); F16 Sanskrit or meaning sometimes silent; F17 no progress shown; F18 no tanpura;
F19 a third verse screen with a stray "Tt" icon (Simple > Chapters > Wisdom path > verse opened Full's page).
F20 Hindi audio 18 dB quieter (asset gate D38). F21 release notes missing from hand-offs (process).
Code 22 (11 Dec): F22 still three different verse screens (D46); F23 no Previous/Next on Full Today
(D46 decided: Today stays a dashboard, "Read the verse" opens the verse page: report as DECIDED, not fixed);
F24 Listen progress ring and its text same colour, no spacing; F25 settings survived uninstall+reinstall
(Android backup); F26 audio kept playing after leaving the app (PR 44: background play with Pause/Stop).
F27 every Listen tap waited on a network manifest fetch (review P0, PR 42).
