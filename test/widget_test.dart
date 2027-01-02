import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/region.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/screens/settings_screen.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/theme.dart';
import 'package:shashwat/widgets/listen_button.dart';

void main() {
  final library = VerseLibrary.parse(
    File('assets/data/verses.sample.json').readAsStringSync(),
    isSample: true,
  );

  Future<AppState> pump(
    WidgetTester tester, [
    Map<String, Object> prefs = const {},
  ]) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
      // These tests read the full text; the Wisdom path default (D45) has
      // its own test below.
      'reading_path': 'full',
      // Simple view already opened today (D76).
      'simple_day': '2026-12-07',
      ...prefs,
    });
    final state = AppState(
      await SharedPreferences.getInstance(),
      clock: () => DateTime(2026, 12, 7, 9),
    );
    await tester.pumpWidget(ShashwatApp(state: state, library: library));
    await tester.pumpAndSettle();
    return state;
  }

  testWidgets('first launch asks the language, then opens Simple (D120)', (
    tester,
  ) async {
    final state = await pump(tester);
    expect(find.text('Choose your language'), findsOneWidget);
    expect(find.text('Simple'), findsNothing);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(state.mode, AppMode.simple);
    expect(find.text('Listen'), findsOneWidget);
    expect(find.byTooltip('Next'), findsOneWidget);
    // Simple mode shows no translation switch.
    expect(find.text('Translation mode'), findsNothing);
  });

  testWidgets('Full mode home shows today, the switch and the bottom bar', (
    tester,
  ) async {
    await pump(tester, {'mode': 'full'});
    expect(find.text('Translation mode'), findsOneWidget);
    // D55: the verse is already on the card, so no "Read the verse".
    expect(find.text('Read the verse'), findsNothing);
    for (final tab in ['Daily verse', 'Read', 'Feelings']) {
      expect(find.text(tab), findsOneWidget);
    }
    // Listen and Cards join the bar when they work (D23).
    expect(find.text('Cards'), findsNothing);
    expect(find.text('Word'), findsNothing);
    expect(find.text('Everyday'), findsNothing);
    // Rhythm and cards stay hidden on day one.
    expect(find.text('This week'), findsNothing);
  });

  testWidgets('home screens switch view in one tap, both ways', (tester) async {
    final state = await pump(tester, {'mode': 'full'});
    // The view links end the page (D73).
    await reachEnd(tester, find.text('Simple view'));
    await tester.tap(find.text('Simple view'));
    await tester.pumpAndSettle();
    expect(state.mode, AppMode.simple);
    await reachEnd(tester, find.text('Full view'));
    await tester.tap(find.text('Full view'));
    await tester.pumpAndSettle();
    expect(state.mode, AppMode.full);
  });

  testWidgets('A अ অ button switches the language from the home screen', (
    tester,
  ) async {
    final state = await pump(tester, {'mode': 'simple'});
    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(state.language!.name, 'bn');
    expect(find.byTooltip('পরের শ্লোক'), findsOneWidget);
  });

  testWidgets('Read tab offers Full reading and Wisdom path', (tester) async {
    final state = await pump(tester, {'mode': 'full'});
    await tester.tap(find.text('Read').last);
    await tester.pumpAndSettle();
    expect(find.text('Every verse'), findsOneWidget);
    await tester.tap(find.text('Wisdom path'));
    await tester.pumpAndSettle();
    expect(state.readingPath, ReadingPath.wisdom);
    // Each chapter row now shows how many of its verses the path keeps.
    expect(find.textContaining('of 47 verses'), findsWidgets);
  });

  testWidgets('switching translation mode changes the text', (tester) async {
    await pump(tester, {'mode': 'full', 'translation_mode': 'faithful'});
    final verse = library.today(DateTime(2026, 12, 7));
    expect(find.text(verse.translations['en']!['faithful']!), findsOneWidget);
    await tester.ensureVisible(find.text('Plain'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plain'));
    await tester.pumpAndSettle();
    expect(find.text(verse.translations['en']!['plain']!), findsOneWidget);
  });

  testWidgets('Verse of the day counts as read after 8 seconds (D23, D55)', (
    tester,
  ) async {
    final state = await pump(tester, {'mode': 'full'});
    expect(state.readVerses, isEmpty);
    await tester.pump(const Duration(seconds: 7));
    expect(state.readVerses, isEmpty, reason: 'a glance is not a read');
    await tester.pump(const Duration(seconds: 2));
    expect(state.readVerses, isNotEmpty);
    expect(state.activeDays, isNotEmpty, reason: 'the week counts today');
  });

  testWidgets('The passage link opens the verse screen and marks progress', (
    tester,
  ) async {
    final state = await pump(tester, {'mode': 'full'});
    final link = find.byKey(const ValueKey('daily-passage'));
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.byType(VerseScreen), findsOneWidget);
    // Opening alone is not reading: it counts after 8 seconds (D23).
    expect(state.readVerses, isEmpty);
    await tester.pump(const Duration(seconds: 9));
    expect(state.readVerses, hasLength(1));
  });

  testWidgets('Bengali Simple mode uses Bengali digits and script', (
    tester,
  ) async {
    await pump(tester, {'mode': 'simple', 'language': 'bn'});
    expect(find.byTooltip('পরের শ্লোক'), findsOneWidget);
    expect(find.text('আজকের শ্লোক'), findsOneWidget);
    expect(find.textContaining('২.'), findsWidgets);
    // No Bengali translation yet: the English is labelled as a fallback.
    expect(
      find.text('বাংলা অনুবাদের কাজ চলছে, তাই আপাতত ইংরেজিতে দেখানো হল।'),
      findsOneWidget,
    );
  });

  testWidgets('Simple mode: after Next the heading names the chapter, no Today '
      'button (D55), Previous goes back', (tester) async {
    await pump(tester, {'mode': 'simple'});
    expect(find.text("Today's verse"), findsOneWidget);
    expect(find.byIcon(Icons.today_outlined), findsNothing);
    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();
    expect(find.text("Today's verse"), findsNothing);
    // D73: the chapter's name, not a bare "Verse".
    final label = tester.widget<VerseHeading>(find.byType(VerseHeading)).label;
    expect(label, isNot('Verse'));
    expect(label, contains(RegExp('[A-Za-z]{3}')));
    expect(find.byIcon(Icons.today_outlined), findsNothing);
    expect(find.text('Today'), findsNothing);
    await tester.tap(find.byTooltip('Previous'));
    await tester.pumpAndSettle();
    expect(find.text("Today's verse"), findsOneWidget);
  });

  testWidgets('Sanskrit shows one line until opened, and stays open', (
    tester,
  ) async {
    final state = await pump(tester, {'mode': 'simple'});
    expect(state.fullSanskrit, isFalse);
    await tester.dragUntilVisible(
      find.text('Show full verse'),
      find.byType(Scrollable).first,
      const Offset(0, -100),
    );
    await tester.ensureVisible(find.text('Show full verse'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show full verse'));
    await tester.pumpAndSettle();
    expect(state.fullSanskrit, isTrue);
    expect(find.text('Show less'), findsOneWidget);
    // Remembered across verses. The next verse opens at its top, so scroll
    // down to its Sanskrit.
    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Show less'),
      find.byType(ListView).first,
      const Offset(0, -100),
    );
    expect(find.text('Show less'), findsOneWidget);
    expect(find.text('Show full verse'), findsNothing);
  });

  // Review changes (D23).
  testWidgets('Feelings tab lists the hard-day feelings and a helpline', (
    tester,
  ) async {
    inIndia = () => true;
    addTearDown(() => inIndia = defaultInIndia);
    await pump(tester, {'mode': 'full'});
    await tester.tap(find.text('Feelings').last);
    await tester.pumpAndSettle();
    expect(find.text('Anxious or worried'), findsOneWidget);
    expect(find.text('Before an exam'), findsOneWidget);
    // India: Tele-MANAS numbers are buttons that open the dialler.
    final call = find.byKey(const ValueKey('call-14416'));
    await tester.scrollUntilVisible(call, 200);
    expect(call, findsOneWidget);
    expect(find.byKey(const ValueKey('call-1800-891-4416')), findsOneWidget);
    expect(find.byKey(const ValueKey('find-helpline')), findsNothing);
  });

  testWidgets('Outside India the helpline points to findahelpline.com', (
    tester,
  ) async {
    inIndia = () => false;
    addTearDown(() => inIndia = defaultInIndia);
    await pump(tester, {'mode': 'full'});
    await tester.tap(find.text('Feelings').last);
    await tester.pumpAndSettle();
    final find0 = find.byKey(const ValueKey('find-helpline'));
    await tester.scrollUntilVisible(find0, 200);
    expect(find0, findsOneWidget);
    expect(find.byKey(const ValueKey('call-14416')), findsNothing);
  });

  testWidgets('Verse of the day has Listen, no Read button, no Hard day', (
    tester,
  ) async {
    await pump(tester, {'mode': 'full'});
    expect(find.text('Read the verse'), findsNothing);
    expect(find.byType(ListenButton), findsOneWidget);
    // D48: the Feelings tab is the one way in; the card was a duplicate.
    expect(find.byKey(const ValueKey('hard-day')), findsNothing);
  });

  testWidgets('Settings opens About the texts, with no file paths', (
    tester,
  ) async {
    await pump(tester, {'mode': 'full'});
    await tester.tap(find.byTooltip('Settings').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('about-texts')),
      200,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('about-texts')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('about-texts')));
    await tester.pumpAndSettle();
    expect(find.text('1922 translation'), findsOneWidget);
    expect(find.textContaining('.json'), findsNothing);
  });

  testWidgets('Simple view has a Chapters button', (tester) async {
    await pump(tester, {'mode': 'simple'});
    await reachEnd(tester, find.byKey(const ValueKey('simple-chapters')));
    await tester.tap(find.byKey(const ValueKey('simple-chapters')));
    await tester.pumpAndSettle();
    expect(find.text('Chapters'), findsWidgets);
    expect(find.text('Every verse'), findsOneWidget);
  });

  testWidgets('a verse picked in Simple view opens in Simple view (D44)', (
    tester,
  ) async {
    final state = await pump(tester, {'mode': 'simple'});
    await reachEnd(tester, find.byKey(const ValueKey('simple-chapters')));
    await tester.tap(find.byKey(const ValueKey('simple-chapters')));
    await tester.pumpAndSettle();
    // The Wisdom path, then chapter 2, then a verse.
    await tester.tap(find.text('Wisdom path'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('chapter-2')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('chapter-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ListTile).at(2));
    await tester.pumpAndSettle();
    expect(state.mode, AppMode.simple);
    expect(state.lastVerseId, isNotNull);
    // Back on the one Simple screen: big Previous and Next, no app bar.
    expect(find.byType(VerseScreen), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(SimpleHome), findsOneWidget);
    expect(find.byTooltip('Next'), findsOneWidget);
  });

  testWidgets('the 1922 chip shows the classic translation', (tester) async {
    final state = await pump(tester, {'mode': 'full'});
    await tester.ensureVisible(find.text('1922'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1922'));
    await tester.pumpAndSettle();
    expect(state.translationMode, TranslationMode.classic);
  });

  testWidgets('Simple swipe follows the finger and settles on the next verse', (
    tester,
  ) async {
    final state = await pump(tester, {'mode': 'simple', 'last_verse': '2.47'});
    final pager = find.byType(PageView);
    final page = find.byKey(const ValueKey('simple-page-2.47'));
    final x0 = tester.getTopLeft(page).dx;
    // A slow half drag moves the verse with the finger, nothing is saved yet.
    final g = await tester.startGesture(tester.getCenter(pager));
    await g.moveBy(const Offset(-60, 0));
    await g.moveBy(const Offset(-60, 0));
    await tester.pump();
    expect(tester.getTopLeft(page).dx, lessThan(x0 - 50));
    expect(state.lastVerseId, '2.47');
    // A short drag let go springs back to the same verse.
    await g.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(page).dx, x0);
    expect(state.lastVerseId, '2.47');
    // Next slides over and saves the move when it lands.
    await tester.tap(find.byTooltip('Next'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(state.lastVerseId, '2.47');
    await tester.pumpAndSettle();
    expect(state.lastVerseId, '2.54');
    expect(state.readVerses, contains('2.47'));
    await tester.tap(find.byTooltip('Previous'));
    await tester.pumpAndSettle();
    expect(state.lastVerseId, '2.47');
  });

  testWidgets('With animations off, Next moves at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final state = await pump(tester, {'mode': 'simple', 'last_verse': '2.47'});
    await tester.tap(find.byTooltip('Next'));
    await tester.pump();
    expect(state.lastVerseId, '2.54');
  });

  testWidgets('light/dark flip repaints in place: the open screen stays', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    final state = await pump(tester, {'mode': 'simple', 'language': 'en'});
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    Color bg() =>
        Theme.of(tester.element(find.byType(SettingsScreen)))
            .scaffoldBackgroundColor;
    final darkBg = bg();

    // Theme "Phone" (the default): the phone goes light at sunrise.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(bg(), isNot(darkBg));
    // Colours read straight from Palette (not from Theme) repaint too.
    Color? muted() => tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.style?.color)
        .firstWhere((c) => c == Palette.muted, orElse: () => null);
    expect(muted(), isNotNull, reason: 'a Palette.muted text after the flip');

    // Choosing a theme in Settings keeps Settings open too.
    state.themeChoice = ThemeChoice.dark;
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(bg(), darkBg);
  });

  testWidgets('back in the morning: Today moves on without a restart', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 7, 22);
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
      'mode': 'full',
      'language': 'en',
    });
    final state = AppState(
      await SharedPreferences.getInstance(),
      clock: () => now,
    );
    await tester.pumpWidget(ShashwatApp(state: state, library: library));
    await tester.pumpAndSettle();
    expect(find.textContaining('7 Dec'), findsWidgets);

    now = DateTime(2026, 12, 8, 7);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('8 Dec'), findsWidgets);
    expect(find.textContaining('7 Dec'), findsNothing);
  });

  testWidgets('left open past midnight: the date moves on by itself (L5)', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 7, 23, 59);
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
      'mode': 'full',
      'language': 'en',
    });
    final state = AppState(
      await SharedPreferences.getInstance(),
      clock: () => now,
    );
    await tester.pumpWidget(ShashwatApp(state: state, library: library));
    await tester.pumpAndSettle();
    expect(find.textContaining('7 Dec'), findsWidgets);
    // Let the 8 s read timer and the like finish first.
    await tester.pump(const Duration(minutes: 1));
    var told = 0;
    state.addListener(() => told++);
    now = DateTime(2026, 12, 8, 0, 1);
    // No resume: only the midnight timer (at most a day away) tells the
    // screens the day changed.
    await tester.pump(const Duration(hours: 24, minutes: 1));
    await tester.pumpAndSettle();
    expect(told, 1);
    expect(find.textContaining('8 Dec'), findsWidgets);
    expect(find.textContaining('7 Dec'), findsNothing);
  });
}

/// Scrolls the verse page down until [target] (at the page end) is built
/// and on screen.
Future<void> reachEnd(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first,
  );
  await tester.pumpAndSettle();
}
