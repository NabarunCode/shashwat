import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'audio/audio_store.dart';
import 'audio/listen_controller.dart';
import 'audio/word_times.dart';
import 'audio/media_session.dart';
import 'audio/player_art.dart';
import 'data/verse_library.dart';
import 'home_widget/home_widget.dart';
import 'l10n/app_localizations.dart';
import 'reminder/reminder.dart';
import 'state/app_state.dart';
import 'update/update_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = await Future.wait([
    AppState.load(),
    VerseLibrary.load(),
    getApplicationSupportDirectory(),
    WordTimes.load(),
  ]);
  final state = results[0] as AppState;
  final library = results[1] as VerseLibrary;
  // Audio lives in the app's private storage, mirroring the server (D31).
  final store = AudioStore(
    root: Directory('${(results[2] as Directory).path}/audio'),
    fetcher: WorkerFetcher(),
  );
  final listen = ListenController(
    store: store,
    // Settings > Advanced (D80).
    allowMobileData: () => state.mobileData,
    backend: JustAudioBackend(),
    // The word being read is marked on screen (D82).
    wordTimes: results[3] as WordTimes,
    chapterVerseIds: (ch) => [
      for (final v in library.verses)
        if (v.chapter == ch) v.id,
    ],
  );
  // The audio file list and background track, ready before the first tap.
  unawaited(listen.warmUp());
  // Changing the language or the view stops Listen (it was reading the old
  // one); turning the background sound off stops it at once, and on starts
  // it with the next Listen.
  var lastLang = state.language;
  var lastMode = state.mode;
  var lastBed = state.bedOn;
  state.addListener(() {
    if (state.language != lastLang || state.mode != lastMode) {
      lastLang = state.language;
      lastMode = state.mode;
      unawaited(listen.stop());
    }
    if (state.bedOn != lastBed) {
      lastBed = state.bedOn;
      if (!lastBed) unawaited(listen.stopBed());
    }
  });
  // Spoken word: the phone ducks or pauses it properly for calls and other
  // apps, and headphones out pauses it (review B3).
  unawaited(
    AudioSession.instance.then(
      (s) => s.configure(const AudioSessionConfiguration.speech()),
    ),
  );
  PlayerArt? playerArt;
  // Previous, Pause and Next in the notification and on the lock screen; Listen
  // keeps playing after leaving the app (11 Dec 2026).
  unawaited(
    ListenMediaSession.start(
      listen,
      titleFor: (id) {
        final lang = state.language ?? phoneLanguage();
        final code = lang.name;
        const bn = '০১২৩৪৫৬৭৮৯';
        final shown = code == 'bn'
            ? id.replaceAllMapped(
                RegExp(r'[0-9]'),
                (m) => bn[int.parse(m.group(0)!)],
              )
            : id;
        // Single verses have no names; the chapter's is on the verse page
        // too (D92).
        final chapter = library.byId(id)?.chapter;
        return [
          lookupAppLocalizations(Locale(code)).verseTitle(shown),
          if (chapter != null) ?library.chapter(chapter)?.displayName(lang),
        ].join(' · ');
      },
      appLine: () => lookupAppLocalizations(
        Locale((state.language ?? phoneLanguage()).name),
      ).playerAppLine,
      // While Listen plays on: "18 min left · Shashwat" (D93).
      sessionLine: (minutes) {
        final code = (state.language ?? phoneLanguage()).name;
        const bn = '০১২৩৪৫৬৭৮৯';
        final digits = code == 'bn'
            ? '$minutes'.replaceAllMapped(
                RegExp(r'[0-9]'),
                (m) => bn[int.parse(m.group(0)!)],
              )
            : '$minutes';
        return lookupAppLocalizations(Locale(code)).playerMinutesLeft(digits);
      },
      artFor: (id) async => (playerArt ??= PlayerArt(
        Directory('${(await getTemporaryDirectory()).path}/player_art'),
      )).fileFor(id),
    ),
  );
  // Daily reminder (D59): re-planned on every open.
  ReminderController.instance = ReminderController(
    state: state,
    library: library,
    platform: LocalReminders(),
  )..start();
  // The home screen widget (D119): opens the verse it was tapped on.
  HomeWidget(state: state, library: library).start();
  // First-use hints wait while audio plays (D41).
  listen.addListener(
    () => state.listening = listen.status != ListenStatus.idle,
  );
  runApp(
    ShashwatApp(
      state: state,
      library: library,
      updates: UpdateService.forPlatform(),
      listen: listen,
    ),
  );
}
