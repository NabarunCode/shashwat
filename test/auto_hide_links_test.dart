// D73: Full view's bottom bar (Daily verse, Read, Feelings) slides away while
// the reader scrolls the verse down and comes back on a scroll up. The
// see-through arrows on the picture step the verse.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ui_harness.dart';

double _barHeight(WidgetTester t) {
  final bar = find.byType(NavigationBar).last;
  final box = find.ancestor(of: bar, matching: find.byType(ClipRect)).first;
  return t.getSize(box).height;
}

Future<void> _scroll(WidgetTester t, double dy) async {
  await t.drag(find.byType(ListView).first, Offset(0, dy));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  for (final lang in ['en', 'bn']) {
    testWidgets('$lang: the bar hides on scroll down, back on scroll up', (
      t,
    ) async {
      await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'full', lang: lang, dark: true),
      );
      expect(_barHeight(t), greaterThan(40));
      final listen = t.getRect(find.byKey(const ValueKey('daily-next')));
      await _scroll(t, -120);
      expect(_barHeight(t), 0, reason: 'hidden while reading down');
      // Previous, Listen and Next stay, only lower on screen.
      expect(
        t.getRect(find.byKey(const ValueKey('daily-next'))).top,
        greaterThan(listen.top),
      );
      await _scroll(t, 40);
      expect(_barHeight(t), greaterThan(40), reason: 'back on scroll up');
    });
  }

  testWidgets('Remove animations: no slide, it just goes', (t) async {
    await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pump();
    await t.drag(find.byType(ListView).first, const Offset(0, -120));
    await t.pump();
    await t.pump(const Duration(milliseconds: 16));
    expect(_barHeight(t), 0);
  });

  testWidgets('the arrows on the picture step the verse', (t) async {
    final state = await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'simple', lang: 'en', dark: true),
    );
    final first = state.lastVerseId;
    await t.tap(find.byKey(const ValueKey('picture-next')).first);
    await t.pumpAndSettle();
    expect(state.lastVerseId, isNot(first));
    await t.tap(find.byKey(const ValueKey('picture-previous')).first);
    await t.pumpAndSettle();
    expect(state.lastVerseId, first);
  });
}
