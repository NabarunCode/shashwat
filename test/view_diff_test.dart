// View diff (12 Dec 2026): Simple and Full, element by element.
//
// Why: Nabarun found, by eye, one Simple / Full difference after another
// (24 vs 28 px title, header at another height, a box round the verse,
// 16 vs 22 px text, Listen above Previous / Next in one view only, tags on
// the picture, a Read button that repeated the verse). Each earlier test
// checked only the one thing he had found. This one reads every visible
// element on both views of the same verse and fails on ANY difference that
// is not in the short allow-list below. his rule (12 Dec): the views differ only in which
// features they show, never in size, place or legibility.
//
// Runs on: the daily verse (Simple home vs Full Verse of the day) and the
// verse screen (Simple home vs Full verse page), en / hi / bn, on a normal
// phone and on a small phone with big system text at 1.75x.
//
// Adding to the allow-list is a design decision: it needs Nabarun's OK
// and a DECISIONS.md entry, like a locked size (D27).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/l10n/app_localizations.dart';

import 'support/ui_harness.dart';
import 'support/view_diff.dart';
import 'support/view_facts.dart';

String _e(String s) => RegExp.escape(s);

/// An app string, or null if this build of the app does not have it (the
/// test also runs on old commits to check it against past finds).
String? _s(String Function(dynamic l) f, String lang) {
  try {
    return f(lookupAppLocalizations(Locale(lang)));
  } catch (_) {
    return null;
  }
}

/// Features one view has and the other does not, by design, in language
/// [lang]. Anything else that differs is a finding. Each line says why.
/// Adding a line is a design decision (Nabarun's OK, DECISIONS.md entry).
List<Allowed> allowedFor(String lang) {
  String? s(String Function(dynamic l) f) => _s(f, lang);
  // Box keys keep only their first 30 characters.
  String head(String v) => _e(v.length > 12 ? v.substring(0, 12) : v);
  String any(String? v) =>
      v == null ? r'\u0000' : _e(v).replaceAll('@', '[^"]+');
  final mode = s((l) => l.translationMode as String);
  final sanskrit = s((l) => l.modeSanskrit as String);
  final cont = s((l) => l.continueWhere as String);
  final week = s((l) => l.thisWeek as String);
  final verse = s((l) => l.verseLabel as String);
  final today = s((l) => l.todayLabel as String);
  final simpleWord = s((l) => l.welcomeSimpleTitle as String);
  final fullWord = s((l) => l.welcomeFullTitle as String);
  final roman = s((l) => l.showRoman as String);
  return [
    // Settings: the View choice shows which view is on (selection, not a
    // difference); the roman letters switch is Full only (D55 item 4).
    if (simpleWord != null && fullWord != null)
      Allowed(
        '^colour: text "(${_e(simpleWord)}|${_e(fullWord)})"',
        'the View choice marks the view in use',
        on: 'settings',
      ),
    if (roman != null)
      Allowed(
        '^only in Full: button "${head(roman)}',
        'D55: roman letters switch is Full only',
        on: 'settings',
      ),
    // Simple opens Chapters as a page (with Back); Full has it as a tab.
    Allowed(
      r'^only in Simple: button "\[icon e092\]"',
      'Simple opens Chapters as a page with Back; Full has a tab',
      on: 'chapters',
    ),
    // Full adds features round the same verse (D48, D51, D52).
    if (mode != null)
      Allowed(
        '^only in Full: text "${_e(mode)}"',
        'D51: translation switch (Full feature)',
      ),
    Allowed(r'^only in Full: icon "icon e683"', 'D51: translation switch icon'),
    if (sanskrit != null)
      Allowed(
        '^only in Full: box "box\\[${_e(sanskrit)} ',
        'D51: translation switch chips',
      ),
    if (cont != null)
      Allowed(
        '^only in Full: (box|button) "(box\\[)?\\[icon e0f4\\] ${head(cont)}',
        'D48: Continue where you left off',
      ),
    Allowed(
      '^only in Full: (box|button) "(box\\[)?${any(s((l) => l.chaptersDone('@', '@') as String)).replaceAll('[^"]+', r'\S+')}',
      'chapter wheel card (Full feature)',
    ),
    if (week != null)
      Allowed(
        '^only in Full: (box|button) "(box\\[)?${head(week)}',
        'weekly rhythm card (Full feature)',
      ),
    Allowed(r'^only in Full: box "box\[\[icon f4bc\]', 'D52: Full bar'),
    Allowed(
      r'^only in Simple: button "\[icon e385\]',
      'Simple reaches the chapters by a link; Full has the bar (D45, D52)',
    ),
    // D55 item 6 (approved 12 Dec): one view switch; Simple keeps "Full
    // view" beside Chapters, Full has a muted "Simple view" link under Listen.
    Allowed(
      r'^only in Simple: button "\[icon eeaf\]',
      'D55: Simple\'s "Full view" link',
    ),
    Allowed(
      r'^only in Full: button "\[icon ef51\]',
      'D55: Full\'s "Simple view" link',
    ),
    if (verse != null && today != null)
      Allowed(
        '^wording: "(${_e(verse)}|${_e(today)})" in Simple, "(${_e(verse)}|${_e(today)})" in Full',
        'the heading says whether it is today\'s verse (D48)',
      ),
    // A page opened from a list: Back and the passage title instead of the
    // app name and date; and it IS the passage, so no link to it.
    Allowed(
      r'^only in Simple: text ".*" @\d+,[1-7]?\d ',
      'a pushed page has Back and a title, not the app name and date',
      on: 'verse screen',
    ),
    Allowed(
      r'^only in Full: button "\[icon e092\]"',
      'Back on a pushed page',
      on: 'verse screen',
    ),
    // D73: a pushed page's heading names its chapter or list where Simple
    // says Verse or Today's verse; Back sits before the app name.
    if (verse != null && today != null)
      Allowed(
        '^wording: "(${_e(verse)}|${_e(today)})[^"]*" in Simple, "[^"]+" in Full',
        'D73: the heading names the chapter or list on a pushed page',
        on: 'verse screen',
      ),
    Allowed(
      '^(left edge|size|height on screen): text "${_e(s((l) => l.appName as String) ?? 'Shashwat')}"',
      'D73: Back sits before the app name on a pushed page (at big text the '
          'name shrinks a little to fit beside it)',
      on: 'verse screen',
    ),
    Allowed(
      '^only in Simple: button "${any(s((l) => l.readFullPassage('@', '@') as String))}"',
      'the Full verse page IS the passage',
      on: 'verse screen',
    ),
  ];
}

class _Cfg {
  const _Cfg(this.name, this.phone, this.dark, this.step);
  final String name;
  final Phone phone;
  final bool dark;
  final int step;
}

const _cfgs = [
  _Cfg('normal phone', Phone.normal, false, 0),
  _Cfg('small phone 1.75x', Phone.small, true, 3),
];

/// The verse Full's Verse of the day shows.
String dailyVerseId(WidgetTester t) {
  for (final e
      in find.byWidgetPredicate((w) => w.key is ValueKey<String>).evaluate()) {
    final k = (e.widget.key! as ValueKey<String>).value;
    final m = RegExp(r'^daily-(\d+\.\d+)$').firstMatch(k);
    if (m != null) return m.group(1)!;
  }
  // Older builds: the card widget holds the verse.
  final card = find.byWidgetPredicate(
    (w) => w.runtimeType.toString() == 'TodayVerseCard',
  );
  return ((t.widget(card.first) as dynamic).verse.id as String);
}

Future<List<Seen>> _simpleAt(
  WidgetTester t,
  _Cfg c,
  String lang,
  String id,
) async {
  await startApp(t, c.phone, {
    ...readerPrefs(mode: 'simple', lang: lang, dark: c.dark, textStep: c.step),
    'last_verse': id,
    'favourites': <String>[],
  });
  return seeOnScreen(t);
}

Future<(List<Seen>, String)> _fullDaily(
  WidgetTester t,
  _Cfg c,
  String lang,
) async {
  await startApp(t, c.phone, {
    ...readerPrefs(mode: 'full', lang: lang, dark: c.dark, textStep: c.step),
    'favourites': <String>[],
  });
  return (seeOnScreen(t), dailyVerseId(t));
}

/// The Full verse screen, opened from Verse of the day's passage link.
Future<(List<Seen>, String)> _fullVerse(
  WidgetTester t,
  _Cfg c,
  String lang,
) async {
  final s = await startApp(t, c.phone, {
    ...readerPrefs(mode: 'full', lang: lang, dark: c.dark, textStep: c.step),
    'favourites': <String>[],
  });
  var link = find.byKey(const ValueKey('daily-passage'));
  if (link.evaluate().isEmpty) {
    // Older builds worded the link a little differently: match its start.
    final words = _s(
      (l) => l.readFullPassage('@', '@') as String,
      lang,
    )!.split('@').first.replaceAll(RegExp(r'[(:]\s*$'), '').trim();
    link = find.textContaining(words);
  }
  await t.scrollUntilVisible(
    link.first,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await t.pumpAndSettle();
  await t.tap(link.first);
  await t.pumpAndSettle();
  return (seeOnScreen(t), s.lastVerseId!);
}

/// Differences on main when this test was added (12 Dec 2026), each
/// already found by Nabarun and being fixed (PR 63) or waiting for his
/// call. A ratchet: the test fails on any difference NOT in this file, so
/// nothing new can slip in; lines may only be removed. Rewrite it with
/// VIEW_DIFF_KNOWN=write only to drop fixed lines (the run refuses to add).
const _knownFile = 'test/view_diff_known.txt';

Set<String> _known() {
  final f = File(_knownFile);
  return f.existsSync()
      ? f.readAsLinesSync().where((l) => l.trim().isNotEmpty).toSet()
      : <String>{};
}

final _stillSeen = <String>{};

void _check(String test, List<String> bad) {
  final known = _known();
  final lines = [for (final b in bad) '$test\t$b'];
  _stillSeen.addAll(lines.where(known.contains));
  if (Platform.environment['VIEW_DIFF_KNOWN'] == 'list') {
    // For the first run only: print every line, to be reviewed by hand.
    for (final l in lines) {
      // ignore: avoid_print
      print('KNOWN $l');
    }
    return;
  }
  final fresh = lines.where((l) => !known.contains(l)).toList();
  expect(
    fresh,
    isEmpty,
    reason:
        '$test: ${fresh.length} difference(s) between Simple and Full that '
        'nobody approved (his rule, 12 Dec: views differ only in which features they '
        'show):\n${fresh.map((l) => l.split('\t').last).join('\n')}',
  );
}

Finder _byName(String n) =>
    find.byWidgetPredicate((w) => w.runtimeType.toString() == n);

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

/// Screens both views have, reached the way a reader would in each view.
final Map<
  String,
  (Future<void> Function(WidgetTester), Future<void> Function(WidgetTester))
>
_shared = {
  'chapters': (
    (t) => _endTap(t, find.byKey(const ValueKey('simple-chapters'))),
    (t) => _tap(t, find.byType(NavigationDestination).at(1)),
  ),
  'chapter 2': (
    (t) async {
      await _endTap(t, find.byKey(const ValueKey('simple-chapters')));
      await _scrollTap(t, find.byKey(const ValueKey('chapter-2')));
    },
    (t) async {
      await _tap(t, find.byType(NavigationDestination).at(1));
      await _scrollTap(t, find.byKey(const ValueKey('chapter-2')));
    },
  ),
  'settings': (
    (t) => _tap(t, _byName('SettingsButton')),
    (t) => _tap(t, _byName('SettingsButton')),
  ),
};

void main() {
  setUpAll(loadAppFonts);
  tearDownAll(() {
    if (Platform.environment['VIEW_DIFF_KNOWN'] != 'write') return;
    // Only ever removes lines: the fixed ones.
    final keep = _known().where(_stillSeen.contains).toList()..sort();
    File(_knownFile).writeAsStringSync('${keep.join('\n')}\n');
  });

  for (final c in _cfgs) {
    for (final lang in ['en', 'hi', 'bn']) {
      testWidgets('${c.name}, $lang: Verse of the day matches Simple', (
        t,
      ) async {
        final (full, id) = await _fullDaily(t, c, lang);
        final simple = await _simpleAt(t, c, lang, id);
        final bad = notAllowed(
          diffViews('Simple', simple, 'Full', full),
          allowedFor(lang),
          'daily',
        );
        _check('daily, ${c.name}, $lang', bad);
      });

      for (final sh in _shared.entries) {
        testWidgets('${c.name}, $lang: ${sh.key} match in both views', (
          t,
        ) async {
          final (goSimple, goFull) = sh.value;
          await startApp(
            t,
            c.phone,
            readerPrefs(
              mode: 'simple',
              lang: lang,
              dark: c.dark,
              textStep: c.step,
            ),
          );
          await goSimple(t);
          final simple = seeOnScreen(t);
          await startApp(
            t,
            c.phone,
            readerPrefs(
              mode: 'full',
              lang: lang,
              dark: c.dark,
              textStep: c.step,
            ),
          );
          await goFull(t);
          final full = seeOnScreen(t);
          final bad = notAllowed(
            diffViews('Simple', simple, 'Full', full),
            allowedFor(lang),
            sh.key,
          );
          _check('${sh.key}, ${c.name}, $lang', bad);
        });
      }

      testWidgets('${c.name}, $lang: Full verse screen matches Simple', (
        t,
      ) async {
        final (full, id) = await _fullVerse(t, c, lang);
        final simple = await _simpleAt(t, c, lang, id);
        final bad = notAllowed(
          diffViews('Simple', simple, 'Full', full),
          allowedFor(lang),
          'verse screen',
        );
        _check('verse screen, ${c.name}, $lang', bad);
      });
    }
  }
}
