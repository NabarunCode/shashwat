// Renders the pictures in docs/guide/img from the real app, for the manual.
// Run after a visual change:
//   flutter test tools/guide/pictures_test.dart
//   python3 tools/guide/finish.py
// It writes build/guide/*.png and the places of the numbered marks; finish.py
// draws the marks and saves the JPEGs. The main home, Read, Feelings,
// Settings, Welcome, hint and tablet pictures come from test/goldens.
//
// The clock is 23 Dec 2026, 9 AM. Audio is a stand-in, so file sizes and
// percentages in the download pictures are examples.
//
// Lives outside test/, so the analyzer doesn't see it is a test.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shashwat/app.dart';
import 'package:shashwat/audio/audio_config.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/device_checks.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/audio/word_times.dart';
import 'package:shashwat/data/eighteen_days.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/data/region.dart';
import 'package:shashwat/reminder/reminder.dart';
import 'package:shashwat/screens/full_home.dart';
import 'package:shashwat/screens/read_screen.dart';
import 'package:shashwat/share/share_card.dart';
import 'package:shashwat/state/app_state.dart';
import 'package:shashwat/update/update_banner.dart';
import 'package:shashwat/widgets/chapter_wheel.dart';
import 'package:shashwat/widgets/language_picker.dart';
import 'package:shashwat/widgets/listen_button.dart';
import 'package:shashwat/widgets/mode_switch.dart';
import 'package:shashwat/widgets/picture_card.dart';
import 'package:shashwat/widgets/reading_controls.dart';
import 'package:shashwat/widgets/sanskrit_text.dart';
import 'package:shashwat/widgets/spoken_text.dart';
import 'package:shashwat/widgets/weekly_rhythm.dart';

import '../../test/listen_test.dart' show FakeBackend, FakeFetcher, serverFiles;
import '../../test/support/ui_harness.dart';

const out = 'build/guide';
DateTime clock() => DateTime(2026, 12, 23, 9);

/// A reader who last read 2.47, on the 17th day.
Map<String, Object> reader(String mode, [Map<String, Object> more = const {}]) {
  return {
    ...readerPrefs(mode: mode, lang: 'en', dark: false),
    'simple_day': '2026-12-23',
    'reading_path': 'wisdom',
    'active_days': ['2026-12-21', '2026-12-22', '2026-12-20'],
    'swipe_hint_seen': true,
    'reveal_all': false,
    ...more,
  };
}

class _Device extends DeviceChecks {
  const _Device({this.wifi = true, this.volume = 1});
  final bool wifi;
  final double volume;
  @override
  Future<bool> unmetered() async => wifi;
  @override
  Future<double> mediaVolume() async => volume;
}

/// A file list for every verse, about 48 KB a file, whose files never
/// finish; [part] of each asked file has arrived.
class _StuckFetcher implements AudioFetcher {
  _StuckFetcher(this.part);
  final double part;
  @override
  Future<List<int>> get(String path, {void Function(int received)? onBytes}) {
    if (path == audioList) {
      return Future.value(
        utf8.encode(
          jsonEncode({
            'bed': 'bed/tanpura.opus',
            'files': {
              for (final v in realLibrary.verses)
                for (final s in ['sa-spoken', 'en'])
                  verseFile(s, v.id): [48000, 'x'],
            },
          }),
        ),
      );
    }
    onBytes?.call((48000 * part).round());
    return Completer<List<int>>().future;
  }
}

class _Updates implements UpdateService {
  @override
  Future<bool> updateAvailable() async => true;
  @override
  Future<bool> updateDownloaded() async => false;
  @override
  Future<bool> download() => Completer<bool>().future;
  @override
  Future<void> install() async {}
}

class _Reminders extends NoReminders {
  _Reminders(this.allow);
  final bool allow;
  @override
  Future<bool> requestPermission() async => allow;
}

Future<void> snap(
  WidgetTester t,
  String name, {
  Map<int, Finder> marks = const {},
}) async {
  // Pictures are read from disk: give them time to arrive and fade in.
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 100));
  }
  final view = t.view;
  final screen = Offset.zero & (view.physicalSize / view.devicePixelRatio);
  final places = <String, List<double>>{};
  for (final MapEntry(key: n, value: f) in marks.entries) {
    final r = t.getRect(f.first);
    expect(
      screen.contains(r.center),
      isTrue,
      reason: '$name: mark $n is off the picture ($r)',
    );
    places['$n'] = [r.left, r.top, r.right, r.bottom];
  }
  // A switch that only test builds have; finish.py cuts its strip out.
  final debugOnly = find.widgetWithText(
    SwitchListTile,
    'Show all features now',
  );
  if (debugOnly.evaluate().isNotEmpty) {
    final r = t.getRect(debugOnly);
    if (r.top < screen.bottom) places['cut'] = [r.top - 24, r.bottom];
  }
  // The whole view, so that sheets, notes and the update bar are in it.
  final root = t.binding.renderViews.first;
  // Tests draw shadows as black outlines; the pictures need the real ones.
  void repaint(RenderObject o) {
    o.markNeedsPaint();
    o.visitChildren(repaint);
  }

  debugDisableShadows = false;
  repaint(root);
  await t.pump();
  await t.runAsync(() async {
    final image = await (root.debugLayer! as OffsetLayer).toImage(
      Offset.zero & view.physicalSize,
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    File('$out/$name.json').writeAsStringSync(jsonEncode(places));
  });
  debugDisableShadows = true;
  repaint(root);
  await t.pump();
}

/// Lets real file work and the app's frames take turns.
Future<void> turns(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await t.pump(const Duration(milliseconds: 200));
  }
}

/// The icon of a link such as "Chapters", so that its number sits beside it.
Finder iconOf(Finder link) =>
    find.descendant(of: link, matching: find.byType(Icon));

/// The card that [inside] is on.
Finder cardOf(Finder inside) =>
    find.ancestor(of: inside, matching: find.byType(Card));

Finder k(String key) => find.byKey(ValueKey(key));

Future<void> tapKey(WidgetTester t, String key) async {
  await t.ensureVisible(k(key).first);
  await t.pumpAndSettle();
  await t.tap(k(key).first);
  await t.pumpAndSettle();
}

/// Scrolls the verse or list on screen by [dy].
Future<void> scroll(WidgetTester t, double dy) async {
  await t.dragFrom(const Offset(200, 520), Offset(0, -dy));
  await t.pumpAndSettle();
}

Future<void> openSettings(WidgetTester t) async {
  await t.tap(find.byType(SettingsButton).first);
  await t.pumpAndSettle();
}

void main() {
  late Directory tmp;
  setUpAll(loadAppFonts);
  setUp(() => tmp = Directory.systemTemp.createTempSync('guide'));
  tearDown(() => tmp.deleteSync(recursive: true));

  ListenController listenWith(
    AudioFetcher fetcher, {
    DeviceChecks device = const _Device(),
  }) => ListenController(
    store: AudioStore(root: tmp, fetcher: fetcher),
    backend: FakeBackend(verseLength: const Duration(seconds: 600)),
    device: device,
    chapterVerseIds: (c) => [
      for (final v in realLibrary.verses)
        if (v.chapter == c) v.id,
    ],
  );

  final ch2 = serverFiles([
    for (var v = 1; v <= 72; v++)
      for (final s in ['sa-spoken', 'en']) '$s/02/2.$v.opus',
  ]);

  Future<AppState> start(
    WidgetTester t,
    Map<String, Object> prefs, {
    ListenController? listen,
    Phone phone = Phone.normal,
    DateTime Function() at = clock,
  }) => startApp(t, phone, prefs, pixelRatio: 2, listen: listen, clock: at);

  testWidgets('festival card', (t) async {
    await start(t, reader('simple'), at: () => DateTime(2027, 2, 11, 9));
    await snap(
      t,
      'festival',
      marks: {
        1: k('festival-card'),
        2: find.text('Verse 4.38'),
        3: k('festival-close'),
      },
    );
  });

  testWidgets('Simple home, marked', (t) async {
    await start(t, reader('simple'));
    await snap(
      t,
      'simple-parts',
      marks: {
        1: find.text('Shashwat'),
        2: find.byType(LanguageButton),
        3: find.byType(TextSizeButton),
        4: find.byType(SettingsButton),
        5: find.text('Knowing the Self'),
        6: find.text('2.47'),
        7: k('share-verse'),
        8: find.byType(FavouriteButton),
        9: k('picture-previous'),
        10: k('picture-next'),
        11: find.byType(SpokenText),
        12: find.byTooltip('Previous'),
        13: find.byType(ListenButton),
        14: find.byTooltip('Next'),
        15: iconOf(k('simple-chapters')),
        16: iconOf(
          find.ancestor(
            of: find.text('Full view'),
            matching: find.bySubtype<TextButton>(),
          ),
        ),
      },
    );
    await scroll(t, 500);
    await snap(t, 'simple-scrolled');
  });

  testWidgets('Simple, a new day', (t) async {
    await start(t, reader('simple', {'simple_day': '2026-12-22'}));
    await snap(
      t,
      'simple-new-day',
      marks: {1: find.textContaining('Continue at')},
    );
  });

  testWidgets('Full Daily verse', (t) async {
    await start(
      t,
      reader('full', {
        'read_verses': [
          for (var v = 11; v < 48; v++) '2.$v',
          for (var v = 1; v < 21; v++) '12.$v',
          for (var v = 1; v < 21; v++) '15.$v',
        ],
        'wheel_seen_wisdom': ['12', '15'],
      }),
    );
    await snap(
      t,
      'daily-parts',
      marks: {
        1: find.text("Today's verse"),
        2: find.byType(PictureCard),
        3: find.byType(SpokenText),
        4: find.byType(TranslationModeSwitch),
        5: find.byType(ListenButton),
        6: iconOf(k('full-to-simple')),
        7: k('full-nav'),
      },
    );
    await scroll(t, 900);
    await snap(
      t,
      'daily-bottom',
      marks: {
        1: k('read-today'),
        2: k('daily-passage'),
        3: cardOf(find.byType(ChapterWheel)),
        4: cardOf(find.byType(WeeklyRhythm)),
      },
    );
  });

  testWidgets('Full verse page', (t) async {
    await start(t, reader('full', {'last_verse': '4.7'}));
    await t.tap(find.byType(NavigationDestination).at(1));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Continue where').first);
    await t.pumpAndSettle();
    await snap(
      t,
      'verse-parts',
      marks: {
        1: find.byType(BackButton),
        2: find.text('Knowledge and Action'),
        3: find.byType(TranslationModeSwitch),
        4: iconOf(k('verse-to-simple')),
        5: k('full-nav'),
      },
    );
    await scroll(t, 420);
    await snap(
      t,
      'verse-scrolled',
      marks: {1: find.byType(SanskritBlock), 2: k('roman-line')},
    );
  });

  testWidgets('four translations', (t) async {
    final s = await start(t, reader('full', {'last_verse': '2.47'}));
    await t.tap(find.byType(NavigationDestination).at(1));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Continue where').first);
    await t.pumpAndSettle();
    for (final m in [
      TranslationMode.sanskrit,
      TranslationMode.faithful,
      TranslationMode.plain,
      TranslationMode.classic,
    ]) {
      s.translationMode = m;
      await t.pumpAndSettle();
      await snap(t, 'mode-${m.name}');
    }
  });

  testWidgets('linked verses', (t) async {
    await start(t, reader('full', {'last_verse': '2.62'}));
    await t.tap(find.byType(NavigationDestination).at(1));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Continue where').first);
    await t.pumpAndSettle();
    await snap(t, 'group');
  });

  testWidgets('a verse being laid over', (t) async {
    await start(t, reader('simple'));
    final g = await t.startGesture(const Offset(360, 600));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(-20, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await snap(t, 'swipe-middle');
    await g.up();
    await t.pumpAndSettle();
  });

  testWidgets('lists', (t) async {
    await start(
      t,
      reader('full', {
        'favourites': ['2.47', '18.66', '6.5'],
        'read_verses': ['2.2', '2.3', '2.4'],
      }),
    );
    await t.tap(find.byType(NavigationDestination).at(1));
    await t.pumpAndSettle();
    await snap(
      t,
      'read-parts',
      marks: {
        1: k('verse-search'),
        2: k('days-card'),
        3: find.byType(ContinueCard),
        4: find.byType(ReadingPathSwitch),
        5: cardOf(find.text('Favourites')),
        6: k('chapter-1'),
      },
    );
    await t.tap(find.text('Favourites'));
    await t.pumpAndSettle();
    await snap(t, 'favourites');
    await t.pageBack();
    await t.pumpAndSettle();
    // The chapter page is pictured with its Listen button (chapter-listen).
    await t.pumpAndSettle();
    await t.drag(
      find.byType(ListView).hitTestable().first,
      const Offset(0, 900),
    );
    await t.pumpAndSettle();
    for (final (q, name) in [
      ('peace', 'search-word'),
      ('2.47', 'search-number'),
      ('zebra', 'search-none'),
    ]) {
      await t.enterText(k('verse-search'), q);
      await t.pumpAndSettle();
      await snap(t, name);
    }
  });

  testWidgets('no favourites yet; Simple chapters', (t) async {
    await start(t, reader('simple', {'favourites': <String>[]}));
    await tapKey(t, 'simple-chapters');
    await snap(t, 'chapters-simple');
    await t.tap(find.text('Favourites'));
    await t.pumpAndSettle();
    await snap(t, 'favourites-empty');
  });

  testWidgets('the Gita in 18 days', (t) async {
    final days = {
      'days18_on': true,
      'days18_read': [for (var d = 1; d <= 3; d++) ...dayVerseIds(d), '4.7'],
      'last_verse': '4.7',
      'simple_day': '2026-12-22', // A new day: today's verse.
    };
    await start(
      t,
      reader('simple', days),
      listen: listenWith(FakeFetcher(ch2)),
    );
    await snap(t, 'days-home', marks: {1: k('day-button')});
    await tapKey(t, 'day-button');
    await snap(
      t,
      'days-day',
      marks: {
        1: k('day-intro'),
        2: k('day-verse-4.11'),
        3: k('day-listen'),
        4: k('days-all'),
      },
    );
    await tapKey(t, 'days-all');
    await snap(t, 'days-all');
  });

  testWidgets('language sheet', (t) async {
    await start(t, reader('simple'));
    await t.tap(
      find.descendant(
        of: find.byType(LanguageButton),
        matching: find.byType(HeaderButton),
      ),
    );
    await t.pumpAndSettle();
    await snap(t, 'language-sheet');
  });

  testWidgets('Settings from top to bottom, Advanced, About, Privacy', (
    t,
  ) async {
    ReminderController.instance = null;
    final listen = listenWith(_StuckFetcher(0));
    final state = await start(t, reader('full'), listen: listen);
    await turns(t, 2);
    await openSettings(t);
    await turns(t);
    await snap(t, 'settings-1');
    await scroll(t, 480);
    await snap(t, 'settings-2');
    await scroll(t, 900);
    await snap(t, 'settings-3');
    await tapKey(t, 'about-texts');
    await snap(t, 'about');
    await t.pageBack();
    await t.pumpAndSettle();
    await tapKey(t, 'privacy');
    await snap(t, 'privacy');
    await t.pageBack();
    await t.pumpAndSettle();
    await tapKey(t, 'advanced');
    await snap(t, 'advanced');
    expect(state.mobileData, isFalse);
  });

  testWidgets('reminder on, and blocked by the phone', (t) async {
    for (final allow in [true, false]) {
      final state = await start(t, reader('full'));
      ReminderController.instance = ReminderController(
        state: state,
        library: realLibrary,
        platform: _Reminders(allow),
      );
      await openSettings(t);
      await tapKey(t, 'reminder-switch');
      await snap(t, allow ? 'reminder-on' : 'reminder-blocked');
      ReminderController.instance!.dispose();
      ReminderController.instance = null;
    }
  });

  testWidgets('Download all: running and paused', (t) async {
    // Files of 48 KB: the first 500 answer at once, the rest never.
    final audio = List<int>.filled(48000, 1);
    final hash = AudioStore.shortHash(audio);
    final files = <String, List<int>>{
      for (final v in realLibrary.verses)
        for (final s in ['sa-spoken', 'en']) verseFile(s, v.id): audio,
    };
    files[audioList] = utf8.encode(
      jsonEncode({
        'files': {
          for (final p in files.keys) p: [48000, hash],
        },
      }),
    );
    final listen = listenWith(_FirstFew(files, 500));
    await start(t, reader('full'), listen: listen);
    await openSettings(t);
    await turns(t);
    await t.ensureVisible(k('download-all-audio'));
    await t.pumpAndSettle();
    await t.tap(k('download-all-audio'));
    await turns(t, 60);
    await scroll(t, 200);
    await snap(t, 'download-running');
    await t.tap(k('download-pause'));
    await turns(t, 3);
    await snap(t, 'download-paused');
    await turns(t, 10);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('Listen: getting audio, reading aloud, paused', (t) async {
    final loading = listenWith(_StuckFetcher(0.65));
    await start(t, reader('simple'), listen: loading);
    await t.runAsync(() async => t.tap(find.byType(ListenButton)));
    await turns(t);
    await snap(t, 'listen-loading');
    await loading.stop();

    tmp = Directory.systemTemp.createTempSync('guide');
    final playing = listenWith(FakeFetcher(ch2));
    await start(t, reader('simple'), listen: playing);
    await t.runAsync(() async => t.tap(find.byType(ListenButton)));
    await turns(t);
    expect(playing.status, ListenStatus.playing);
    playing.spokenWord.value = const SpokenWord('2.47', 'en', 9);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await snap(t, 'listen-playing');
    await playing.pause();
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await snap(t, 'listen-paused');
    await playing.stop();
  });

  // Continuous listening (D93): files the size of the real chapter 2 (about
  // 34 KB each), so the minutes and megabytes on screen are true to life.
  Map<String, List<int>> realSized(List<String> paths) {
    final files = <String, List<int>>{
      for (final p in paths)
        p: [...utf8.encode('audio of $p'), ...List.filled(34000, 0)],
    };
    files[audioList] = utf8.encode(
      jsonEncode({
        'files': {
          for (final e in files.entries)
            e.key: [e.value.length, AudioStore.shortHash(e.value)],
        },
      }),
    );
    return files;
  }

  testWidgets('Listen continuously: the button, the timer, the chapter', (
    t,
  ) async {
    final files = realSized([
      for (var v = 1; v <= 72; v++)
        for (final s in ['sa-spoken', 'en']) '$s/02/2.$v.opus',
    ]);
    final playing = listenWith(FakeFetcher(files));
    await start(
      t,
      reader('simple', {'listen_continuously': true}),
      listen: playing,
    );
    await t.runAsync(() async => t.tap(find.byType(ListenButton)));
    await turns(t);
    expect(playing.playingOn, isTrue);
    await snap(
      t,
      'listen-on',
      marks: {
        1: find.byKey(const ValueKey('listen-pause')),
        2: find.byKey(const ValueKey('sleep-timer')),
      },
    );
    await t.tap(find.byKey(const ValueKey('sleep-timer')));
    await t.pumpAndSettle();
    await snap(t, 'listen-timer');
    await t.tap(find.byKey(const ValueKey('stop-chapter')));
    await t.pumpAndSettle();
    await playing.stop();

    tmp = Directory.systemTemp.createTempSync('guide');
    final chapter = listenWith(FakeFetcher(files));
    await start(t, reader('full'), listen: chapter);
    await t.tap(find.byType(NavigationDestination).at(1));
    await t.pumpAndSettle();
    await tapKey(t, 'chapter-2');
    for (var i = 0; i < 10; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump();
    }
    await snap(
      t,
      'chapter-listen',
      marks: {1: find.byKey(const ValueKey('listen-chapter'))},
    );
  });

  testWidgets('Listen notes', (t) async {
    for (final (name, fetcher, device) in [
      ('note-offline', FakeFetcher(ch2)..offline = true, const _Device()),
      ('note-mobile', FakeFetcher(ch2), const _Device(wifi: false)),
      ('note-volume', FakeFetcher(ch2), const _Device(volume: 0.05)),
    ]) {
      tmp = Directory.systemTemp.createTempSync('guide');
      final c = listenWith(fetcher, device: device);
      await start(t, reader('simple'), listen: c);
      await t.runAsync(() async => t.tap(find.byType(ListenButton)));
      await turns(t, 6);
      await snap(t, name);
      await c.stop();
      await t.pumpAndSettle(const Duration(seconds: 5));
    }
  });

  testWidgets('helplines in India and elsewhere', (t) async {
    addTearDown(() => inIndia = defaultInIndia);
    for (final india in [true, false]) {
      inIndia = () => india;
      await start(t, reader('full'));
      await t.tap(find.byType(NavigationDestination).at(2));
      await t.pumpAndSettle();
      await scroll(t, 700);
      await snap(t, india ? 'helpline-india' : 'helpline-world');
    }
  });

  testWidgets('update bar', (t) async {
    PackageInfo.setMockInitialValues(
      appName: 'Shashwat',
      packageName: 'in.shashwat.gita',
      version: '1.1.62',
      buildNumber: '40',
      buildSignature: '',
    );
    t.view.physicalSize = Phone.normal.size * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues(reader('simple'));
    final state = AppState(await SharedPreferences.getInstance(), clock: clock);
    await t.pumpWidget(
      ShashwatApp(state: state, library: realLibrary, updates: _Updates()),
    );
    await t.pumpAndSettle();
    await snap(t, 'update-bar');
  });

  testWidgets('shared picture', (t) async {
    await start(t, reader('simple'));
    final v = realLibrary.byId('2.47')!;
    final context = t.element(find.byType(Scaffold).first);
    await t.runAsync(() async {
      final png = await renderShareCard(
        context,
        shareCardFor(realLibrary.groupOf(v), ContentLanguage.en),
      );
      File('$out/share.png').writeAsBytesSync(png);
      File('$out/share.json').writeAsStringSync('{}');
    });
  });
}

/// Answers the first [n] files at once and holds the rest.
class _FirstFew implements AudioFetcher {
  _FirstFew(Map<String, List<int>> files, this.n) : _files = files;
  final Map<String, List<int>> _files;
  final int n;
  var _given = 0;
  @override
  Future<List<int>> get(String path, {void Function(int received)? onBytes}) {
    if (path.endsWith('.json')) return Future.value(_files[path]);
    if (_given++ < n) return Future.value(_files[path]);
    return Completer<List<int>>().future;
  }
}
