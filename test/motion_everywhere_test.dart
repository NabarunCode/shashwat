// Motion on every verse screen (Nabarun, 19 Dec 2026, code 36): "laid on
// top" (D81) reached Simple and the Full verse screen, but Full's Daily
// verse still slid its card out and left half the screen empty, and the
// speed guard only checked the two screens that had it. This walks every
// screen where verses swipe (the screen map's ways in, plus both homes)
// in all three languages and fails if one of them does not lay the next
// verse over the last, or if its meaning does not light up the word
// Listen is reading (D82).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/audio/word_times.dart';
import 'package:shashwat/widgets/spoken_text.dart';
import 'package:shashwat/widgets/swipe_effect.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'screen_map_test.dart' show Entry, fullEntries, simpleEntries;
import 'support/ui_harness.dart';

/// Every screen where verses swipe: the two homes and every way in.
final screens = <(String, String, Entry?)>[
  ('simple', 'Simple home', null),
  ('full', 'Full Daily verse', null),
  for (final e in fullEntries) ('full', 'Full ${e.name}', e),
  for (final e in simpleEntries) ('simple', 'Simple ${e.name}', e),
];

/// The left edge of each verse page on screen, after its slide transform.
List<double> _pageEdges(WidgetTester t) {
  final pages = find.byType(SwipePageEffect);
  return [
    for (var i = 0; i < pages.evaluate().length; i++)
      t
          .getTopLeft(
            find
                .descendant(of: pages.at(i), matching: find.byType(ClipRect))
                .first,
          )
          .dx,
  ]..sort();
}

/// Holds a drag of [dx] pixels on the verse and returns the page edges.
Future<List<double>> _holdDrag(WidgetTester t, double dx) async {
  final w = Phone.normal.size.width;
  final g = await t.startGesture(Offset(w / 2, 450));
  for (var i = 0; i < 8; i++) {
    await g.moveBy(Offset(dx / 8, 0));
    await t.pump(const Duration(milliseconds: 16));
  }
  final edges = _pageEdges(t);
  await g.moveBy(Offset(-dx, 0)); // back where it started: no step
  await t.pump(const Duration(milliseconds: 16));
  await g.up();
  await t.pumpAndSettle();
  return edges;
}

void main() {
  setUpAll(loadAppFonts);

  for (final lang in ['en', 'hi', 'bn']) {
    for (final (mode, name, entry) in screens) {
      testWidgets('$name $lang: the next verse is laid over the last (D81)', (
        t,
      ) async {
        await startApp(
          t,
          Phone.normal,
          // Two favourites, so the Favourites list has a verse to swipe to.
          {
            ...readerPrefs(mode: mode, lang: lang, dark: true),
            'favourites': ['2.47', '2.48'],
          },
        );
        await entry?.go(t);
        final w = Phone.normal.size.width;
        // Towards the next verse; at the end of a list, towards the last.
        var edges = await _holdDrag(t, -120);
        if (edges.length < 2) edges = await _holdDrag(t, 120);
        expect(
          edges.length,
          2,
          reason:
              '$name: both verses should be on screen mid-swipe, '
              'each wrapped in SwipePageEffect',
        );
        final (under, over) = (edges.first, edges.last);
        final travel = w - over;
        expect(over, inExclusiveRange(w / 2, w), reason: '$name: top sheet');
        // The verse underneath moves a quarter as far (it used to slide
        // away with the finger, leaving an empty screen behind it).
        expect(
          under.abs(),
          lessThan(travel * 0.4),
          reason: '$name: the verse underneath should stay mostly put',
        );
      });

      testWidgets('$name $lang: the word being read lights up (D82)', (
        t,
      ) async {
        final tmp = Directory.systemTemp.createTempSync('motion');
        addTearDown(() => tmp.deleteSync(recursive: true));
        final listen = ListenController(
          store: AudioStore(
            root: tmp,
            fetcher: FakeFetcher(serverFiles(const [])),
          ),
          backend: FakeBackend(),
          chapterVerseIds: (_) => const [],
        );
        addTearDown(listen.dispose);
        await startApp(
          t,
          Phone.normal,
          readerPrefs(mode: mode, lang: lang, dark: true),
          listen: listen,
        );
        await entry?.go(t);
        final texts = find.byType(SpokenText).hitTestable();
        expect(texts, findsWidgets, reason: '$name: meaning is SpokenText');
        final text = t.widget<SpokenText>(texts.first);
        final piece = text.pieces.firstWhere((p) => p.plains != null);
        final id = piece.plains!.keys.first;
        // The last word: never part of a speaker line shown apart.
        final last = piece.plains![id]!.trim().split(RegExp(r'\s+')).length - 1;
        listen.spokenWord.value = SpokenWord(id, lang, last);
        await t.pump(const Duration(milliseconds: 200));
        expect(
          text.debugRange(SpokenWord(id, lang, last)),
          isNotNull,
          reason: '$name: the shown meaning should match the read words',
        );
        expect(
          find.byWidgetPredicate((w) => w.runtimeType.toString() == '_Marked'),
          findsOneWidget,
          reason: '$name: no word lit while Listen reads $id',
        );
        listen.spokenWord.value = null;
        await t.pump();
      });
    }
  }
}
