// Listen belongs to the verse on screen (D31, D47), in both views. Code 26
// review: in Full view's Verse of the day, Next, Previous, a swipe or the
// Today button left the old verse playing under the new card, with the new
// card's button saying "Listen". Simple view and the verse screen stop it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/state/app_state.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

String _file(String dir, String id) =>
    '$dir/${id.split('.').first.padLeft(2, '0')}/$id.opus';

Future<ListenController> _start(WidgetTester t, String mode) async {
  t.view.physicalSize = Phone.normal.size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    'swipe_hint_seen': true,
    ...readerPrefs(mode: mode, lang: 'en', dark: false),
  });
  final state = AppState(
    await SharedPreferences.getInstance(),
    clock: () => DateTime(2026, 12, 13, 9),
  );
  final tmp = Directory.systemTemp.createTempSync('listen-follows');
  addTearDown(() => tmp.deleteSync(recursive: true));
  final listen = ListenController(
    store: AudioStore(
      root: tmp,
      fetcher: FakeFetcher(
        serverFiles([
          for (final v in realLibrary.verses) ...[
            _file('sa-spoken', v.id),
            _file('en', v.id),
          ],
        ]),
      ),
    ),
    backend: FakeBackend(verseLength: const Duration(seconds: 30)),
    chapterVerseIds: (_) => const [],
  );
  addTearDown(listen.stop);
  await t.pumpWidget(
    ShashwatApp(state: state, library: realLibrary, listen: listen),
  );
  await t.pumpAndSettle();
  return listen;
}

Future<void> _play(WidgetTester t, ListenController listen) async {
  final button = find.byKey(const ValueKey('listen-button')).first;
  await t.ensureVisible(button);
  await t.pumpAndSettle();
  await t.runAsync(() async {
    await t.tap(button);
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  for (var i = 0; i < 30 && listen.status != ListenStatus.playing; i++) {
    await t.pump(const Duration(milliseconds: 100));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
  }
  expect(listen.status, ListenStatus.playing);
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  final steps = <String, Future<void> Function(WidgetTester)>{
    'Next': (t) => _tap(t, find.byKey(const ValueKey('daily-next'))),
    'Previous': (t) => _tap(t, find.byKey(const ValueKey('daily-previous'))),
    'a swipe': (t) async {
      final size = t.view.physicalSize / t.view.devicePixelRatio;
      await t.flingFrom(
        Offset(size.width * 0.7, size.height * 0.4),
        const Offset(-220, 0),
        1200,
      );
      await t.pumpAndSettle();
    },
  };
  for (final e in steps.entries) {
    testWidgets('Full Verse of the day: ${e.key} stops Listen', (t) async {
      final listen = await _start(t, 'full');
      await _play(t, listen);
      await e.value(t);
      expect(listen.status, ListenStatus.idle);
    });
  }

  testWidgets('Full Verse of the day: Today button stops Listen', (t) async {
    final listen = await _start(t, 'full');
    await _tap(t, find.byKey(const ValueKey('daily-next')));
    await _play(t, listen);
    await _tap(t, find.byKey(const ValueKey('daily-today')));
    expect(listen.status, ListenStatus.idle);
  });

  testWidgets('Simple home: Next stops Listen (the reference)', (t) async {
    final listen = await _start(t, 'simple');
    await _play(t, listen);
    await _tap(t, find.byType(BigButton).last);
    expect(listen.status, ListenStatus.idle);
  });
}
