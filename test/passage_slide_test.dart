// "Read the full passage" in Simple view slides back to the passage's first
// verse the way Previous does, so the reader sees the move (D87, 19 Dec
// 2026: on 1.32 the jump to 1.31 looked like nothing happened).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> tapLink(WidgetTester t) async {
    final link = find.textContaining('Read the full passage');
    await t.scrollUntilVisible(
      link,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await t.tap(link);
  }

  double page(WidgetTester t) =>
      t.widget<PageView>(find.byType(PageView)).controller!.page!;

  testWidgets('Simple: the passage link slides back to 1.31', (t) async {
    final state = await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'simple', lang: 'en', dark: true),
      'last_verse': '1.32',
    });
    await tapLink(t);
    await t.pump();
    await t.pump();
    // Starts on the page after 1.31 (here 1.32 itself) and moves left.
    final start = page(t);
    await t.pump(const Duration(milliseconds: 100));
    final mid = page(t);
    expect(mid, lessThan(start));
    expect(mid, greaterThan(start - 1));
    await t.pumpAndSettle();
    expect(page(t), start - 1);
    expect(state.lastVerseId, '1.31');
    expect(find.text('1.31'), findsWidgets);
    expect(find.textContaining('Read the full passage'), findsNothing);
  });

  testWidgets('Simple, Remove animations: the link jumps straight', (t) async {
    final state = await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'simple', lang: 'en', dark: true),
      'last_verse': '1.32',
    });
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pump();
    await tapLink(t);
    await t.pump();
    await t.pump();
    final at = page(t);
    await t.pump(const Duration(milliseconds: 100));
    expect(page(t), at);
    await t.pumpAndSettle();
    expect(state.lastVerseId, '1.31');
  });
}
