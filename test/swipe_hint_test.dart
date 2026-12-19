// One-time swipe hint (D30): shows once on the verse screen in both views,
// peeks toward the next verse, never covers Listen, Previous or Next, and
// goes for good on a swipe, a button or a tap.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/widgets/swipe_hint.dart';

import 'support/ui_harness.dart';

final _hint = find.byKey(const ValueKey('swipe-hint'));

Map<String, Object> _fresh(String mode, String lang) => {
  ...readerPrefs(mode: mode, lang: lang, dark: true),
  'swipe_hint_seen': false,
};

Future<void> _openVerse(WidgetTester t) async {
  final open = find.byKey(const ValueKey('daily-passage'));
  await t.ensureVisible(open);
  await t.pumpAndSettle();
  await t.tap(open);
  await t.pumpAndSettle();
}

/// The bottom buttons the hint must never cover.
Finder _buttons(String mode) => mode == 'simple'
    ? find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.button == true,
      )
    : find.byType(IconButton);

void main() {
  setUpAll(loadAppFonts);

  for (final mode in ['simple', 'full']) {
    for (final lang in ['en', 'hi', 'bn']) {
      testWidgets('$mode $lang: shows once, above the buttons', (t) async {
        await startApp(t, Phone.small, _fresh(mode, lang));
        if (mode == 'full') await _openVerse(t);
        expect(_hint, findsOneWidget);
        final hint = t.getRect(_hint);
        // Every button below the pager stays fully clear of the hint.
        final pager = t.getRect(find.byType(SwipeHint));
        expect(hint.bottom, lessThanOrEqualTo(pager.bottom));
        for (final b in _buttons(mode).evaluate()) {
          final r = t.getRect(find.byWidget(b.widget));
          if (r.top >= pager.bottom) {
            expect(r.overlaps(hint), isFalse);
          }
        }
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('$mode: a swipe hides it for good', (t) async {
      final state = await startApp(t, Phone.normal, _fresh(mode, 'en'));
      if (mode == 'full') await _openVerse(t);
      await t.fling(find.byType(PageView), const Offset(-300, 0), 1500);
      await t.pumpAndSettle();
      expect(_hint, findsNothing);
      expect(state.swipeHintSeen, isTrue);
    });

    testWidgets('$mode: a tap hides it for good', (t) async {
      final state = await startApp(t, Phone.normal, _fresh(mode, 'en'));
      if (mode == 'full') await _openVerse(t);
      await t.tap(_hint);
      await t.pumpAndSettle();
      expect(_hint, findsNothing);
      expect(state.swipeHintSeen, isTrue);
    });

    testWidgets('$mode: Next hides it for good', (t) async {
      final state = await startApp(t, Phone.normal, _fresh(mode, 'en'));
      if (mode == 'full') await _openVerse(t);
      if (mode == 'simple') {
        await t.tap(find.byTooltip('Next'));
      } else {
        await t.tap(find.byTooltip('Next'));
      }
      await t.pumpAndSettle();
      expect(_hint, findsNothing);
      expect(state.swipeHintSeen, isTrue);
    });
  }

  testWidgets('the page peeks a third toward the next verse, then returns', (
    t,
  ) async {
    await startApp(t, Phone.normal, _fresh('full', 'en'));
    await t.ensureVisible(find.byKey(const ValueKey('daily-passage')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('daily-passage')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    final c = t.widget<PageView>(find.byType(PageView).last).controller!;
    final start = c.position.pixels;
    var most = 0.0;
    for (var i = 0; i < 60; i++) {
      await t.pump(const Duration(milliseconds: 50));
      final d = (c.position.pixels - start).abs();
      if (d > most) most = d;
    }
    await t.pumpAndSettle();
    expect(most / c.position.viewportDimension, closeTo(SwipeHint.peek, 0.02));
    expect(c.position.pixels, closeTo(start, 0.5));
    expect(_hint, findsOneWidget);
  });

  testWidgets('Remove animations: the line shows, the page stays still', (
    t,
  ) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await startApp(t, Phone.normal, _fresh('simple', 'en'));
    final c = t.widget<PageView>(find.byType(PageView).last).controller!;
    final start = c.position.pixels;
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 50));
      expect(c.position.pixels, start);
    }
    expect(_hint, findsOneWidget);
  });

  testWidgets('seen once: never again', (t) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'simple', lang: 'en', dark: true),
    });
    expect(_hint, findsNothing);
  });
}
