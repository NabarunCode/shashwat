## What changes

## Why
<!-- The decision (D-number in docs/DECISIONS.md) or Nabarun's ask. -->

## UI check (D27; fill in for any change to lib/ or assets/)
- [ ] I read the decisions this touches in `docs/DECISIONS.md`.
- [ ] No approved element got smaller, moved, changed colour or disappeared
      as a side effect (header buttons, main buttons, text sizes, tap targets,
      pictures, Sanskrit).
- [ ] `flutter test test/design_lock_test.dart` passes. If a locked value
      changes on purpose: Nabarun approved it, DECISIONS.md has the entry and
      the test has the new number.
- [ ] `flutter test --tags golden` passes. Screens whose pictures changed on
      purpose (each one looked at):
      <!-- e.g. simple-*-small: Next button 4 px taller (D28) -->
- [ ] The UI guard comment on this PR shows only the changes listed above.
      Nabarun adds `ui-approved` after looking; never add it yourself.

## Tests
