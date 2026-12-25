// Tablets (D109): the whole screen is used, in every language and text size,
// held either way, and turning the tablet never loses the reader's place.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/widgets/full_nav_bar.dart';
import 'package:shashwat/widgets/language_picker.dart';
import 'package:shashwat/widgets/picture_card.dart';

import 'support/ui_harness.dart';

Future<void> _openVerse(WidgetTester t) async {
  final link = find.byKey(const ValueKey('daily-passage'));
  await t.ensureVisible(link);
  await t.pumpAndSettle();
  await t.tap(link);
  await t.pumpAndSettle();
}

Future<void> _turn(WidgetTester t, Size to) async {
  t.view.physicalSize = to;
  await t.pumpAndSettle();
}

final _side = find.byKey(const ValueKey('side-picture'));

void main() {
  setUpAll(loadAppFonts);

  // An overflow anywhere throws, which fails the test.
  for (final size in const [
    Size(1280, 800),
    Size(960, 600),
    Size(840, 560),
    Size(800, 1280),
    Size(640, 700),
  ]) {
    for (final lang in ['en', 'hi', 'bn']) {
      for (final (step, system) in [(0, 1.0), (3, 1.3)]) {
        testWidgets('every screen fits: ${size.width.round()}x'
            '${size.height.round()} $lang step $step', (t) async {
          final phone = Phone('t', size, system);
          await startApp(
            t,
            phone,
            readerPrefs(mode: 'full', lang: lang, dark: true, textStep: step),
          );
          for (final tab in [1, 2, 0]) {
            fullTab.value = tab;
            await t.pumpAndSettle();
          }
          await _openVerse(t);
          await t.tap(find.byType(SettingsButton).last);
          await t.pumpAndSettle();
          await startApp(
            t,
            phone,
            readerPrefs(
              mode: 'simple',
              lang: lang,
              dark: false,
              textStep: step,
            ),
          );
          await t.tap(find.byKey(const ValueKey('simple-chapters')));
          await t.pumpAndSettle();
          await startApp(t, phone, {'language': lang});
        });
      }
    }
  }

  testWidgets('sideways: picture on the left half, verse on the right', (
    t,
  ) async {
    for (final mode in ['simple', 'full']) {
      await startApp(
        t,
        Phone.wide10,
        readerPrefs(mode: mode, lang: 'en', dark: false),
      );
      final picture = t.getRect(_side);
      final bar = mode == 'full'
          ? t.getSize(find.byType(FullSideBar)).width
          : 0;
      expect(picture.left, bar);
      expect(picture.width, closeTo((1280 - bar) / 2, 1));
      expect(picture.height, 800, reason: 'the whole height');
      expect(find.byType(PictureCard), findsNothing, reason: 'not twice');
      expect(find.byType(FullNavBar), findsNothing);
      for (final b in [
        find.byType(LanguageButton),
        find.byKey(const ValueKey('sanskrit-text')),
      ]) {
        if (b.evaluate().isEmpty) continue;
        expect(t.getRect(b.first).left, greaterThan(picture.right));
      }
    }
  });

  testWidgets('a swipe on the picture turns the verse, both views', (t) async {
    final state = await startApp(
      t,
      Phone.wide10,
      readerPrefs(mode: 'simple', lang: 'en', dark: false),
    );
    expect(state.lastVerseId, '2.47');
    await t.fling(_side, const Offset(-300, 0), 1500);
    await t.pumpAndSettle();
    expect(state.lastVerseId, '2.48');
    await t.fling(_side, const Offset(300, 0), 1500);
    await t.pumpAndSettle();
    expect(state.lastVerseId, '2.47');

    await startApp(
      t,
      Phone.wide10,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    String shown() =>
        t.widget<TodayVerseCard>(find.byType(TodayVerseCard)).verse.id;
    final first = shown();
    await t.fling(_side, const Offset(-300, 0), 1500);
    await t.pumpAndSettle();
    expect(shown(), isNot(first));
  });

  testWidgets('turning the tablet keeps the verse and the open screen', (
    t,
  ) async {
    final state = await startApp(
      t,
      Phone.tablet10,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    await _openVerse(t);
    await t.fling(find.byType(PageView).last, const Offset(-300, 0), 1500);
    await t.pumpAndSettle();
    final verse = state.lastVerseId;
    final page = t.state(find.byType(PageView).last);
    await _turn(t, Phone.wide10.size);
    expect(find.byType(VerseScreen), findsOneWidget);
    expect(state.lastVerseId, verse);
    expect(t.state(find.byType(PageView).last), same(page));
    await _turn(t, Phone.tablet10.size);
    expect(state.lastVerseId, verse);
    expect(t.state(find.byType(PageView).last), same(page));
  });

  testWidgets('the side bar on a verse screen goes home to its tab', (t) async {
    await startApp(
      t,
      Phone.wide10,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    await _openVerse(t);
    await t.tap(find.byIcon(Icons.favorite_border).last);
    await t.pumpAndSettle();
    expect(find.byType(VerseScreen), findsNothing);
    expect(fullTab.value, 2);
  });

  testWidgets('a chapter opens beside the list, not over it', (t) async {
    await startApp(
      t,
      Phone.wide10,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
    );
    fullTab.value = 1;
    await t.pumpAndSettle();
    await t.tap(find.text('The Path of Action'));
    await t.pumpAndSettle();
    expect(find.text('Chapters'), findsOneWidget);
    expect(find.text('The Path of Action'), findsNWidgets(2));
    expect(find.text('3.1'), findsOneWidget);
  });

  testWidgets('Sanskrit is open on a tablet, so no switch for it', (t) async {
    for (final (phone, shown) in [
      (Phone.normal, findsOneWidget),
      (Phone.tablet10, findsNothing),
    ]) {
      await startApp(
        t,
        phone,
        readerPrefs(mode: 'simple', lang: 'en', dark: false),
      );
      expect(find.text('Show full verse'), shown);
      await t.tap(find.byType(SettingsButton));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Advanced'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(find.text('Advanced'));
      await t.pumpAndSettle();
      expect(find.text('Always show the full Sanskrit'), shown);
    }
  });
}
