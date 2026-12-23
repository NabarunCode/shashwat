import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/screens/read_screen.dart';
import 'package:shashwat/screens/settings_screen.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/widgets/play_on.dart';
import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

const his = Phone('his', Size(393, 800), 1.3);

Future<void> snap(WidgetTester t, String name) async {
  final b = t.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory('build/proto2').createSync(recursive: true);
    File('build/proto2/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  for (final after in [false, true]) {
    final tag = after ? 'after' : 'before';
    testWidgets('1-verse-$tag', (t) async {
      await loadAppFonts();
      PlayOnProto.on = after;
      final tmp = Directory.systemTemp.createTempSync('po');
      final listen = ListenController(
        store: AudioStore(root: tmp, fetcher: FakeFetcher(serverFiles([
          for (final s in ['sa-spoken', 'en']) '$s/02/2.47.opus',
        ]))),
        backend: FakeBackend(verseLength: const Duration(seconds: 30)),
        chapterVerseIds: (_) => ['2.47'],
      );
      await startApp(t, Phone.small, readerPrefs(mode: 'full', lang: 'en', dark: true),
          pixelRatio: 2, listen: listen);
      await t.tap(find.text('Read').last);
      await t.pumpAndSettle();
      final ctx = t.element(find.byType(Scaffold).last);
      openVerse(ctx, realLibrary.byId('2.47')!);
      await t.pumpAndSettle();
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('listen-button')).last);
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      for (var i = 0; i < 20 && listen.status != ListenStatus.playing; i++) {
        await t.pump(const Duration(milliseconds: 200));
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      }
      await settle(t);
      await snap(t, '1-verse-$tag');
      await listen.stop();
      tmp.deleteSync(recursive: true);
    });
    testWidgets('4-simple-$tag', (t) async {
      await loadAppFonts();
      PlayOnProto.on = after;
      final tmp = Directory.systemTemp.createTempSync('po');
      final listen = ListenController(
        store: AudioStore(root: tmp, fetcher: FakeFetcher(serverFiles([
          for (final s in ['sa-spoken', 'en']) '$s/02/2.47.opus',
        ]))),
        backend: FakeBackend(verseLength: const Duration(seconds: 30)),
        chapterVerseIds: (_) => ['2.47'],
      );
      await startApp(t, Phone.small, readerPrefs(mode: 'simple', lang: 'en', dark: false),
          pixelRatio: 2, listen: listen);
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('listen-button')).last);
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      for (var i = 0; i < 20 && listen.status != ListenStatus.playing; i++) {
        await t.pump(const Duration(milliseconds: 200));
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      }
      await settle(t);
      if (after) {
        await t.tap(find.byKey(const ValueKey('sleep-timer')));
        await settle(t);
        final sh = t.renderObject<RenderRepaintBoundary>(find.ancestor(of: find.byType(BottomSheet), matching: find.byType(RepaintBoundary)).last);
        await t.runAsync(() async {
          final img = await sh.toImage(pixelRatio: 2);
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          File('build/proto2/5-sheet-top.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        });
        await snap(t, '5-sheet-base');
        Navigator.of(t.element(find.byType(BottomSheet))).pop();
        await settle(t);
      }
      await snap(t, '4-simple-$tag');
      await listen.stop();
      tmp.deleteSync(recursive: true);
    });
    testWidgets('2-chapter-$tag', (t) async {
      await loadAppFonts();
      PlayOnProto.chapterButton = after;
      await startApp(t, his, readerPrefs(mode: 'simple', lang: 'en', dark: false)..['reading_path'] = 'wisdom',
          pixelRatio: 2);
      final ctx = t.element(find.byType(Scaffold).first);
      Navigator.of(ctx).push(MaterialPageRoute<void>(
          builder: (_) => ChapterScreen(chapter: realLibrary.chapter(2)!)));
      await t.pumpAndSettle();
      await snap(t, '2-chapter-$tag');
    });
    testWidgets('3-settings-$tag', (t) async {
      await loadAppFonts();
      PlayOnProto.settingsSwitch = after;
      await startApp(t, his, readerPrefs(mode: 'full', lang: 'en', dark: true), pixelRatio: 2);
      final ctx = t.element(find.byType(Scaffold).first);
      Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.byKey(const ValueKey('audio-settings')), 200,
          scrollable: find.byType(Scrollable).first);
      await t.drag(find.byType(Scrollable).first, const Offset(0, 260));
      await t.pumpAndSettle();
      await snap(t, '3-settings-$tag');
    });
  }
}
