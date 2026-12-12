import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/widgets/bleed.dart';
import '../support/ui_harness.dart';

Future<void> _shot(WidgetTester t, String name) async {
  // Let image decodes finish, then pump.
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      final img = e.widget as Image;
      await precacheImage(img.image, e);
    }
  });
  await t.pumpAndSettle();
  await expectLater(find.byType(WidgetsApp).first, matchesGoldenFile('out/$name.png'));
}

Future<void> _openVerse(WidgetTester t) async {
  final b = find.byKey(const ValueKey('daily-passage'));
  await t.ensureVisible(b);
  await t.pumpAndSettle();
  await t.tap(b);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);
  const dpr = 2.625;
  for (final on in [false, true]) {
    final tag = on ? 'after' : 'before';
    testWidgets('full en normal $tag', (t) async {
      Bleed.on = on; Bleed.simple = false;
      await startApp(t, Phone.normal, readerPrefs(mode: 'full', lang: 'en', dark: false), pixelRatio: dpr);
      await _openVerse(t);
      await _shot(t, 'full-en-light-normal-$tag');
    });
    testWidgets('simple bn normal $tag', (t) async {
      Bleed.on = on; Bleed.simple = true;
      await startApp(t, Phone.normal, readerPrefs(mode: 'simple', lang: 'bn', dark: true), pixelRatio: dpr);
      await _shot(t, 'simple-bn-dark-normal-$tag');
    });
    testWidgets('simple bn small 175 $tag', (t) async {
      Bleed.on = on; Bleed.simple = true;
      await startApp(t, Phone.small, readerPrefs(mode: 'simple', lang: 'bn', dark: false, textStep: 3), pixelRatio: 2.0);
      await _shot(t, 'simple-bn-light-small175-$tag');
    });
  }
}
