// Golden screenshots (D27): approved pictures of the key screens. Any change
// to how a screen looks, even one pixel, fails this test until the new
// pictures are approved and committed. CI then posts a before/after image
// of every changed screen on the pull request, so the change is seen.
//
// Matrix: Simple home, Full home and the verse screen in English, Hindi and
// Bengali, dark and light, on a small phone with big system text (360x640,
// font 1.3) and a normal phone (411x837); the same three at the biggest app
// text (1.75x); a very small phone (320x568), a very large phone (448x998)
// and 7 and 10 inch tablets in English dark and Bengali light; Read,
// Feelings and Settings; Welcome. Tablets held sideways (D109).
//
// Check:   flutter test --tags golden
// Approve: flutter test --tags golden --update-goldens   (then commit
//          test/goldens/, and say in the PR which change Nabarun approved)
@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/data/eighteen_days.dart';
import 'package:shashwat/widgets/language_picker.dart';

import 'support/ui_harness.dart';

Future<void> _snap(WidgetTester t, String name) async {
  await t.pumpAndSettle();
  await expectLater(
    find.byType(RepaintBoundary).first,
    matchesGoldenFile('goldens/$name.png'),
  );
}

Future<void> _openVerse(WidgetTester t) async {
  // On small phones the passage link is below the fold: scroll to it first,
  // or the tap misses and the golden shows the home screen instead (D44).
  final button = find.byKey(const ValueKey('daily-passage'));
  await t.ensureVisible(button);
  await t.pumpAndSettle();
  await t.tap(button);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  const langs = ['en', 'hi', 'bn'];

  // Simple home, Full home, verse screen: every language, theme and phone.
  for (final phone in [Phone.small, Phone.normal]) {
    for (final dark in [true, false]) {
      for (final lang in langs) {
        final tag = '$lang-${dark ? 'dark' : 'light'}-${phone.name}';
        testWidgets('simple $tag', (t) async {
          await startApp(
            t,
            phone,
            readerPrefs(mode: 'simple', lang: lang, dark: dark),
          );
          await _snap(t, 'simple-$tag');
        });
        testWidgets('full $tag', (t) async {
          await startApp(
            t,
            phone,
            readerPrefs(mode: 'full', lang: lang, dark: dark),
          );
          await _snap(t, 'full-$tag');
        });
        testWidgets('verse $tag', (t) async {
          await startApp(
            t,
            phone,
            readerPrefs(mode: 'full', lang: lang, dark: dark),
          );
          await _openVerse(t);
          await _snap(t, 'verse-$tag');
        });
      }
    }
  }

  // Biggest app text (1.75x) on the small phone with big system text.
  for (final lang in langs) {
    final tag = '$lang-dark-small-175x';
    testWidgets('simple $tag', (t) async {
      await startApp(
        t,
        Phone.small,
        readerPrefs(mode: 'simple', lang: lang, dark: true, textStep: 3),
      );
      await _snap(t, 'simple-$tag');
    });
    testWidgets('full $tag', (t) async {
      await startApp(
        t,
        Phone.small,
        readerPrefs(mode: 'full', lang: lang, dark: true, textStep: 3),
      );
      await _snap(t, 'full-$tag');
    });
    testWidgets('verse $tag', (t) async {
      await startApp(
        t,
        Phone.small,
        readerPrefs(mode: 'full', lang: lang, dark: true, textStep: 3),
      );
      await _openVerse(t);
      await _snap(t, 'verse-$tag');
    });
  }

  // Very small and very large phones, 7 and 10 inch tablets.
  for (final phone in Phone.others) {
    for (final (lang, dark) in [('en', true), ('bn', false)]) {
      final tag = '$lang-${dark ? 'dark' : 'light'}-${phone.name}';
      testWidgets('simple $tag', (t) async {
        await startApp(
          t,
          phone,
          readerPrefs(mode: 'simple', lang: lang, dark: dark),
        );
        await _snap(t, 'simple-$tag');
      });
      testWidgets('full $tag', (t) async {
        await startApp(
          t,
          phone,
          readerPrefs(mode: 'full', lang: lang, dark: dark),
        );
        await _snap(t, 'full-$tag');
      });
      testWidgets('verse $tag', (t) async {
        await startApp(
          t,
          phone,
          readerPrefs(mode: 'full', lang: lang, dark: dark),
        );
        await _openVerse(t);
        await _snap(t, 'verse-$tag');
      });
    }
  }

  // Read, Feelings and Settings.
  final others = [
    for (final lang in langs) (lang, true, Phone.small),
    ('en', false, Phone.normal),
  ];
  for (final (lang, dark, phone) in others) {
    final tag = '$lang-${dark ? 'dark' : 'light'}-${phone.name}';
    testWidgets('read $tag', (t) async {
      await startApp(
        t,
        phone,
        readerPrefs(mode: 'full', lang: lang, dark: dark),
      );
      await t.tap(find.byType(NavigationDestination).at(1));
      await t.pumpAndSettle();
      // Let the card's picture decode (D121).
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 500)));
      await _snap(t, 'read-$tag');
    });
    testWidgets('feelings $tag', (t) async {
      await startApp(
        t,
        phone,
        readerPrefs(mode: 'full', lang: lang, dark: dark),
      );
      await t.tap(find.byType(NavigationDestination).at(2));
      await _snap(t, 'feelings-$tag');
    });
    testWidgets('settings $tag', (t) async {
      await startApp(
        t,
        phone,
        readerPrefs(mode: 'full', lang: lang, dark: dark),
      );
      await t.tap(find.byType(SettingsButton));
      await _snap(t, 'settings-$tag');
    });
  }

  // Tablets held sideways: picture left, verse right, lists in two panes
  // (D109).
  for (final (phone, lang, dark) in [
    (Phone.wide10, 'en', false),
    (Phone.wide10, 'bn', true),
    (Phone.wide7, 'hi', false),
  ]) {
    final tag = '$lang-${dark ? 'dark' : 'light'}-${phone.name}';
    testWidgets('tablet screens $tag', (t) async {
      final full = readerPrefs(mode: 'full', lang: lang, dark: dark);
      // The pictures decode in real time.
      Future<void> snap(String name) async {
        await t.pumpAndSettle();
        await t.runAsync(
          () => Future.delayed(const Duration(milliseconds: 500)),
        );
        await _snap(t, '$name-$tag');
      }

      await startApp(t, phone, full);
      await snap('full');
      await t.tap(find.byIcon(Icons.menu_book_outlined).first);
      await snap('read');
      await t.tap(find.byIcon(Icons.favorite_border).first);
      await snap('feelings');
      await startApp(t, phone, full);
      await _openVerse(t);
      await snap('verse');
      await t.tap(find.byType(SettingsButton).last);
      await snap('settings');
      await startApp(
        t,
        phone,
        readerPrefs(mode: 'simple', lang: lang, dark: dark),
      );
      await snap('simple');
    });
  }

  // Welcome, at first launch.
  testWidgets('welcome dark small', (t) async {
    await startApp(t, Phone.small, {'theme': 'dark'});
    await _snap(t, 'welcome-en-dark-small');
  });
  testWidgets('welcome light normal', (t) async {
    await startApp(t, Phone.normal, {'theme': 'light'});
    await _snap(t, 'welcome-en-light-normal');
  });

  testWidgets('welcome bn dark normal', (t) async {
    await startApp(t, Phone.normal, {'theme': 'dark', 'language': 'bn'});
    await _snap(t, 'welcome-bn-dark-normal');
  });
  testWidgets('welcome light wide10', (t) async {
    await startApp(t, Phone.wide10, {'theme': 'light'});
    await _snap(t, 'welcome-en-light-wide10');
  });

  // One-time swipe hint (D30), at rest after its peek.
  testWidgets('swipe hint simple en dark small', (t) async {
    await startApp(t, Phone.small, {
      ...readerPrefs(mode: 'simple', lang: 'en', dark: true),
      'swipe_hint_seen': false,
    });
    // Let the picture decode, so the shot is the same alone or in the suite.
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 500)));
    await _snap(t, 'hint-simple-en-dark-small');
  });
  // The Gita in 18 days (D121): a day, all days, and the home button.
  for (final (mode, lang, dark) in [
    ('simple', 'en', true),
    ('full', 'bn', false),
  ]) {
    testWidgets('18 days $mode $lang', (t) async {
      await startApp(t, Phone.normal, {
        ...readerPrefs(mode: 'full', lang: lang, dark: dark),
        'mode': mode,
        'last_verse': '2.17',
        'days18_on': true,
        'days18_read': [for (var d = 1; d <= 3; d++) ...dayVerseIds(d), '4.7'],
      });
      Future<void> snap(String name) async {
        await t.pumpAndSettle();
        await t.runAsync(
          () => Future.delayed(const Duration(milliseconds: 500)),
        );
        await _snap(t, 'days-$name-$mode-$lang');
      }

      await snap('home');
      await t.tap(find.byKey(const ValueKey('day-button')));
      await snap('day');
      await t.tap(find.byKey(const ValueKey('days-all')));
      await snap('all');
    });
  }
  testWidgets('swipe hint verse bn light normal', (t) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'bn', dark: false),
      'swipe_hint_seen': false,
    });
    await _openVerse(t);
    // Let the picture decode, so the shot is the same alone or in the suite.
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 500)));
    await _snap(t, 'hint-verse-bn-light-normal');
  });

  // First-use hints (D41): bubble and ring under the header button. Taken
  // mid-pulse (fixed time), then the hint is left to time out.
  Future<void> hintSnap(WidgetTester t, String name) async {
    for (var i = 0; i < 11; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 500)));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    // The bubble lives in the app's overlay, above the page boundary.
    await expectLater(
      find.byType(Overlay).first,
      matchesGoldenFile('goldens/$name.png'),
    );
    for (var i = 0; i < 13; i++) {
      await t.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('text size hint simple bn dark small', (t) async {
    await startApp(t, Phone.small, {
      ...readerPrefs(mode: 'simple', lang: 'bn', dark: true),
      'hints_seen': <String>[],
      'opens': 1,
    });
    await hintSnap(t, 'hint-size-simple-bn-dark-small');
  });
  testWidgets('language hint full en light normal', (t) async {
    await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'full', lang: 'en', dark: false),
      'hints_seen': <String>[],
      'opens': 2,
    });
    await hintSnap(t, 'hint-language-full-en-light-normal');
  });
  testWidgets('language hint simple hi light tiny', (t) async {
    await startApp(t, Phone.tiny, {
      ...readerPrefs(mode: 'simple', lang: 'hi', dark: false),
      'hints_seen': <String>['textSize'],
      'opens': 2,
    });
    await hintSnap(t, 'hint-language-simple-hi-light-tiny');
  });
  // The Full view tip on day 3 (D120).
  for (final (lang, dark, phone) in [
    ('en', false, Phone.normal),
    ('bn', true, Phone.tiny),
  ]) {
    final name =
        'hint-full-view-simple-$lang-${dark ? 'dark' : 'light'}-${phone.name}';
    testWidgets(name, (t) async {
      await startApp(t, phone, {
        ...readerPrefs(mode: 'simple', lang: lang, dark: dark),
        'full_view_tip': true,
      });
      await hintSnap(t, name);
    });
  }
}
