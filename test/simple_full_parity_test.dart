// Parity guard (D48, after code 25): Previous / Next and swipe must feel the
// same in Full view as in Simple view. Code 25 shipped a Full view step that
// rebuilt the whole app (2,019 widgets against Simple's 26) and a swipe that
// worked only on the card; Nabarun found both on his phone. These tests fail
// on either kind of miss, on every screen that steps through verses.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/widgets/listen_button.dart';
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
  final read = find.byKey(const ValueKey('daily-passage'));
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

/// Where Previous, Next and Listen sit, as a layout a person would see:
/// Previous and Next side by side, Next the filled one, Listen right under
/// them, all pinned (outside the scroll) at the bottom.
class _Controls {
  _Controls(WidgetTester t) {
    final buttons = find.byType(BigButton);
    final listenF = find.byType(ListenButton).last;
    prev = t.getRect(buttons.at(buttons.evaluate().length - 2));
    next = t.getRect(buttons.last);
    listen = t.getRect(listenF);
    nextFilled = t.widget<BigButton>(buttons.last).primary;
    pinned = find
        .ancestor(of: listenF, matching: find.byType(Scrollable))
        .evaluate()
        .isEmpty;
  }
  late final Rect prev, next, listen;
  late final bool nextFilled, pinned;

  void expectLike(_Controls ref, String where) {
    expect(pinned, ref.pinned, reason: '$where: pinned like Simple');
    expect(nextFilled, ref.nextFilled, reason: '$where: Next filled');
    expect(
      prev.center.dy,
      closeTo(next.center.dy, 1),
      reason: '$where: Previous and Next on one row',
    );
    expect(prev.left, lessThan(next.left), reason: '$where: Previous left');
    expect(
      listen.top,
      greaterThan(next.bottom),
      reason: '$where: Listen under Previous and Next',
    );
    expect(prev.height, closeTo(ref.prev.height, 1), reason: '$where: sizes');
    expect(
      listen.height,
      closeTo(ref.listen.height, 1),
      reason: '$where: Listen size',
    );
  }
}

void main() {
  setUpAll(loadAppFonts);

  // D55 (12 Dec 2026): Full's Verse of the day had Listen in the card and
  // Previous / Next under it in the scroll, unlike Simple. Nabarun found it.
  // Every verse screen must place its controls the way Simple home does.
  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('$lang: verse controls sit the same in every view (D55)', (
      t,
    ) async {
      await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'simple', lang: lang, dark: false),
      );
      final ref = _Controls(t);
      expect(ref.pinned, isTrue);
      expect(ref.nextFilled, isTrue);

      await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'full', lang: lang, dark: false),
      );
      _Controls(t).expectLike(ref, 'Full Verse of the day');

      final link = find.byKey(const ValueKey('daily-passage'));
      await t.ensureVisible(link);
      await t.pumpAndSettle();
      await t.tap(link);
      await t.pumpAndSettle();
      expect(find.byType(VerseScreen), findsOneWidget);
      _Controls(t).expectLike(ref, 'Full verse screen');
    });
  }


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
