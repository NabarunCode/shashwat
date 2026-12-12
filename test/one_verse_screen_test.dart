// D46: a verse looks the same wherever it opens from. Every entry point, in
// every language, must show the same header and controls as Simple view.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/widgets/language_picker.dart';
import 'package:shashwat/widgets/listen_button.dart';
import 'package:shashwat/widgets/reading_controls.dart';

import 'support/ui_harness.dart';

void expectSameControls(WidgetTester t, String where) {
  expect(find.byType(LanguageButton), findsOneWidget, reason: where);
  expect(find.byType(TextSizeButton), findsOneWidget, reason: where);
  expect(find.byType(SettingsButton), findsOneWidget, reason: where);
  expect(find.byType(VerseHeading), findsWidgets, reason: where);
  expect(find.byType(BigButton), findsNWidgets(2), reason: where);
  expect(find.byType(ListenButton), findsOneWidget, reason: where);
  expect(find.byIcon(Icons.text_fields), findsNothing, reason: where);
}

Future<void> tapScrolled(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
  // Built ahead is not on show: bring it into the scroll's view too.
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> back(WidgetTester t) async {
  await t.tap(find.byType(BackButton).last);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);
  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('Simple home $lang', (t) async {
      await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'simple', lang: lang, dark: false),
      );
      expectSameControls(t, 'simple home $lang');
    });

    testWidgets('every Full entry point $lang', (t) async {
      await startApp(t, Phone.normal, {
        ...readerPrefs(mode: 'full', lang: lang, dark: false),
        'reading_path': 'wisdom',
      });
      // Today: the passage link opens this verse on the verse screen (D55).
      await tapScrolled(t, find.byKey(const ValueKey('daily-passage')));
      expect(find.byType(VerseScreen), findsOneWidget);
      expectSameControls(t, 'today $lang');
      await back(t);
      // Today: the Continue card (last verse 2.47).
      // The header sits above the scroll now (D56), so find the card itself.
      final cont = find.byIcon(Icons.bookmark_outline, skipOffstage: false);
      if (cont.evaluate().isNotEmpty) {
        await t.ensureVisible(cont);
        await t.pumpAndSettle();
        await t.tap(cont);
        await t.pumpAndSettle();
        expect(find.byType(VerseScreen), findsOneWidget);
        expectSameControls(t, 'continue $lang');
        await back(t);
      }
      // Today: Read the full passage.
      final passage = find.byKey(const ValueKey('daily-passage'));
      await tapScrolled(t, passage);
      expect(find.byType(VerseScreen), findsOneWidget);
      expectSameControls(t, 'passage $lang');
      await back(t);
      // Read tab, Wisdom path: a chapter, then a verse.
      await t.tap(find.byIcon(Icons.menu_book_outlined).last);
      await t.pumpAndSettle();
      await tapScrolled(t, find.byKey(const ValueKey('chapter-2')));
      await t.tap(find.byType(ListTile).at(3));
      await t.pumpAndSettle();
      expectSameControls(t, 'chapter $lang');
      await back(t);
      await back(t);
      // Favourites.
      await t.scrollUntilVisible(
        find.byIcon(Icons.star_rounded),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.byIcon(Icons.star_rounded).first);
      await t.pumpAndSettle();
      await t.tap(find.byType(ListTile).first);
      await t.pumpAndSettle();
      expectSameControls(t, 'favourites $lang');
      await back(t);
      await back(t);
      // Feelings.
      await t.tap(find.byIcon(Icons.favorite_border).last);
      await t.pumpAndSettle();
      await t.tap(find.byType(ListTile).first);
      await t.pumpAndSettle();
      expectSameControls(t, 'feelings $lang');
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('a chapter verse runs on into the next chapter (D46)', (t) async {
    await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    await t.tap(find.byIcon(Icons.menu_book_outlined).last);
    await t.pumpAndSettle();
    await tapScrolled(t, find.byKey(const ValueKey('chapter-1')));
    final last = find.text('1.47');
    await t.scrollUntilVisible(
      last,
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await t.pumpAndSettle();
    await t.tap(last);
    await t.pumpAndSettle();
    await t.tap(find.byType(BigButton).last);
    await t.pumpAndSettle();
    expect(find.text('2.1'), findsWidgets);
  });
}
