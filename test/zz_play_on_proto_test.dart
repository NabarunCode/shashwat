import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/widgets/play_on.dart';
import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

const his = Phone('his', Size(393, 800), 1.3);

void main() {
  for (final (name, mode, lang, dark, after, pm, sheet) in [
    ('1-simple-en-dark-before', 'simple', 'en', true, false, 0, false),
    ('1-simple-en-dark-after', 'simple', 'en', true, true, 1, false),
    ('2-full-en-light-before', 'full', 'en', false, false, 0, false),
    ('2-full-en-light-after', 'full', 'en', false, true, 2, false),
    ('3-simple-bn-light-before', 'simple', 'bn', false, false, 0, false),
    ('3-simple-bn-light-after', 'simple', 'bn', false, true, 2, true),
  ]) {
    testWidgets(name, (t) async {
      await loadAppFonts();
      PlayOnProto.on = after;
      PlayOnProto.mode = pm;
      final tmp = Directory.systemTemp.createTempSync('po');
      final listen = ListenController(
        store: AudioStore(
          root: tmp,
          fetcher: FakeFetcher(serverFiles([
            for (final v in ['2.47', '2.58', '2.17'])
              for (final s in ['sa-spoken', lang]) '$s/02/$v.opus',
          ])),
        ),
        backend: FakeBackend(verseLength: const Duration(seconds: 30)),
        chapterVerseIds: (_) => ['2.17', '2.47', '2.58'],
      );
      await startApp(t, his, readerPrefs(mode: mode, lang: lang, dark: dark),
          pixelRatio: 2, listen: listen);
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('listen-button')).first);
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      for (var i = 0; i < 20 && listen.status != ListenStatus.playing; i++) {
        await t.pump(const Duration(milliseconds: 200));
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      }
      await t.pump(const Duration(milliseconds: 200));
      await t.pump(const Duration(milliseconds: 400));
      if (sheet) {
        await t.tap(find.byKey(const ValueKey('play-on-row')));
        for (var i = 0; i < 10; i++) { await t.pump(const Duration(milliseconds: 100)); }
        print('SHEET ${find.byType(BottomSheet).evaluate().length}');
      }
      if (sheet) {
        final base = t.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
        await t.runAsync(() async {
          final img = await base.toImage(pixelRatio: 2);
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          File('build/proto/$name-base.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }
      final b = t.renderObject<RenderRepaintBoundary>(sheet ? find.ancestor(of: find.byType(BottomSheet), matching: find.byType(RepaintBoundary)).last : find.byType(RepaintBoundary).first);
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory('build/proto').createSync(recursive: true);
        File('build/proto/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
      await listen.stop();
      tmp.deleteSync(recursive: true);
    });
  }
}
