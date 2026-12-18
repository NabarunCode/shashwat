// D72: the pinned link row (Chapters / view link) slides away while the
// reader scrolls the verse down and comes back on a scroll up. Previous,
// Next and Listen never hide.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ui_harness.dart';

double _height(WidgetTester t, Finder f) {
  final box = find.ancestor(of: f, matching: find.byType(ClipRect)).first;
  return t.getSize(box).height;
}

Future<void> _scroll(WidgetTester t, double dy) async {
  await t.drag(find.byType(ListView).first, Offset(0, dy));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  final cases = [
    ('simple small 1.75x', Phone.small, 'simple', 3,
        const ValueKey('simple-chapters')),
    ('full daily normal 1x', Phone.normal, 'full', 0,
        const ValueKey('full-to-simple')),
  ];
  for (final (name, phone, mode, step, key) in cases) {
    testWidgets('$name: hides on scroll down, back on scroll up', (t) async {
      await startApp(
        t,
        phone,
        readerPrefs(mode: mode, lang: 'bn', dark: true, textStep: step),
      );
      final link = find.byKey(key);
      expect(_height(t, link), greaterThan(40));
      final next = t.getRect(find.byType(OutlinedButton).first);
      await _scroll(t, -120);
      expect(_height(t, link), 0, reason: 'hidden while reading down');
      // Listen (and the buttons above it) stay, only lower on screen.
      expect(find.byType(OutlinedButton), findsWidgets);
      expect(t.getRect(find.byType(OutlinedButton).first).top,
          greaterThan(next.top));
      await _scroll(t, 40);
      expect(_height(t, link), greaterThan(40), reason: 'back on scroll up');
    });
  }

  testWidgets('Remove animations: no slide, it just goes', (t) async {
    await startApp(t, Phone.small, {
      ...readerPrefs(mode: 'simple', lang: 'en', dark: true, textStep: 3),
    });
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pump();
    await t.drag(find.byType(ListView).first, const Offset(0, -120));
    await t.pump();
    await t.pump(const Duration(milliseconds: 16));
    expect(_height(t, find.byKey(const ValueKey('simple-chapters'))), 0);
  });
}
