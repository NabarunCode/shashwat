// Share as a picture (D57): the button sits beside the star on the verse
// heading in both views, and makes a 1080 px wide PNG with the picture.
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

  for (final (mode, lang) in [('simple', 'en'), ('full', 'bn')]) {
    testWidgets('share from the $mode verse heading ($lang)', (t) async {
      t.view.physicalSize = const Size(390, 844) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({
        'mode': mode,
        'language': lang,
        'last_verse': '2.47',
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
        lang == 'bn' ? startsWith('গীতা ') : 'Bhagavad Gita 2.47',
      );
      final image = await t.runAsync(() async {
        final codec = await ui.instantiateImageCodec(sent!);
        return (await codec.getNextFrame()).image;
      });
      expect(image!.width, 1080);
      expect(image.height, inInclusiveRange(900, 1500));
      Directory('build/samples').createSync(recursive: true);
      File('build/samples/share-$mode-$lang.png').writeAsBytesSync(sent!);
      await t.pumpAndSettle();
    });
  }
}
