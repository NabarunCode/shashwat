// Screen map (Nabarun, 11 Dec 2026): one registry of every way into a
// verse, walked in both views and all three languages. Code 27: "Continue
// where you left off" opened a verse screen without Full view's bar, and
// the review missed it because it checked actions, not the way around.
// This fails if any entry point opens a screen that loses its view's
// navigation, or behaves differently from its siblings.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/widgets/reading_controls.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/read_screen.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/full_nav_bar.dart';
import 'package:shashwat/widgets/listen_button.dart';

import 'support/ui_harness.dart';

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(
    f,
    200,
    scrollable:
        find
            .ancestor(of: f, matching: find.byType(Scrollable))
            .evaluate()
            .isEmpty
        ? find.byType(Scrollable).first
        : find.ancestor(of: f, matching: find.byType(Scrollable)).first,
  );
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Finder get _card => find.byType(TodayVerseCard);

/// One way into a verse: the tab it starts on (Full), and the taps.
class Entry {
  const Entry(this.name, this.tab, this.go);
  final String name;
  final int tab;
  final Future<void> Function(WidgetTester t) go;
}

final fullEntries = [
  // On top of the Read tab since D68.
  Entry('Continue where you left off', 1, (t) async {
    await _tapVisible(t, find.byIcon(Icons.menu_book_outlined));
    await _tap(t, find.byIcon(Icons.bookmark_outline));
  }),
  Entry('Read the full passage', 0, (t) async {
    await _tapVisible(t, find.byKey(const ValueKey('daily-passage')));
  }),
  Entry('Read > chapter > verse', 1, (t) async {
    await _tapVisible(t, find.byIcon(Icons.menu_book_outlined));
    await _tap(t, find.byKey(const ValueKey('chapter-2')));
    await _tapVisible(t, find.byType(VerseListTile).at(1));
  }),
  Entry('Read > Favourites > verse', 1, (t) async {
    await _tapVisible(t, find.byIcon(Icons.menu_book_outlined));
    await _tapVisible(t, find.byIcon(Icons.star_rounded).first);
    await _tapVisible(t, find.byType(VerseListTile).first);
  }),
  Entry('Read > search > verse', 1, (t) async {
    await _tapVisible(t, find.byIcon(Icons.menu_book_outlined));
    await t.enterText(find.byKey(const ValueKey('verse-search')), 'anger');
    await t.pumpAndSettle();
    await _tapVisible(t, find.byType(SearchResultTile).first);
  }),
  Entry('Feelings > feeling', 2, (t) async {
    await _tapVisible(t, find.byIcon(Icons.favorite_border).last);
    final tiles = find.descendant(
      of: find.byType(Card),
      matching: find.byWidgetPredicate((w) => w is ListTile && w.onTap != null),
    );
    await _tapVisible(t, tiles.first);
  }),
];

final simpleEntries = [
  Entry('Chapters > chapter > verse', 0, (t) async {
    await _tapVisible(t, find.byKey(const ValueKey('simple-chapters')));
    await _tap(t, find.byKey(const ValueKey('chapter-2')));
    await _tapVisible(t, find.byType(VerseListTile).at(1));
  }),
  Entry('Chapters > search > verse', 0, (t) async {
    await _tapVisible(t, find.byKey(const ValueKey('simple-chapters')));
    await t.enterText(find.byKey(const ValueKey('verse-search')), '3.37');
    await t.pumpAndSettle();
    await _tapVisible(t, find.byType(SearchResultTile).first);
  }),
  Entry('Chapters > Favourites > verse', 0, (t) async {
    await _tapVisible(t, find.byKey(const ValueKey('simple-chapters')));
    await _tapVisible(t, find.byIcon(Icons.star_rounded).first);
    await _tapVisible(t, find.byType(VerseListTile).first);
  }),
];

/// What every Full verse screen must have, whatever the way in.
void expectFullVerseScreen(WidgetTester t, String how) {
  expect(find.byType(VerseScreen), findsOneWidget, reason: how);
  expect(
    find.byKey(const ValueKey('full-nav')),
    findsOneWidget,
    reason: '$how: Full view lost its bar',
  );
  expect(find.byType(BigButton), findsNWidgets(2), reason: '$how: Prev/Next');
  expect(
    find.byKey(const ValueKey('listen-button')),
    findsOneWidget,
    reason: '$how: Listen',
  );
  expect(
    find.byIcon(Icons.settings_outlined),
    findsOneWidget,
    reason: '$how: header',
  );
}

/// Every button on the Verse of the day card, except Listen (it plays, it
/// never opens a screen).
List<Finder> _cardButtons(WidgetTester t) {
  final all = find.descendant(
    of: _card,
    matching: find.bySubtype<ButtonStyleButton>(),
  );
  final listen = find.descendant(
    of: find.byType(ListenButton),
    matching: find.bySubtype<ButtonStyleButton>(),
  );
  // Share (D60) opens the phone's share sheet, never a screen.
  final share = find.descendant(
    of: find.byType(ShareVerseButton),
    matching: find.bySubtype<ButtonStyleButton>(),
  );
  final skip = {...listen.evaluate(), ...share.evaluate()};
  return [
    for (var i = 0; i < all.evaluate().length; i++)
      if (!skip.contains(all.at(i).evaluate().single)) all.at(i),
  ];
}

void main() {
  setUpAll(loadAppFonts);

  // D55 (12 Dec 2026): "Read the verse" sat on a card that already showed
  // the verse, and opened the same verse again. Nabarun found it, not a
  // test. This taps every button on the card and fails if one opens a page
  // showing just the verse already on screen. A wider view of it (the
  // passage, with its own title and list) is fine.
  for (final lang in ['en', 'hi', 'bn']) {
    testWidgets('Full $lang: no card button repeats the card (D55)', (t) async {
      await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'full', lang: lang, dark: false),
      );
      final shown = t.widget<TodayVerseCard>(_card).verse.id;
      final count = _cardButtons(t).length;
      expect(count, greaterThan(0));
      for (var i = 0; i < count; i++) {
        await startApp(
          t,
          Phone.normal,
          readerPrefs(mode: 'full', lang: lang, dark: false),
        );
        final b = _cardButtons(t)[i];
        final label = find
            .descendant(of: b, matching: find.byType(Text))
            .evaluate()
            .map((e) => (e.widget as Text).data)
            .join(' ');
        await _tapVisible(t, b);
        final opened = find.byType(VerseScreen);
        if (opened.evaluate().isEmpty) continue;
        final v = t.widget<VerseScreen>(opened);
        final same =
            v.initial.id == shown && v.within == null && v.title == null;
        expect(
          same,
          isFalse,
          reason: '"$label" opens the verse already on the card',
        );
      }
    });
  }

  for (final lang in ['en', 'hi', 'bn']) {
    for (final e in fullEntries) {
      testWidgets('Full $lang: ${e.name} keeps Full view', (t) async {
        await startApp(
          t,
          Phone.normal,
          readerPrefs(mode: 'full', lang: lang, dark: false),
        );
        await e.go(t);
        expectFullVerseScreen(t, e.name);
        expect(fullTab.value, e.tab, reason: '${e.name}: bar shows its tab');

        // Back lands on the tab it came from.
        await t.tap(find.byType(BackButton));
        await t.pumpAndSettle();
        expect(find.byType(VerseScreen), findsNothing);
        expect(find.byKey(const ValueKey('full-nav')), findsOneWidget);
        expect(fullTab.value, e.tab);

        // The bar on the verse screen closes it and lands on the tab.
        await startApp(
          t,
          Phone.normal,
          readerPrefs(mode: 'full', lang: lang, dark: false),
        );
        await e.go(t);
        final other = (e.tab + 1) % 3;
        await t.tap(
          find
              .descendant(
                of: find.byKey(const ValueKey('full-nav')),
                matching: find.byType(NavigationDestination),
              )
              .at(other),
        );
        await t.pumpAndSettle();
        expect(
          find.byType(VerseScreen),
          findsNothing,
          reason: '${e.name}: tab tap should close the verse',
        );
        expect(fullTab.value, other);
      });
    }

    for (final e in simpleEntries) {
      testWidgets('Simple $lang: ${e.name} stays in Simple view', (t) async {
        final s = await startApp(
          t,
          Phone.normal,
          readerPrefs(mode: 'simple', lang: lang, dark: false),
        );
        await e.go(t);
        expect(
          find.byType(VerseScreen),
          findsNothing,
          reason: '${e.name}: Simple must not open Full\'s screen',
        );
        expect(
          find.byKey(const ValueKey('simple-chapters')),
          findsOneWidget,
          reason: '${e.name}: Simple lost its Chapters row',
        );
        expect(find.byType(BigButton), findsNWidgets(2));
        expect(s.mode, AppMode.simple);
      });
    }
  }
}
