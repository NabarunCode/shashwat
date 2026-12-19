// Verse search on the Chapters page (D85): same in both views, a tap
// opens the verse in the view the reader is in.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/read_screen.dart';
import 'package:shashwat/screens/verse_screen.dart';

import 'support/ui_harness.dart';

Future<void> type(WidgetTester t, String q) async {
  await t.enterText(find.byKey(const ValueKey('verse-search')), q);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Full: a word lists verses, a tap opens the verse screen', (
    t,
  ) async {
    await startApp(
      t,
      Phone.small,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    await t.tap(find.byType(NavigationDestination).at(1));
    await t.pumpAndSettle();
    await type(t, 'anger');
    expect(find.byType(SearchResultTile), findsWidgets);
    // The chapter list and path switch step aside while searching.
    expect(find.byKey(const ValueKey('chapter-1')), findsNothing);
    await t.tap(find.byType(SearchResultTile).first);
    await t.pumpAndSettle();
    expect(find.byType(VerseScreen), findsOneWidget);
    expect(find.textContaining('2.56'), findsWidgets);
  });

  testWidgets('Simple: a verse number opens that verse in Simple view', (
    t,
  ) async {
    final state = await startApp(
      t,
      Phone.small,
      readerPrefs(mode: 'simple', lang: 'bn', dark: true),
    );
    final b = find.byKey(const ValueKey('simple-chapters'));
    await t.ensureVisible(b);
    await t.tap(b);
    await t.pumpAndSettle();
    await type(t, '৩.৩৭');
    expect(find.byType(SearchResultTile), findsOneWidget);
    await t.tap(find.byType(SearchResultTile));
    await t.pumpAndSettle();
    expect(find.byType(ReadTab), findsNothing);
    expect(find.byType(VerseScreen), findsNothing);
    expect(state.lastVerseId, '3.37');
  });

  testWidgets('Clearing brings the chapters back; no match says so', (t) async {
    await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'hi', dark: false),
    );
    await t.tap(find.byType(NavigationDestination).at(1));
    await t.pumpAndSettle();
    await type(t, 'zzzz');
    expect(find.textContaining('कोई श्लोक नहीं मिला'), findsOneWidget);
    await t.tap(find.byIcon(Icons.close));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('chapter-1')), findsOneWidget);
  });
}
