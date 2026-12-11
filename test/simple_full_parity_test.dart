// Parity guard (D48, after code 25): Previous / Next and swipe must feel the
// same in Full view as in Simple view. Code 25 shipped a Full view step that
// rebuilt the whole app (2,019 widgets against Simple's 26) and a swipe that
// worked only on the card; Nabarun found both on his phone. These tests fail
// on either kind of miss, on every screen that steps through verses.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/state/app_state.dart';

import 'support/ui_harness.dart';

/// A screen that steps through verses, and how to read the verse it shows.
class _Screen {
  const _Screen(this.name, this.open, this.shown);
  final String name;
  final Future<AppState> Function(WidgetTester t) open;
  final String? Function(WidgetTester t, AppState s) shown;
}

String? _lastVerse(WidgetTester t, AppState s) => s.lastVerseId;

String? _daily(WidgetTester t, AppState s) =>
    (t.widget(find.byType(TodayVerseCard)) as TodayVerseCard).verse.id;

Future<AppState> _simple(WidgetTester t) => startApp(
  t,
  Phone.normal,
  readerPrefs(mode: 'simple', lang: 'en', dark: false),
);

Future<AppState> _fullDaily(WidgetTester t) => startApp(
  t,
  Phone.normal,
  readerPrefs(mode: 'full', lang: 'en', dark: false),
);

/// The verse screen (S9), opened from a chapter like a reader would.
Future<AppState> _fullVerse(WidgetTester t) async {
  final s = await startApp(
    t,
    Phone.normal,
    readerPrefs(mode: 'full', lang: 'en', dark: false),
  );
  final read = find.byType(FilledButton).first;
  await t.ensureVisible(read);
  await t.pumpAndSettle();
  await t.tap(read);
  await t.pumpAndSettle();
  return s;
}

final _screens = [
  _Screen('Simple home', _simple, _lastVerse),
  _Screen('Full Verse of the day', _fullDaily, _daily),
  _Screen('Full verse screen', _fullVerse, _lastVerse),
];

/// Widgets rebuilt from a tap on Next until everything settles.
Future<int> _rebuildsForNext(WidgetTester t) async {
  final next = find.text('Next').last;
  await t.ensureVisible(next);
  await t.pumpAndSettle();
  var n = 0;
  debugOnRebuildDirtyWidget = (_, _) => n++;
  try {
    await t.tap(next);
    await t.pumpAndSettle();
  } finally {
    debugOnRebuildDirtyWidget = null;
  }
  return n;
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a step in Full costs about what it costs in Simple', (t) async {
    final cost = <String, int>{};
    for (final sc in _screens) {
      await sc.open(t);
      await _rebuildsForNext(t); // warm up: pictures, fonts
      cost[sc.name] = await _rebuildsForNext(t);
    }
    final simple = cost['Simple home']!;
    for (final e in cost.entries) {
      expect(
        e.value,
        lessThanOrEqualTo(simple * 3 + 400),
        reason:
            'Next on ${e.key} rebuilt ${e.value} widgets; '
            'Simple home rebuilt $simple. All: $cost',
      );
    }
  });

  for (final sc in _screens) {
    group('${sc.name}: a swipe anywhere steps the verse', () {
      // Top, middle and bottom of the page, left and right of centre.
      for (final (fx, fy) in [(0.7, 0.3), (0.7, 0.5), (0.7, 0.7), (0.3, 0.5)]) {
        testWidgets('from ($fx, $fy)', (t) async {
          final s = await sc.open(t);
          final before = sc.shown(t, s);
          final size = t.view.physicalSize / t.view.devicePixelRatio;
          await t.flingFrom(
            Offset(size.width * fx, size.height * fy),
            const Offset(-220, 0),
            1200,
          );
          await t.pumpAndSettle();
          expect(
            sc.shown(t, s),
            isNot(before),
            reason: 'a swipe at ($fx, $fy) did not step on ${sc.name}',
          );
        });
      }
    });
  }
}
