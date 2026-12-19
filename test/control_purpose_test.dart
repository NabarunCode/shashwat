// Every control earns its place (12 Dec 2026). See support/purpose_check.dart
// for why: Nabarun found "Read the verse" (opened the verse already shown),
// the "Today" tag on the picture and the orange "Verse of the day" pill by
// eye. This walks every screen in Simple and Full view, en / hi / bn, normal
// phone and small phone at 1.75x, and fails on:
//   - a button that opens a page repeating what is already on screen,
//   - a pill that looks like a button and does nothing, teal text that does
//     nothing, or a tappable thing that looks like plain text,
//   - a tag on the picture, or the same short label twice on one screen.
// The allow-list is a design decision, like a locked size (D27): adding to
// it needs Nabarun's OK.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/l10n/app_localizations.dart';

import 'support/purpose_check.dart';
import 'support/ui_harness.dart';
import 'support/view_facts.dart';

typedef Go = Future<void> Function(WidgetTester t);

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first, warnIfMissed: false);
  await t.pumpAndSettle();
}

Future<void> _scrollTap(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
  await t.tap(f.first, warnIfMissed: false);
  await t.pumpAndSettle();
}

/// Taps a link at the end of the verse page (D73), scrolling down to it.
Future<void> _endTap(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(
    f,
    200,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first,
  );
  await _tap(t, f);
}

Finder _byName(String n) =>
    find.byWidgetPredicate((w) => w.runtimeType.toString() == n);

/// One step on with Next (some controls show only after moving on, like
/// the old "Today" button).
Future<void> _next(WidgetTester t) async {
  final words = <String>{
    for (final lang in ['en', 'hi', 'bn'])
      (lookupAppLocalizations(Locale(lang)) as dynamic).nextVerse as String,
  };
  // A text button before D73, an arrow with a tooltip since.
  final f = find.byWidgetPredicate(
    (w) =>
        (w is Text && words.contains(w.data)) ||
        (w is Tooltip && words.contains(w.message)),
  );
  await _tap(t, f.last);
}

Finder get _tab => find.byType(NavigationDestination);

final Map<String, Go> simpleScreens = {
  'home': (t) async {},
  'home after Next': _next,
  'chapters': (t) => _endTap(t, find.byKey(const ValueKey('simple-chapters'))),
  'chapter 2': (t) async {
    await _endTap(t, find.byKey(const ValueKey('simple-chapters')));
    await _scrollTap(t, find.byKey(const ValueKey('chapter-2')));
  },
  'verse from a list': (t) async {
    await _endTap(t, find.byKey(const ValueKey('simple-chapters')));
    await _scrollTap(t, find.byKey(const ValueKey('chapter-2')));
    await _tap(t, _byName('VerseListTile').at(1));
  },
  'settings': (t) => _tap(t, _byName('SettingsButton')),
};

final Map<String, Go> fullScreens = {
  'verse of the day': (t) async {},
  'verse of the day after Next': _next,
  'read': (t) => _tap(t, _tab.at(1)),
  'chapter 2': (t) async {
    await _tap(t, _tab.at(1));
    await _scrollTap(t, find.byKey(const ValueKey('chapter-2')));
  },
  'verse from a list': (t) async {
    await _tap(t, _tab.at(1));
    await _scrollTap(t, find.byKey(const ValueKey('chapter-2')));
    await _tap(t, _byName('VerseListTile').at(1));
  },
  'feelings': (t) => _tap(t, _tab.at(2)),
  'settings': (t) => _tap(t, _byName('SettingsButton')),
};

/// Reviewed exceptions: [pattern] on [screen] (null: any), and why.
class Ok {
  const Ok(this.pattern, this.why);
  final String pattern;
  final String why;
}

List<Ok> allowedFor(String lang) {
  String? passage;
  try {
    passage = RegExp.escape(
      (lookupAppLocalizations(Locale(lang)) as dynamic).readFullPassage(
        '@',
        '@',
      ) as String,
    ).replaceAll('@', '.+');
  } catch (_) {}
  final toSimple = RegExp.escape(
    lookupAppLocalizations(Locale(lang)).switchToSimple,
  );
  final toFull = RegExp.escape(
    lookupAppLocalizations(Locale(lang)).switchToFull,
  );
  return [
    Ok(
      '^"(\\[icon [0-9a-f]+\\] )?$toSimple" opens',
      'D71: the view link shows the same verse in Simple view on purpose, '
          'so the reader keeps their place',
    ),
    Ok(
      '^"(\\[icon [0-9a-f]+\\] )?$toFull" opens',
      'D78: Full view opens on the verse Simple showed, with the bar, on '
          'purpose (Nabarun, 19 Dec 2026)',
    ),
    if (passage != null)
      Ok(
        '^"$passage" opens',
        'D55: the passage is a wider view (more verses), not a repeat',
      ),
  ];
}

void main() {
  setUpAll(loadAppFonts);

  final cfgs = [
    ('normal phone', Phone.normal, false, 0),
    ('small phone 1.75x', Phone.small, true, 3),
  ];

  // Checks 2 and 3: what is on every screen.
  for (final (cname, phone, dark, step) in cfgs) {
    for (final lang in ['en', 'hi', 'bn']) {
      for (final mode in ['simple', 'full']) {
        final screens = mode == 'simple' ? simpleScreens : fullScreens;
        for (final sc in screens.entries) {
          testWidgets(
            '$mode ${sc.key}, $lang, $cname: labels earn their place',
            (t) async {
              await startApp(
                t,
                phone,
                readerPrefs(mode: mode, lang: lang, dark: dark, textStep: step),
              );
              await sc.value(t);
              final ok = allowedFor(lang);
              final bad = labelFindings(seeOnScreen(t))
                  .where((f) => !ok.any((a) => RegExp(a.pattern).hasMatch(f)))
                  .toList();
              expect(
                bad,
                isEmpty,
                reason: '$mode ${sc.key}, $lang, $cname:\n${bad.join('\n')}',
              );
            },
          );
        }
      }
    }
  }

  // Check 1: tap every button on the verse screens; none may open a page
  // that only repeats what was already shown. English, normal phone (the
  // pages are the same in every language).
  for (final mode in ['simple', 'full']) {
    final screens = mode == 'simple' ? simpleScreens : fullScreens;
    for (final name in [
      'home',
      'home after Next',
      'verse of the day',
      'verse of the day after Next',
      'verse from a list',
    ]) {
      final go = screens[name];
      if (go == null) continue;
      testWidgets('$mode $name: no button repeats what is on screen', (
        t,
      ) async {
        Future<void> open() async {
          await startApp(
            t,
            Phone.normal,
            readerPrefs(mode: mode, lang: 'en', dark: false),
          );
          await go(t);
        }

        await open();
        // Every control on the page, also the ones below the fold.
        final buttons = <Seen>[];
        for (final b in seeOnScreen(t).where((b) => b.tappable)) {
          if (!buttons.any((x) => x.key == b.key)) buttons.add(b);
        }
        expect(buttons, isNotEmpty);
        final ok = allowedFor('en');
        final bad = <String>[];
        final start = outcome(t);
        final outcomes = <String, String>{};
        for (final b in buttons) {
          final f = await repeatsShown(t, open, b);
          if (f != null && !ok.any((a) => RegExp(a.pattern).hasMatch(f))) {
            bad.add(f);
          }
          outcomes[b.label] = outcome(t);
        }
        // D52: on a Full page opened from a tab, that tab in the bar closes
        // the page, like Back. Approved by Nabarun (decision card, 11 Dec).
        bool barAndBack(String a, String b) =>
            a == '[icon e092]' || b == '[icon e092]';
        bad.addAll(sameAs(outcomes, start, barAndBack));
        expect(bad, isEmpty, reason: '$mode $name:\n${bad.join('\n')}');
      });
    }
  }
}
