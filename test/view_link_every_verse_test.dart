// D71 (18 Dec 2026): Nabarun found "Simple view" only on Daily verse, not on
// a verse opened from Read. Every Full verse screen now has the same muted
// link under Listen (at the end of the page at big text, D68), and it opens
// Simple on the verse that was on screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/widgets/listen_button.dart';

import 'support/ui_harness.dart';

const _link = ValueKey('verse-to-simple');

/// The link ends the page (D73): scroll the verse on screen down to it.
Future<void> _reach(WidgetTester t) async {
  await t.dragUntilVisible(
    find.byKey(_link),
    find.byType(ListView).first,
    const Offset(0, -200),
  );
  await t.pumpAndSettle();
}

Future<void> _open(WidgetTester t, String id, {List<String>? within}) async {
  final lib = realLibrary;
  openVerse(
    t.element(find.byType(FullHome)),
    lib.byId(id)!,
    within: within?.map((v) => lib.byId(v)!).toList(),
  );
  await t.pumpAndSettle();
  expect(find.byType(VerseScreen), findsOneWidget);
}

void main() {
  setUpAll(loadAppFonts);

  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('$lang: link ends the page and opens Simple on 4.5', (t) async {
      final s = await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'full', lang: lang, dark: true),
      );
      await _open(t, '4.5');
      final listen = t.getRect(find.byType(ListenButton).last);
      final link = find.byKey(_link);
      await _reach(t);
      expect(link, findsOneWidget);
      // It ends the page, above the pinned row (D73).
      expect(t.getRect(link).bottom, lessThanOrEqualTo(listen.top));
      await t.tap(link);
      await t.pumpAndSettle();
      expect(find.byType(VerseScreen), findsNothing);
      expect(find.byType(SimpleHome), findsOneWidget);
      expect(s.lastVerseId, '4.5');
      expect(s.simpleScope, isNull);
    });
  }

  testWidgets('after a swipe, Simple opens on the verse now on screen', (
    t,
  ) async {
    final s = await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    await _open(t, '2.47');
    await t.tap(find.byTooltip('Next'));
    await t.pumpAndSettle();
    final shown = s.lastVerseId;
    expect(shown, isNot('2.47'));
    await _reach(t);
    await t.tap(find.byKey(_link));
    await t.pumpAndSettle();
    expect(s.lastVerseId, shown);
  });

  testWidgets('from a list, Simple keeps that list', (t) async {
    final s = await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    await _open(t, '4.5', within: ['2.47', '4.5', '18.66']);
    await _reach(t);
    await t.tap(find.byKey(_link));
    await t.pumpAndSettle();
    expect(s.simpleScope, ['2.47', '4.5', '18.66']);
    expect(s.lastVerseId, '4.5');
  });

  testWidgets('big text: the link leaves the pinned controls for page end', (
    t,
  ) async {
    final s = await startApp(
      t,
      Phone.small,
      readerPrefs(mode: 'full', lang: 'bn', dark: true, textStep: 3),
    );
    await _open(t, '4.5');
    final listen = t.getRect(find.byType(ListenButton).last);
    final link = find.byKey(_link);
    // Not pinned under Listen: it ends the scrolling page.
    expect(link, findsNothing);
    await t.dragUntilVisible(
      link,
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await t.pumpAndSettle();
    expect(link, findsOneWidget);
    expect(t.getRect(link).bottom, lessThanOrEqualTo(listen.top));
    await t.pumpAndSettle();
    await t.tap(link);
    await t.pumpAndSettle();
    expect(find.byType(SimpleHome), findsOneWidget);
    expect(s.lastVerseId, '4.5');
  });

  testWidgets('short phone at 1x: the meaning keeps its room', (t) async {
    await startApp(
      t,
      Phone.tiny,
      readerPrefs(mode: 'full', lang: 'en', dark: true),
    );
    await _open(t, '2.17');
    // Pinned under Listen it left no meaning line on 320 x 568 (D71).
    expect(find.byKey(_link), findsNothing);
    await t.dragUntilVisible(
      find.byKey(_link),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    expect(find.byKey(_link), findsOneWidget);
  });
}
