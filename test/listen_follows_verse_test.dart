// Listen belongs to the verse on screen (D31, D47), in both views. Code 26
// review: in Full view's Verse of the day, Next, Previous, a swipe or the
// Today button left the old verse playing under the new card, with the new
// card's button saying "Listen". Simple view and the verse screen stop it.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/screens/simple_home.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/listen_button.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

String _file(String dir, String id) =>
    '$dir/${id.split('.').first.padLeft(2, '0')}/$id.opus';

FakeFetcher? _lastFetcher;

Future<ListenController> _start(
  WidgetTester t,
  String mode, {
  bool? playsOn,
  Duration verseLength = const Duration(seconds: 30),
}) async {
  t.view.physicalSize = Phone.normal.size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    'swipe_hint_seen': true,
    ...readerPrefs(mode: mode, lang: 'en', dark: false),
    'listen_continuously': ?playsOn,
    // The one-time reset (D99) has run.
    'listen_on_reset': true,
  });
  final state = AppState(
    await SharedPreferences.getInstance(),
    clock: () => DateTime(2026, 12, 13, 9),
  );
  final tmp = Directory.systemTemp.createTempSync('listen-follows');
  addTearDown(() => tmp.deleteSync(recursive: true));
  final fetcher = _lastFetcher = FakeFetcher(
    serverFiles([
      for (final v in realLibrary.verses) ...[
        _file('sa-spoken', v.id),
        _file('en', v.id),
      ],
    ]),
  );
  final listen = ListenController(
    store: AudioStore(root: tmp, fetcher: fetcher),
    backend: FakeBackend(verseLength: verseLength),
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
  // With "Listen continuously" off, the daily verse plays one verse and a
  // move stops it; with it on (D101), Listen plays on from the verse moved
  // to, like a chapter.
  for (final e in steps.entries) {
    testWidgets('Full Verse of the day, switch off: ${e.key} stops Listen', (
      t,
    ) async {
      final listen = await _start(t, 'full', playsOn: false);
      await _play(t, listen);
      await e.value(t);
      expect(listen.status, ListenStatus.idle);
    });
  }

  testWidgets('Full Verse of the day, switch on: Next plays on there (D101)', (
    t,
  ) async {
    final listen = await _start(t, 'full');
    await _play(t, listen);
    final before = listen.activeKey;
    expect(listen.timerOnly, isTrue);
    final next = find.byKey(const ValueKey('daily-next'));
    await t.ensureVisible(next);
    await t.pumpAndSettle();
    // Tapped in real time, so the new verse's download runs for real.
    await t.runAsync(() async {
      await t.tap(next);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    for (var i = 0; i < 30 && listen.activeKey == before; i++) {
      await t.pump(const Duration(milliseconds: 100));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
    }
    expect(listen.activeKey, isNot(before));
    expect(listen.status, isNot(ListenStatus.idle));
    expect(listen.timerOnly, isTrue);
    await t.runAsync(listen.stop);
    // The new verse's 8 s read timer (D77) runs out.
    await t.pump(const Duration(seconds: 9));
  });

  testWidgets('Full Verse of the day: fetches the next 3 daily verses ahead '
      '(D101)', (t) async {
    final listen = await _start(t, 'full');
    await _play(t, listen);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 800)),
    );
    final now = DateTime(2026, 12, 13, 9);
    final ahead = [
      for (var o = 1; o <= 3; o++)
        realLibrary.groupOf(realLibrary.today(now, offset: o)).last.id,
    ];
    final asked = _lastFetcher!.asked.join(' ');
    for (final id in ahead) {
      expect(asked, contains('/$id.opus'), reason: 'next daily verse $id');
    }
    await t.runAsync(listen.stop);
  });

  // His find on code 48 (D111): after the timer ran out at the end of a
  // verse, Listen read the same verse again. Both views go on to the next.
  for (final mode in ['simple', 'full']) {
    testWidgets('$mode: Listen after the timer ran out plays the next verse '
        '(D111)', (t) async {
      final listen = await _start(
        t,
        mode,
        verseLength: const Duration(milliseconds: 600),
      );
      String shown() => t
          .widgetList<ListenButton>(find.byType(ListenButton))
          .last
          .group
          .first
          .id;
      final first = shown();
      await _play(t, listen);
      // Today's verse has its 5 minutes; another verse gets a timer from
      // the moon.
      if (listen.timerLeft == null) {
        listen.setTimer(const Duration(minutes: 15));
      }
      final minutes = listen.timerChoice;
      listen.debugTimeUp();
      for (var i = 0; i < 60 && listen.status != ListenStatus.idle; i++) {
        await t.pump(const Duration(milliseconds: 100));
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      expect(listen.status, ListenStatus.idle);
      await t.pump(const Duration(seconds: 4));
      // Still on the verse that finished.
      expect(shown(), first);
      await _play(t, listen);
      await t.pumpAndSettle();
      expect(listen.activeKey, isNot(first));
      expect(shown(), listen.activeKey);
      expect(listen.timerChoice, minutes);
      await t.runAsync(listen.stop);
      await t.pump(const Duration(seconds: 9));
    });
  }

  // With "Listen continuously" switched off (on by default since D98).
  testWidgets('Simple home: Next stops Listen (the reference)', (t) async {
    final listen = await _start(t, 'simple', playsOn: false);
    await _play(t, listen);
    await _tap(t, find.byType(BigButton).last);
    expect(listen.status, ListenStatus.idle);
  });

  // Previous and Next on the phone's player, a headset or the lock screen
  // (D92): the page follows, with the app on screen or behind another one,
  // and Listen never goes idle, or Android would take its player away.
  final screens = <String, (String, Future<void> Function(WidgetTester))>{
    'Simple home': ('simple', (t) async {}),
    'Full Verse of the day': ('full', (t) async {}),
    'Full verse screen': (
      'full',
      (t) async {
        await t.tap(find.byIcon(Icons.menu_book_outlined).last);
        await t.pumpAndSettle();
        await t.tap(find.byIcon(Icons.bookmark_outline));
        await t.pumpAndSettle();
        expect(find.byType(VerseScreen), findsOneWidget);
      },
    ),
  };
  for (final MapEntry(key: name, value: (mode, open)) in screens.entries) {
    for (final away in [false, true]) {
      testWidgets('$name: the player\'s Next and Previous turn the page'
          '${away ? ' behind another app' : ''}', (t) async {
        final listen = await _start(t, mode);
        await open(t);
        await _play(t, listen);
        if (away) {
          for (final s in [
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
          ]) {
            t.binding.handleAppLifecycleStateChanged(s);
          }
          addTearDown(
            () => t.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.resumed,
            ),
          );
        }
        var idle = false;
        listen.addListener(() => idle |= listen.status == ListenStatus.idle);
        Future<void> skip(int by) async {
          await t.runAsync(() async {
            unawaited(listen.skip(by));
            await Future<void>.delayed(const Duration(milliseconds: 300));
          });
          await t.pumpAndSettle();
        }

        // The button of the page on screen, which must be the one playing.
        String shown() => t
            .widgetList<ListenButton>(find.byType(ListenButton))
            .last
            .group
            .first
            .id;
        final first = shown();
        final seen = {first};
        for (var i = 0; i < 3; i++) {
          await skip(1);
          expect(shown(), listen.activeKey);
          expect(listen.status, ListenStatus.playing);
          // More than one verse on the page: go on to its last.
          final group = t
              .widgetList<ListenButton>(find.byType(ListenButton))
              .last
              .group;
          for (final v in group.skip(1)) {
            await skip(1);
            expect(listen.currentVerseId, v.id);
            expect(shown(), listen.activeKey);
          }
          seen.add(shown());
        }
        expect(seen, hasLength(4));
        while (shown() != first) {
          await skip(-1);
          expect(seen, contains(shown()));
          expect(shown(), listen.activeKey);
        }
        expect(idle, isFalse);
        expect(t.takeException(), isNull);
        await t.runAsync(listen.stop);
      });
    }
  }
}
