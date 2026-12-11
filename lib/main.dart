import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'audio/audio_store.dart';
import 'audio/listen_controller.dart';
import 'data/verse_library.dart';
import 'state/app_state.dart';
import 'update/update_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = await Future.wait([
    AppState.load(),
    VerseLibrary.load(),
    getApplicationSupportDirectory(),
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
    backend: JustAudioBackend(),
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
