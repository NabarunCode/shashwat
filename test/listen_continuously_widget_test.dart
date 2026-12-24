// D93 on screen: the Listen button while it plays on (time left, the
// session bar, the moon and its sheet), and "Listen to this chapter".
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/screens/read_screen.dart';
import 'package:shashwat/screens/verse_screen.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/widgets/first_use_hints.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import 'support/ui_harness.dart';

void main() {
  ListenController controllerFor(Directory tmp, List<String> ids) =>
      ListenController(
        store: AudioStore(
          root: tmp,
          fetcher: FakeFetcher(
            serverFiles([
              for (final id in ids) ...[
                verseFile('sa-spoken', id),
                verseFile('en', id),
              ],
            ]),
          ),
        ),
        backend: FakeBackend(verseLength: const Duration(seconds: 20)),
        chapterVerseIds: (_) => ids,
      );

  Future<void> untilPlayingOn(WidgetTester t, ListenController l) async {
    for (var i = 0; i < 40 && !l.playingOn; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pump(const Duration(milliseconds: 300));
  }

  testWidgets('playing on: time left, the moon and its sheet', (t) async {
    await loadAppFonts();
    final tmp = Directory.systemTemp.createTempSync('playon-w');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final listen = controllerFor(tmp, ['2.47', '2.48', '2.49']);
    await startApp(t, Phone.small, {
      ...readerPrefs(mode: 'simple', lang: 'en', dark: false),
      'listen_continuously': true,
    }, listen: listen);
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('listen-button')).last);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await untilPlayingOn(t, listen);
    expect(listen.playingOn, isTrue);
    expect(find.byKey(const ValueKey('sleep-timer')), findsOneWidget);
    expect(find.byKey(const ValueKey('session-progress')), findsOneWidget);
    expect(find.textContaining(' min'), findsWidgets);
    // Both parts are full-size targets.
    expect(
      t.getSize(find.byKey(const ValueKey('sleep-timer'))).height,
      greaterThanOrEqualTo(48),
    );
    await t.tap(find.byKey(const ValueKey('sleep-timer')));
    await t.pumpAndSettle();
    expect(find.text('When should Listen stop?'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('stop-30')));
    await t.pumpAndSettle();
    expect(find.text('When should Listen stop?'), findsNothing);
    expect(listen.timerChoice, 30);
    expect(find.text('30 min'), findsOneWidget);
    // The phone's Back closes the sheet only: the verse stays, Listen plays
    // on and the timer is kept (release check, 23 Dec).
    await t.tap(find.byKey(const ValueKey('sleep-timer')));
    await t.pumpAndSettle();
    expect(find.text('When should Listen stop?'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('When should Listen stop?'), findsNothing);
    expect(find.byKey(const ValueKey('sleep-timer')), findsOneWidget);
    expect(listen.playingOn, isTrue);
    expect(listen.paused, isFalse);
    expect(listen.timerChoice, 30);
    // The left part still pauses, as Listen always did.
    await t.tap(find.byKey(const ValueKey('listen-pause')));
    await t.pump();
    expect(listen.paused, isTrue);
    await listen.stop();
    await t.pumpAndSettle();
  });

  testWidgets('switch off: the Listen button looks as it always did', (
    t,
  ) async {
    await loadAppFonts();
    final tmp = Directory.systemTemp.createTempSync('playon-w');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final listen = controllerFor(tmp, ['2.47', '2.48']);
    await startApp(t, Phone.small, {
      ...readerPrefs(mode: 'simple', lang: 'en', dark: false),
      'listen_continuously': false,
      'listen_on_reset': true,
    }, listen: listen);
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('listen-button')).last);
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await t.pump(const Duration(milliseconds: 300));
    expect(listen.playingOn, isFalse);
    expect(find.byKey(const ValueKey('sleep-timer')), findsNothing);
    await listen.stop();
    await t.pumpAndSettle();
  });

  testWidgets('"Listen to this chapter" plays the chapter on', (t) async {
    await loadAppFonts();
    final tmp = Directory.systemTemp.createTempSync('playon-w');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final ch12 = [for (var v = 1; v <= 20; v++) '12.$v'];
    final listen = controllerFor(tmp, ch12);
    await startApp(
      t,
      Phone.normal,
      readerPrefs(mode: 'full', lang: 'en', dark: false),
      listen: listen,
    );
    final ctx = t.element(find.byType(Scaffold).first);
    Navigator.of(ctx).push(
      MaterialPageRoute<void>(
        builder: (_) => ChapterScreen(chapter: realLibrary.chapter(12)!),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Listen to this chapter'), findsOneWidget);
    // The size comes from the audio list, fetched once.
    for (
      var i = 0;
      i < 20 && find.textContaining('About ').evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump();
    }
    expect(find.textContaining('About '), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('listen-chapter')));
    await t.pumpAndSettle();
    await untilPlayingOn(t, listen);
    // Plays on although the Settings switch is off.
    expect(listen.playingOn, isTrue);
    expect(listen.activeKey, '12.1');
    await listen.stop();
    await t.pumpAndSettle();
    // The verse page's own timers (read after 8 s, tips) run out.
    await t.pump(const Duration(seconds: 40));
  });

  // Release check, 23 Dec: Back while the tip shows leaves the verse page
  // as always, and the tip goes with it: it does not wait to show again
  // on the next verse page.
  testWidgets('Back while the play-on tip shows', (t) async {
    final tmp = Directory.systemTemp.createTempSync('playon-w');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final listen = controllerFor(tmp, ['12.13', '12.14']);
    final state = await startApp(t, Phone.normal, {
      ...readerPrefs(mode: 'simple', lang: 'en', dark: false),
      'swipe_hint_seen': true,
      'hints_seen': ['language', 'textSize'],
      'listened_count': 1,
    }, listen: listen);
    Future<void> openVerse() async {
      final ctx = t.element(find.byType(Scaffold).first);
      Navigator.of(ctx).push(
        MaterialPageRoute<void>(
          builder: (_) => VerseScreen(initial: realLibrary.byId('12.13')!),
        ),
      );
      await t.pumpAndSettle();
    }

    await openVerse();
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(state.activeHint, HintKind.playsOn);
    expect(find.textContaining('Listen plays on'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(VerseScreen), findsNothing);
    expect(find.textContaining('Listen plays on'), findsNothing);
    expect(state.activeHint, isNull);
    // Shown once: the next verse page has no tip.
    await openVerse();
    await t.pump(const Duration(seconds: 15));
    expect(find.textContaining('Listen plays on'), findsNothing);
    Navigator.of(t.element(find.byType(VerseScreen))).pop();
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 40));
    await t.pumpAndSettle();
  });

  // D99 (his call, 24 Dec): on the first open of the new version the switch
  // goes back on for everyone, once; a choice made after that is kept.
  test(
    'one-time reset: on after the update, then the reader decides',
    () async {
      // A tester on code 43 who had switched it off.
      SharedPreferences.setMockInitialValues({
        'mode': 'simple',
        'listen_continuously': false,
        'listened_count': 3,
      });
      final prefs = await SharedPreferences.getInstance();
      final updated = AppState(prefs);
      expect(updated.listenContinuously, isTrue);
      // They never set it since, so the tip saying it can be turned off shows.
      expect(updated.hintPending(HintKind.playsOn), isTrue);
      // Switched off again: kept through a restart, and the reset never
      // runs a second time.
      updated.listenContinuously = false;
      expect(AppState(prefs).listenContinuously, isFalse);
      expect(AppState(prefs).listenContinuously, isFalse);
      // And switched on again, also kept.
      AppState(prefs).listenContinuously = true;
      expect(AppState(prefs).listenContinuously, isTrue);
    },
  );

  test(
    'one-time reset: a new install starts on and never resets later',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fresh = AppState(prefs);
      expect(fresh.listenContinuously, isTrue);
      fresh.listenContinuously = false;
      expect(AppState(prefs).listenContinuously, isFalse);
    },
  );

  test('the tip waits for a verse heard to the end, never once set', () async {
    Future<AppState> app(Map<String, Object> extra) async {
      SharedPreferences.setMockInitialValues({
        'mode': 'simple',
        'swipe_hint_seen': true,
        'hints_seen': ['language', 'textSize'],
        ...extra,
      });
      return AppState(await SharedPreferences.getInstance());
    }

    expect(nextHint(await app({}), HintPlace.verse), isNull);
    expect((await app({})).tipsOn, isFalse);
    final heard = await app({'listened_count': 1});
    // Not while no Listen button that plays on is on screen (today's verse).
    expect(nextHint(heard, HintPlace.simpleHome), isNull);
    heard.hintTargetMounted(HintKind.playsOn);
    expect(nextHint(heard, HintPlace.verse), HintKind.playsOn);
    expect(nextHint(heard, HintPlace.simpleHome), HintKind.playsOn);
    expect(nextHint(heard, HintPlace.fullHome), isNull);
    // On by default (D98): a reader who set the switch, either way, knows
    // it, and gets no tip.
    for (final set in [true, false]) {
      final own = await app({
        'listened_count': 1,
        'listen_continuously': set,
        'listen_on_reset': true,
      });
      own.hintTargetMounted(HintKind.playsOn);
      expect(nextHint(own, HintPlace.verse), isNull);
    }
  });
}
