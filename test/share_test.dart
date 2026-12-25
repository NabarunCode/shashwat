// Share as a picture (D60): the button sits beside the star on the verse
// heading in both views, and makes a 1080 x 1920 PNG (9:16, D69) with the
// picture running edge to edge across the top.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/verse_library.dart';
import 'package:shashwat/share/share_card.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/reading_controls.dart';

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
    );
  }
  await loader.load();
}

void main() {
  final library = VerseLibrary.parse(File('data/gita.json').readAsStringSync());

  setUpAll(() async {
    await _font('Gotu', ['assets/fonts/Gotu-Regular.ttf']);
    await _font('Hind', [
      'assets/fonts/Hind-Regular.ttf',
      'assets/fonts/Hind-SemiBold.ttf',
      'assets/fonts/Hind-Bold.ttf',
    ]);
    await _font('HindSiliguri', [
      'assets/fonts/HindSiliguri-Regular.ttf',
      'assets/fonts/HindSiliguri-SemiBold.ttf',
      'assets/fonts/HindSiliguri-Bold.ttf',
    ]);
  });

  test('card text: meaning, script and title follow the language', () {
    final v = library.byId('2.47')!;
    final en = shareCardFor([v], ContentLanguage.en);
    expect(en.title, 'Bhagavad Gita 2.47');
    expect(en.meaning, v.translations['en']!['plain']);
    expect(en.sanskrit, v.devanagari);
    expect(en.picture, 'assets/cards/2.47.webp');
    final bn = shareCardFor([v], ContentLanguage.bn);
    expect(bn.title, 'গীতা ২.৪৭');
    expect(bn.meaning, v.translations['bn']!['plain']);
    expect(bn.sanskrit, v.bengali);
    // A verse without its own card carries its chapter mural.
    expect(
      shareCardFor([library.byId('2.49')!], ContentLanguage.en).picture,
      startsWith('assets/murals/'),
    );
  });

  // D110: who gets the picture can find the app, in the reader's language,
  // and the link carries nothing that tracks.
  test('the message names the verse and links to the app', () {
    final v = library.byId('2.47')!;
    String caption(ContentLanguage l) => shareCaption(shareCardFor([v], l), l);
    const link =
        'https://play.google.com/store/apps/details?id=in.shashwat.gita';
    expect(
      caption(ContentLanguage.en),
      'Bhagavad Gita 2.47\nRead it in the Shashwat app:\n$link',
    );
    expect(
      caption(ContentLanguage.hi),
      'भगवद्गीता 2.47\nशाश्वत ऐप में पढ़ें:\n$link',
    );
    expect(
      caption(ContentLanguage.bn),
      'গীতা ২.৪৭\nশাশ্বত অ্যাপে পড়ুন:\n$link',
    );
  });

  for (final (mode, lang) in [('simple', 'en'), ('full', 'bn')]) {
    testWidgets('share from the $mode verse heading ($lang)', (t) async {
      t.view.physicalSize = const Size(390, 844) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({
        'mode': mode,
        'language': lang,
        'last_verse': '2.47',
        // Simple view already opened today (D76).
        'simple_day': '2026-12-13',
        'first_launch': '2026-12-01',
        'swipe_hint_seen': true,
        'hints_seen': ['language', 'textSize'],
      });
      final state = AppState(
        await SharedPreferences.getInstance(),
        clock: () => DateTime(2026, 12, 13, 9),
      );
      Uint8List? sent;
      String? caption;
      ShareVerseButton.sender = (png, text) async {
        sent = png;
        caption = text;
      };
      addTearDown(() => ShareVerseButton.sender = sharePng);
      await t.pumpWidget(ShashwatApp(state: state, library: library));
      await t.pumpAndSettle();
      final button = find.byKey(const ValueKey('share-verse'));
      expect(button, findsOneWidget);
      // Same row as the star, same 48 dp tap target.
      final star = find.byIcon(Icons.star_outline_rounded);
      expect(t.getCenter(button).dy, closeTo(t.getCenter(star.first).dy, 1));
      expect(t.getSize(button).height, greaterThanOrEqualTo(48));
      await t.tap(button);
      for (var i = 0; i < 40 && sent == null; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await t.pump();
      }
      expect(sent, isNotNull);
      // Simple reopens at 2.47; Full shows the Daily verse.
      expect(
        caption,
        lang == 'bn' ? startsWith('গীতা ') : startsWith('Bhagavad Gita 2.47\n'),
      );
      expect(caption, endsWith('\n$playStoreLink'));
      final image = await t.runAsync(() async {
        final codec = await ui.instantiateImageCodec(sent!);
        return (await codec.getNextFrame()).image;
      });
      expect(image!.width, 1080);
      expect(image.height, 1920);
      Directory('build/samples').createSync(recursive: true);
      File('build/samples/share-$mode-$lang.png').writeAsBytesSync(sent!);
      await t.pumpAndSettle();
    });
  }

  // Every verse and group in all three languages: the meaning steps down so
  // the card stays 9:16; on 18 Dec five of the longest groups grew, and none
  // past 2300 px (tallest 2202). Measured with the same fonts the app bundles.
  testWidgets('every verse fits 9:16 or grows a little (D69)', (t) async {
    final seen = <String>{};
    final grown = <String>[];
    var tallest = 0.0;
    for (final v in library.verses) {
      final group = library.groupOf(v);
      if (!seen.add(group.first.id)) continue;
      for (final lang in ContentLanguage.values) {
        final card = shareCardFor(group, lang);
        await t.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: 0,
                maxWidth: ShareCard.width,
                minHeight: 0,
                maxHeight: 6000,
                child: card,
              ),
            ),
          ),
        );
        final h = t.getSize(find.byType(ShareCard)).height;
        // The name shares the verse number's row (D110): one line, no wrap,
        // and inside the middle 4:5 that a trimmed preview keeps.
        final titleBox = t.getRect(find.text(card.title));
        final nameBox = t.getRect(find.text(card.appName));
        expect(titleBox.height, lessThan(32), reason: card.title);
        expect(nameBox.center.dy, closeTo(titleBox.center.dy, 2));
        final trimmed = ShareCard.width * 5 / 4;
        expect(nameBox.top, greaterThan((h - trimmed) / 2), reason: card.title);
        expect(nameBox.bottom, lessThan((h + trimmed) / 2));
        expect(h, greaterThanOrEqualTo(ShareCard.height));
        if (h > ShareCard.height) grown.add('${group.first.id} ${lang.name}');
        if (h > tallest) tallest = h;
      }
    }
    // ignore: avoid_print
    print(
      'share cards taller than 9:16: ${grown.length} ($grown), '
      'tallest ${tallest * 2} px',
    );
    expect(tallest * 2, lessThanOrEqualTo(2300));
    expect(grown.length, lessThanOrEqualTo(6));
  });
}
