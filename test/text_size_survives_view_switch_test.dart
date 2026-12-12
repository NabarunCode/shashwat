// D21: one text size for both views. Nabarun asked (12 Dec 2026) whether
// switching views resets a 1.75x choice. It must not: the size is one
// setting, shown on the A+ button in both views, kept across switches.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/state/app_state.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);
  for (final start in ['simple', 'full']) {
    testWidgets('1.75x stays 1.75x when switching from $start', (t) async {
      final s = await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: start, lang: 'en', dark: false, textStep: 3),
      );
      expect(s.textScale, 1.75);
      expect(find.text('1.75×'), findsOneWidget);
      for (final mode in [
        start == 'simple' ? AppMode.full : AppMode.simple,
        start == 'simple' ? AppMode.simple : AppMode.full,
      ]) {
        s.mode = mode;
        await t.pumpAndSettle();
        expect(s.textScale, 1.75, reason: 'after switching to $mode');
        expect(find.text('1.75×'), findsOneWidget, reason: 'A+ in $mode');
      }
    });
  }
}
