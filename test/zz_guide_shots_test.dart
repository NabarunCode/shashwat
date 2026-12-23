@Tags(['golden'])
library;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/widgets/language_picker.dart';
import 'support/ui_harness.dart';

Future<void> _snap(WidgetTester t, String name) async {
  await t.pumpAndSettle();
  await expectLater(find.byType(RepaintBoundary).first,
      matchesGoldenFile('../docs/guide/$name.png'));
}
Future<void> _settings(WidgetTester t) async {
  await startApp(t, Phone.normal, readerPrefs(mode: 'full', lang: 'en', dark: false));
  await t.tap(find.byType(SettingsButton));
  await t.pumpAndSettle();
}
void main() {
  setUpAll(loadAppFonts);
  testWidgets('chapters simple', (t) async {
    await startApp(t, Phone.normal, readerPrefs(mode: 'simple', lang: 'en', dark: false));
    final b = find.byKey(const ValueKey('simple-chapters'));
    await t.ensureVisible(b); await t.pumpAndSettle();
    await t.tap(b); await _snap(t, 'chapters-simple');
  });
  testWidgets('chapter list', (t) async {
    await startApp(t, Phone.normal, readerPrefs(mode: 'full', lang: 'en', dark: false));
    await t.tap(find.byType(NavigationDestination).at(1)); await t.pumpAndSettle();
    final c = find.byKey(const ValueKey('chapter-2'));
    await t.ensureVisible(c); await t.pumpAndSettle();
    await t.tap(c); await _snap(t, 'chapter-list');
  });
  testWidgets('language sheet', (t) async {
    await startApp(t, Phone.normal, readerPrefs(mode: 'simple', lang: 'en', dark: false));
    await t.tap(find.byType(LanguageButton).first); await _snap(t, 'language-sheet');
  });
  testWidgets('about', (t) async {
    await _settings(t);
    final b = find.byKey(const ValueKey('about-texts'));
    await t.scrollUntilVisible(b, 300, scrollable: find.byType(Scrollable).first); await t.pumpAndSettle();
    await t.tap(b); await _snap(t, 'about');
  });
  testWidgets('privacy', (t) async {
    await _settings(t);
    final b = find.byKey(const ValueKey('privacy'));
    await t.scrollUntilVisible(b, 300, scrollable: find.byType(Scrollable).first); await t.pumpAndSettle();
    await t.tap(b); await _snap(t, 'privacy');
  });
}
