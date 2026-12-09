// D29 (9 Dec 2026): linked verses read as one page, the full passage shows
// every verse, and 18.66 says "do not grieve" in every language.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/read_screen.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/state/scope.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> openFrom(WidgetTester t, String verseId) async {
    await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    final ctx = t.element(find.byType(Scaffold).first);
    final library = AppScope.library(ctx);
    openVerse(ctx, library.byId(verseId)!, within: library.inChapter(1));
    await t.pumpAndSettle();
  }

  testWidgets('1.26 to 1.30 is one page with every verse number, Next 1.31', (
    t,
  ) async {
    await openFrom(t, '1.26');
    expect(find.text('Verse 1.26 to 1.30'), findsOneWidget);
    final text = t
        .widget<RichText>(
          find.descendant(
            of: find.byKey(const ValueKey('group-text')),
            matching: find.byType(RichText),
          ),
        )
        .text
        .toPlainText();
    for (final n in ['1.26', '1.27', '1.28', '1.29', '1.30']) {
      expect(text, contains(n), reason: 'verse number $n in the passage');
    }
    await t.tap(find.byIcon(Icons.chevron_right).last);
    await t.pumpAndSettle();
    expect(find.text('Verse 1.31'), findsOneWidget);
  });

  testWidgets('chapter list shows a linked group once', (t) async {
    await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    final ctx = t.element(find.byType(Scaffold).first);
    final chapter = AppScope.library(ctx).chapter(1)!;
    Navigator.of(
      ctx,
    ).push(MaterialPageRoute(builder: (_) => ChapterScreen(chapter: chapter)));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('to 1.30'), 300);
    expect(find.text('to 1.30'), findsOneWidget);
    expect(find.text('1.27'), findsNothing);
    expect(find.text('1.29'), findsNothing);
  });

  testWidgets('the full passage shows every verse on the Wisdom path', (
    t,
  ) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: false),
      'reading_path': 'wisdom',
    });
    final ctx = t.element(find.byType(Scaffold).first);
    final state = AppScope.state(ctx);
    final library = AppScope.library(ctx);
    expect(state.wisdomOnly, isTrue);
    expect(library.passageOf(library.byId('1.1')!, wisdomOnly: true).length, 1);
    TodayVerseCard.openPassage(ctx, library.byId('1.1')!);
    await t.pumpAndSettle();
    expect(find.text('Verse 1.1'), findsOneWidget);
    // 1.1 to 1.11, with 1.2 to 1.3 and others read as groups: Next walks on
    // past 1.1 even though 1.2 is not on the Wisdom path.
    await t.tap(find.byIcon(Icons.chevron_right).last);
    await t.pumpAndSettle();
    expect(find.textContaining('Verse 1.2'), findsOneWidget);
  });

  testWidgets('18.66 says do not grieve in English, Hindi and Bengali', (
    t,
  ) async {
    await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    final v = AppScope.library(t.element(find.byType(Scaffold).first))
        .byId('18.66')!;
    expect(v.translations['en']!['plain'], contains('Do not grieve'));
    expect(v.translations['hi']!['plain'], contains('शोक मत करो'));
    expect(v.translations['bn']!['plain'], contains('শোক কোরো না'));
    expect(v.translations['hi']!['plain'], isNot(contains('डरो')));
    expect(v.translations['bn']!['plain'], isNot(contains('ভয়')));
  });
}
