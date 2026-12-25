@Tags(['golden'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/audio/audio_config.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/state/app_state.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

/// Audio that never finishes downloading: 65% of the page has arrived.
class _HalfwayFetcher implements AudioFetcher {
  @override
  Future<List<int>> get(String path, {void Function(int received)? onBytes}) {
    if (path == audioList) {
      return Future.value(
        utf8.encode(
          jsonEncode({
            'files': {
              'sa-spoken/02/2.47.opus': [70000, 'x'],
              'bn/02/2.47.opus': [70000, 'x'],
            },
          }),
        ),
      );
    }
    onBytes?.call(path.startsWith('sa') ? 70000 : 21000);
    return Completer<List<int>>().future;
  }
}

/// The Listen button while audio downloads and while it plays (D47, UX-02).
void main() {
  for (final (phase, lang, dark) in [
    ('loading', 'bn', false),
    ('playing', 'en', true),
    ('paused', 'bn', false),
  ]) {
    final name = 'listen-$phase-$lang-${dark ? 'dark' : 'light'}-normal';
    testWidgets(name, (t) async {
      await loadAppFonts();
      t.view.physicalSize = Phone.normal.size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({
        'swipe_hint_seen': true,
        ...readerPrefs(mode: 'simple', lang: lang, dark: dark),
      });
      final state = AppState(
        await SharedPreferences.getInstance(),
        clock: () => DateTime(2026, 12, 13, 9),
      );
      final tmp = Directory.systemTemp.createTempSync('listen-golden');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final listen = ListenController(
        store: AudioStore(
          root: tmp,
          fetcher: phase == 'loading'
              ? _HalfwayFetcher()
              : FakeFetcher(
                  serverFiles(['sa-spoken/02/2.47.opus', '$lang/02/2.47.opus']),
                ),
        ),
        backend: FakeBackend(verseLength: const Duration(seconds: 30)),
        chapterVerseIds: (_) => ['2.47'],
      );
      await t.pumpWidget(
        ShashwatApp(state: state, library: realLibrary, listen: listen),
      );
      await t.pumpAndSettle();
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('listen-button')).first);
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 200));
        final ready = phase == 'loading'
            ? (listen.loadProgress ?? 0) > 0.6
            : listen.status == ListenStatus.playing;
        if (ready && phase == 'paused') await listen.pause();
        if (ready) break;
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
      }
      // Let colour changes on the button finish.
      await t.pump(const Duration(milliseconds: 200));
      await t.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byType(RepaintBoundary).first,
        matchesGoldenFile('goldens/$name.png'),
      );
      await listen.stop();
    });
  }
}
