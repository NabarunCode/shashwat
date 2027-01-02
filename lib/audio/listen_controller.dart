import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models.dart';
import 'word_times.dart';
import 'audio_store.dart';
import 'device_checks.dart';
import 'opus_length.dart';

/// One step of a Listen playlist: a file, or a short pause.
sealed class QueueItem {
  const QueueItem(this.verseId);

  /// The verse this item belongs to, for the highlight (D31).
  final String verseId;
}

class FileItem extends QueueItem {
  const FileItem(super.verseId, this.file);
  final File file;
}

class PauseItem extends QueueItem {
  const PauseItem(super.verseId, this.duration);
  final Duration duration;
}

/// Plays audio. The app uses [JustAudioBackend]; tests use a fake.
abstract class AudioBackend {
  /// Plays [items] in order. Completes when the last one ends or [stop] is
  /// called. [onItem] reports the item playing now.
  Future<void> play(List<QueueItem> items, void Function(int index) onItem);
  Future<void> stop();

  /// Holds the voice and the background where they are, from the
  /// notification or lock screen; [resume] carries on.
  Future<void> pause();
  Future<void> resume();

  /// Called when the voice pauses or resumes without being asked (review
  /// B3). Calls and headphones come through [PhoneSounds].
  set onExternalChange(void Function(bool playing)? callback);

  /// The background track (D31), looped quietly under the voice.
  Future<void> startBed(File file, double volume);
  Future<void> stopBed();
  Future<void> setBedVolume(double volume);
  Future<void> dispose();
}

/// A backend that can say where in the current item it is, so the word
/// being spoken can be marked (D82).
abstract interface class AudioPositions {
  /// Position within the item playing now, about every 40 ms while playing.
  Stream<Duration> get positions;
}

/// A backend that can jump within the items it plays, for the progress bar
/// of the phone's player (D92).
abstract interface class AudioSeeking {
  /// The item playing now and the position in it.
  ({int index, Duration position}) get place;

  /// Jumps to [position] in item [index]; playing or paused stays as it is.
  Future<void> seek(int index, Duration position);
}

/// What the phone does with the sound while Listen is on.
enum PhoneSound {
  /// A call or another app needs it for a while.
  borrowed,

  /// The call is over.
  returned,

  /// Another app plays now, or the headphones came out: silent until the
  /// reader taps.
  gone,
}

/// A backend that passes on what the phone does with the sound.
abstract interface class PhoneSounds {
  set onPhoneSound(void Function(PhoneSound sound)? callback);
}

/// Android playback with just_audio (ExoPlayer; no Google services).
class JustAudioBackend
    implements AudioBackend, AudioPositions, AudioSeeking, PhoneSounds {
  // The players don't react to calls and headphones by themselves: between
  // two verses the voice is not playing, so it missed the signal and read on
  // while only the background paused (23 Dec 2026). [onPhoneSound] tells the
  // controller, which holds both.
  final _voice = AudioPlayer(handleInterruptions: false);
  AudioPlayer? _bed;
  Completer<void>? _done;
  StreamSubscription<int?>? _indexSub;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<PlaybackEvent>? _errorSub;
  StreamSubscription<bool>? _playingSub;

  /// Whether we asked the voice to play; anything else is the phone.
  bool _want = false;

  /// Paused by us or by the phone: nothing starts until resumed.
  bool _held = false;

  void Function(bool playing)? _onExternal;

  @override
  set onExternalChange(void Function(bool playing)? callback) {
    _onExternal = callback;
    _playingSub ??= _voice.playingStream.listen((playing) {
      playerLog(() => 'voice ${playing ? 'on' : 'off'} held=$_held');
      final d = _done;
      if (d == null || d.isCompleted || playing == _want) return;
      // Held for a call or headphones out: only [resume] lifts that.
      if (playing && _held) return unawaited(_voice.pause());
      _want = playing;
      _held = !playing;
      _onExternal?.call(playing);
    });
  }

  final _phoneSubs = <StreamSubscription<Object?>>[];
  void Function(PhoneSound sound)? _onPhone;

  @override
  set onPhoneSound(void Function(PhoneSound sound)? callback) {
    _onPhone = callback;
    if (_phoneSubs.isEmpty) unawaited(_followPhone());
  }

  Future<void> _followPhone() async {
    final phone = await AudioSession.instance;
    _phoneSubs
      ..add(
        phone.becomingNoisyEventStream.listen(
          (_) => _onPhone?.call(PhoneSound.gone),
        ),
      )
      ..add(
        phone.interruptionEventStream.listen((e) {
          final sound = switch ((e.type, e.begin)) {
            (AudioInterruptionType.duck, _) => null,
            (AudioInterruptionType.pause, true) => PhoneSound.borrowed,
            (AudioInterruptionType.pause, false) => PhoneSound.returned,
            (AudioInterruptionType.unknown, true) => PhoneSound.gone,
            (AudioInterruptionType.unknown, false) => null,
          };
          if (sound != null) _onPhone?.call(sound);
        }),
      );
  }

  @override
  Stream<Duration> get positions => _voice.createPositionStream(
    steps: 100000,
    minPeriod: const Duration(milliseconds: 40),
    maxPeriod: const Duration(milliseconds: 40),
  );

  @override
  ({int index, Duration position}) get place =>
      (index: _voice.currentIndex ?? 0, position: _voice.position);

  @override
  Future<void> seek(int index, Duration position) async {
    final d = _done;
    if (d == null || d.isCompleted) return;
    await _voice.seek(position, index: index);
  }

  @override
  Future<void> play(
    List<QueueItem> items,
    void Function(int index) onItem,
  ) async {
    await _endVerse();
    final done = _done = Completer<void>();
    await _voice.setAudioSources([
      for (final i in items)
        switch (i) {
          FileItem(:final file) => AudioSource.file(file.path),
          PauseItem(:final duration) => SilenceAudioSource(duration: duration),
        },
    ]);
    _indexSub = _voice.currentIndexStream.listen((i) {
      if (i != null) onItem(i);
    });
    _stateSub = _voice.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed && !done.isCompleted) {
        done.complete();
      }
    });
    // A file the player can't decode ends this verse with an error instead
    // of leaving Listen waiting forever.
    _errorSub = _voice.playbackEventStream.listen(
      (_) {},
      onError: (Object e, StackTrace st) {
        if (!done.isCompleted) done.completeError(e, st);
      },
    );
    // Paused while the files were being set: wait for resume().
    if (!_held) {
      _want = true;
      unawaited(_voice.play());
    }
    try {
      await done.future;
    } finally {
      await _cleanUp();
    }
  }

  Future<void> _cleanUp() async {
    await _indexSub?.cancel();
    await _stateSub?.cancel();
    await _errorSub?.cancel();
    _indexSub = null;
    _stateSub = null;
    _errorSub = null;
  }

  @override
  Future<void> stop() async {
    _held = false;
    await _endVerse();
  }

  /// Ends the current verse; a pause stays held for the next one.
  Future<void> _endVerse() async {
    _want = false;
    await _voice.stop();
    final d = _done;
    if (d != null && !d.isCompleted) d.complete();
    await _cleanUp();
  }

  @override
  Future<void> pause() async {
    _held = true;
    _want = false;
    // Together: neither may wait for the other to fall silent.
    await Future.wait([_voice.pause(), ?_bed?.pause()]);
  }

  @override
  Future<void> resume() async {
    _held = false;
    // Only a verse that is under way; between verses the next one starts
    // by itself. play() completes only when paused again: never await it.
    final d = _done;
    if (d != null && !d.isCompleted) {
      _want = true;
      unawaited(_voice.play());
    }
    final bed = _bed;
    if (bed != null && bed.processingState == ProcessingState.ready) {
      unawaited(bed.play());
    }
  }

  AudioPlayer _newBed() {
    final bed = AudioPlayer(handleInterruptions: false);
    if (playerLogOn) {
      bed.playingStream.listen(
        (playing) =>
            playerLog(() => 'tanpura ${playing ? 'on' : 'off'} held=$_held'),
      );
    }
    return bed;
  }

  @override
  Future<void> startBed(File file, double volume) async {
    final bed = _bed ??= _newBed();
    await bed.setFilePath(file.path);
    await bed.setLoopMode(LoopMode.one);
    await bed.setVolume(volume);
    // Paused while the track was loading: resume() starts it.
    if (!_held) unawaited(bed.play());
  }

  @override
  Future<void> stopBed() async => _bed?.stop();

  @override
  Future<void> setBedVolume(double volume) async => _bed?.setVolume(volume);

  @override
  Future<void> dispose() async {
    await _playingSub?.cancel();
    for (final s in _phoneSubs) {
      await s.cancel();
    }
    await _voice.dispose();
    await _bed?.dispose();
  }
}

enum ListenStatus { idle, loading, playing }

/// A verse's Sanskrit, or its meaning.
typedef ReadingPart = ({String verseId, bool sanskrit});

/// What the Listen button should tell the person after a tap.
enum ListenNote {
  /// Nothing to say.
  none,

  /// Media volume is muted or very low; audio still plays (D31).
  lowVolume,

  /// Not on the phone and no connection.
  offline,

  /// On mobile data only the next few verses were fetched; whole chapters
  /// wait for Wi-Fi (D80). Screens show it once ever.
  mobileData,

  /// The server could not give the files.
  failed,

  /// Part of this page's audio isn't on the server yet; the rest plays.
  partial,
}

/// Turns the screen's page for the phone's Previous (-1) and Next (+1), from
/// the page [from] being read, and gives the page it turns to; null at the
/// end of the list. With [look] it only tells, without turning (D92).
typedef ListenTurn = List<Verse>? Function(
  List<Verse> from,
  int by, {
  bool look,
});

/// What a Listen tap started, kept so Previous and Next can carry on.
typedef _Session = ({
  List<Verse> group,
  ContentLanguage lang,
  ListenSettings settings,
  void Function(ListenNote note)? onNote,
  void Function(List<Verse> heard)? onListened,
  ListenTurn? turn,
  PlayOn? playOn,
});

/// How a continuous Listen (D93) carries on from page to page.
class PlayOn {
  const PlayOn({
    this.chapterStops = true,
    this.listEnd,
    this.wholeChapter = false,
    this.stillOn,
    this.timer,
  });

  /// False once the reader has switched "Listen continuously" off: Listen
  /// then ends after the verse playing (D102). Null: always on.
  final bool Function()? stillOn;

  /// Plays on from the start for this long, with no "end of the chapter":
  /// the daily verse (D101), whose next verse may be in another chapter.
  final Duration? timer;

  /// Stops where the chapter ends, unless a sleep timer runs. Off for lists
  /// (Feelings, favourites, a passage), which stop at their own end.
  final bool chapterStops;

  /// True for a page past the end of the list being read (Simple view's
  /// lists carry on into the path, but Listen stops there).
  final bool Function(List<Verse> next)? listEnd;

  /// "Listen to this chapter": the whole chapter downloads, also on mobile
  /// data (D93).
  final bool wholeChapter;
}

/// Settings that Listen reads. [AppState] provides them in the app.
abstract class ListenSettings {
  SanskritVoice get sanskritVoice;
  bool get bedOn;
  double get bedVolume;
}

/// What a "Download all" that stands still is waiting for (D115).
enum DownloadWait {
  /// No connection.
  internet,

  /// Wi-Fi is gone, and mobile data is not allowed.
  wifi,
}

/// Listen mode (D31, D39, D42): one Sanskrit reading then the meaning in the
/// app language, verse by verse with half a second between. The page's
/// files come first; then the rest of the chapter downloads quietly so it
/// plays offline. Same in Simple and Full view.
class ListenController extends ChangeNotifier {
  ListenController({
    required this.store,
    required this.backend,
    required this.chapterVerseIds,
    this.device = const DeviceChecks(),
    bool Function()? allowMobileData,
    WordTimes? wordTimes,
    this.waitForNetwork = const Duration(minutes: 1),
    this.retryEvery = const Duration(seconds: 3),
  }) : allowMobileData = allowMobileData ?? (() => false),
       wordTimes = wordTimes ?? WordTimes.empty() {
    backend.onExternalChange = _onExternal;
    store.onManifest = () => unawaited(replaceChanged());
    final b = backend;
    if (b is PhoneSounds) (b as PhoneSounds).onPhoneSound = _onPhoneSound;
    if (b is AudioPositions) {
      _positionSub = (b as AudioPositions).positions.listen(_onPosition);
    }
  }

  /// How long Listen, once it sounds, waits on a verse whose audio can't be
  /// fetched before it ends there (D102), and how often it tries again.
  final Duration waitForNetwork;
  final Duration retryEvery;

  /// When each word of the meaning audio is spoken (D82).
  final WordTimes wordTimes;

  /// The word being read aloud, while the meaning audio plays and its
  /// timings are known; null otherwise. Changes a few times a second, so
  /// only the meaning text listens to it.
  final ValueNotifier<SpokenWord?> spokenWord = ValueNotifier(null);

  StreamSubscription<Duration>? _positionSub;

  /// Meaning file playing now: its verse, language and word timings.
  ({String verseId, String lang, List<int> times})? _meaning;

  /// What Listen is reading now: a verse's Sanskrit or its meaning. Kept
  /// through the short pause after it. For the whole-screen picture (D120).
  final ValueNotifier<ReadingPart?> reading = ValueNotifier(null);

  /// How much of the Sanskrit playing now has been recited, 0 to 1; null
  /// when it is not known.
  final ValueNotifier<double?> recited = ValueNotifier(null);
  Duration? _reciting;

  /// The page Listen reads, and the one it turns to next (null at the end).
  List<Verse>? get page =>
      _status == ListenStatus.idle ? null : _session?.group;
  List<Verse>? get nextPage {
    final s = _session;
    return s == null || !_playsOn ? null : s.turn?.call(s.group, 1, look: true);
  }

  /// Whether this session reads the Sanskrit before each meaning.
  bool get recitesSanskrit =>
      _session?.settings.sanskritVoice != SanskritVoice.off;

  void _onPosition(Duration p) {
    final r = _reciting;
    if (r != null) {
      recited.value = (p.inMilliseconds / r.inMilliseconds).clamp(0.0, 1.0);
    }
    final m = _meaning;
    final i = m == null ? null : WordTimes.wordAt(m.times, p);
    spokenWord.value = i == null ? null : SpokenWord(m!.verseId, m.lang, i);
  }

  /// [item] started playing: follow its words if it is a meaning file.
  void _onItem(
    QueueItem item,
    File? meaningFile,
    String lang, [
    Duration? length,
  ]) {
    _endWords();
    if (item is FileItem) {
      final sanskrit = item.file.path != meaningFile?.path;
      reading.value = (verseId: item.verseId, sanskrit: sanskrit);
      if (sanskrit && length != null && length > Duration.zero) {
        _reciting = length;
        recited.value = 0;
      }
    }
    if (item is! FileItem || meaningFile == null) return;
    if (item.file.path != meaningFile.path) return;
    int bytes;
    try {
      bytes = item.file.lengthSync();
    } on FileSystemException {
      return;
    }
    final t = wordTimes.times(lang, item.verseId, bytes);
    if (t != null) _meaning = (verseId: item.verseId, lang: lang, times: t);
  }

  void _endWords() {
    _meaning = null;
    _reciting = null;
    recited.value = null;
    spokenWord.value = null;
  }

  // The phone's progress bar (D92) -------------------------------------------

  /// Tells the phone's player that the position moved on: a new item
  /// started or the bar was dragged. Between these it counts by itself, so
  /// nothing runs while Listen plays. Screens don't listen to it.
  Listenable get moved => _moved;
  final _moved = _Signal();

  /// Lengths of the current verse's items (Sanskrit, pause, meaning); empty
  /// when one is not known, and the phone then shows no bar.
  List<Duration> _lengths = const [];

  /// True while those items are the ones the player holds.
  bool _seekable = false;

  /// How long the current verse plays, Sanskrit and meaning together.
  Duration? get verseLength =>
      _lengths.isEmpty ? null : _lengths.reduce((a, b) => a + b);

  /// Where Listen is in the current verse.
  Duration get versePosition {
    final b = backend;
    if (!_seekable || b is! AudioSeeking) return Duration.zero;
    final (:index, :position) = (b as AudioSeeking).place;
    var at = position;
    for (final l in _lengths.take(index)) {
      at += l;
    }
    final end = verseLength ?? Duration.zero;
    return at > end ? end : at;
  }

  /// Dragging to the very end leaves this much to hear, so the verse ends
  /// by itself, also when paused.
  static const _seekEnd = Duration(milliseconds: 300);

  /// Jumps to [position] in the current verse.
  Future<void> seek(Duration position) async {
    final b = backend;
    final length = verseLength;
    if (!_seekable || length == null || b is! AudioSeeking) return;
    var left = position > length - _seekEnd ? length - _seekEnd : position;
    if (left < Duration.zero) left = Duration.zero;
    var index = 0;
    while (index < _lengths.length - 1 && left >= _lengths[index]) {
      left -= _lengths[index++];
    }
    final seeking = b as AudioSeeking;
    // Into another file: no word is marked until it starts.
    if (index != seeking.place.index) _endWords();
    await seeking.seek(index, left);
    _moved.fire();
  }

  static Future<List<Duration>> _lengthsOf(List<QueueItem> items) async {
    final all = await Future.wait([
      for (final i in items)
        switch (i) {
          FileItem(:final file) => opusLength(file),
          PauseItem(:final duration) => Future.value(duration),
        },
    ]);
    return all.contains(null) ? const [] : all.cast<Duration>();
  }

  final AudioStore store;

  /// Settings > Advanced "Wi-Fi + mobile data" (D80): chapters and
  /// "Download all" also run on mobile data. Off by default.
  final bool Function() allowMobileData;

  /// Wi-Fi, or mobile data when the reader allowed it (D80).
  Future<bool> _mayDownload() async =>
      allowMobileData() || await device.unmetered();
  final AudioBackend backend;
  final DeviceChecks device;

  /// Verse ids of a chapter, for the background download.
  final List<String> Function(int chapter) chapterVerseIds;

  /// The volume below which the low-volume note shows.
  static const lowVolume = 0.15;
  static const gap = Duration(milliseconds: 500);

  /// With the Sanskrit off, one page's meaning would run straight into the
  /// next one's: a breath between them, while the page turns (D104).
  static const pageGap = Duration(seconds: 1);

  /// Pauses per verse, for the time left: with Sanskrit there is one inside
  /// the verse too.
  static Duration _pauses(SanskritVoice voice) =>
      voice == SanskritVoice.off ? pageGap : gap * 3;

  ListenStatus get status => _status;
  ListenStatus _status = ListenStatus.idle;

  /// First verse id of the page that is loading or playing.
  String? get activeKey => _activeKey;
  String? _activeKey;

  /// The verse being read aloud now (highlighted on grouped pages).
  String? get currentVerseId => _currentVerseId;
  String? _currentVerseId;

  int _run = 0;

  /// Paused from the notification or lock screen (status stays playing).
  bool get paused => _paused;
  bool _paused = false;
  Completer<void>? _resumed;

  /// Pause from the notification, lock screen or a headset button.
  Future<void> pause() async {
    _notBorrowed();
    if (_status != ListenStatus.playing && !playingOn) return;
    await _hold();
  }

  Future<void> _hold() async {
    if (_paused) return;
    _paused = true;
    _resumed = Completer<void>();
    notifyListeners();
    await backend.pause();
  }

  /// Held for a call; Listen carries on by itself when it ends.
  bool get borrowed => _borrowed;
  bool _borrowed = false;

  void _notBorrowed() {
    if (!_borrowed) return;
    _borrowed = false;
    notifyListeners();
  }

  /// A call, another app's sound or headphones out: holds Listen whatever it
  /// is doing, also between two verses and while the first one downloads.
  void _onPhoneSound(PhoneSound sound) {
    playerLog(() => 'phone ${sound.name} ${_status.name} paused=$_paused');
    if (_status == ListenStatus.idle) return;
    switch (sound) {
      case PhoneSound.borrowed:
        if (_paused) return;
        _borrowed = true;
        unawaited(_hold());
      case PhoneSound.gone:
        _notBorrowed();
        unawaited(_hold());
      case PhoneSound.returned:
        if (_borrowed) unawaited(resume());
    }
  }

  /// Carries on after [pause].
  Future<void> resume() async {
    if (!_paused) return;
    _clearPause();
    notifyListeners();
    await backend.resume();
  }

  /// The voice paused or resumed without us: the button and notification
  /// follow.
  void _onExternal(bool playing) {
    if (_status != ListenStatus.playing) return;
    if (!playing && !_paused) {
      _paused = true;
      _resumed = Completer<void>();
      notifyListeners();
    } else if (playing && _paused) {
      _clearPause();
      notifyListeners();
    }
  }

  void _clearPause() {
    _paused = false;
    _borrowed = false;
    final r = _resumed;
    _resumed = null;
    if (r != null && !r.isCompleted) r.complete();
  }

  bool isActive(List<Verse> group) =>
      _activeKey == group.first.id && _status != ListenStatus.idle;

  /// Files for [group]: Sanskrit (unless off) then meaning, per verse.
  List<String> filesFor(
    List<Verse> group,
    ContentLanguage lang,
    SanskritVoice voice,
  ) => [for (final v in group) ...listenFiles(v.id, lang.name, voice)];

  /// Download progress of the page being fetched, 0 to 1, while loading.
  double? get loadProgress => _loadProgress;
  double? _loadProgress;

  /// Starts Listen for [group], or stops it when it is already playing.
  ///
  /// Verse by verse: the tapped page's files download first, three at a
  /// time in reading order, while the background chapter download waits.
  /// Each verse plays as soon as its Sanskrit and meaning are on the phone:
  /// always the Sanskrit first, then the meaning. A file the server doesn't
  /// have yet is skipped with a note; a failed download is retried.
  Future<void> toggle(
    List<Verse> group, {
    required ContentLanguage lang,
    required ListenSettings settings,
    void Function(ListenNote note)? onNote,
    void Function(List<Verse> heard)? onListened,
    ListenTurn? turn,
    PlayOn? playOn,
  }) async {
    if (isActive(group)) {
      // Still getting the audio: a tap gives up on it (review M4). Before,
      // it did nothing on a slow network.
      // Playing on, the next page may still be coming: that is a pause.
      if (_status == ListenStatus.loading && !playingOn) return stop();
      // The button pauses and carries on (D68); Stop is in the
      // notification and lock screen.
      if (_paused) return resume();
      return pause();
    }
    final upNext = _upNext;
    await stop();
    playerLog(
      () =>
          'listen tap ${group.first.id}'
          '${playOn == null
              ? ''
              : playOn.wholeChapter
              ? ' chapter'
              : ' on'}',
    );
    _session = (
      group: group,
      lang: lang,
      settings: settings,
      onNote: onNote,
      onListened: onListened,
      turn: turn,
      playOn: turn == null ? null : playOn,
    );
    _startSession();
    // The timer stopped Listen after a finished verse, still on screen:
    // carry on with the next one, with the same timer again (D111).
    final s = _session!;
    if (upNext != null &&
        s.playOn != null &&
        upNext.page == group.first.id &&
        upNext.lang == lang) {
      if (s.playOn!.timer == null) setTimer(upNext.timer);
      if (upNext.next < group.length) {
        return _start(++_run, from: upNext.next, skipped: true);
      }
      final next = s.turn!(group, 1, look: true);
      if (next != null && !(s.playOn!.listEnd?.call(next) ?? false)) {
        playerLog(() => 'after the timer: ${next.first.id}');
        _session = _withGroup(s, next);
        _activeKey = next.first.id;
        _currentVerseId = next.first.id;
        _setStatus(ListenStatus.loading);
        // Active already, so the page turning does not stop it.
        s.turn!(group, 1);
        return _start(++_run, skipped: true);
      }
    }
    await _start(++_run);
  }

  /// Where Listen carries on when the sleep timer stopped it after a
  /// finished verse (D111): the page's first verse, the verse number on
  /// that page to play next (its length: the next page), and the timer.
  ({String page, int next, ContentLanguage lang, Duration timer})? _upNext;

  _Session? _session;

  /// The background track is playing; it runs on through Previous and Next.
  bool _bedPlaying = false;

  Future<void> _stopBed() {
    _bedPlaying = false;
    return backend.stopBed();
  }

  /// Plays the session's page from its verse number [from] on.
  Future<void> _start(int run, {int from = 0, bool skipped = false}) async {
    final (
      :lang,
      :settings,
      :onNote,
      :onListened,
      turn: _,
      playOn: _,
      group: _,
    ) = _session!;
    try {
      var check = !skipped;
      var follows = false;
      // Plays on page after page (D93) while [_listen] says to.
      while (true) {
        final group = _session!.group;
        final on = await _listen(
          run,
          group,
          group.sublist(from),
          lang,
          settings,
          onNote,
          onListened,
          checkVolume: check,
          follows: follows,
        );
        if (!on || run != _run) return;
        from = 0;
        check = false;
        follows = true;
      }
    } catch (e) {
      // Anything unexpected (a full disk, a player fault): never leave the
      // button stuck on "Getting audio".
      debugLog('listen: $e');
      if (run == _run) {
        await _stopBed();
        _reset();
        onNote?.call(ListenNote.failed);
      }
    }
  }

  // Previous and Next on the phone's player or a headset (D92) --------------

  /// Previous further into a verse than this starts the verse again.
  static const restartAfter = Duration(seconds: 3);

  /// Whether there is a verse before (-1) or after (+1) the one playing, on
  /// this page or the next.
  bool canSkip(int by) {
    final s = _session;
    if (s == null || _status == ListenStatus.idle) return false;
    final at = s.group.indexWhere((v) => v.id == _currentVerseId) + by;
    return (at >= 0 && at < s.group.length) ||
        s.turn?.call(s.group, by, look: true) != null;
  }

  /// Plays the verse before (-1) or after (+1), turning the page on screen
  /// when it is on another one. Listen never goes idle in between: Android
  /// would take the player away, and not let it back from the background.
  Future<void> skip(int by) async {
    final s = _session;
    if (s == null || _status == ListenStatus.idle) return;
    if (by < 0 && (versePosition > restartAfter || !canSkip(by))) {
      await seek(Duration.zero);
      return resume();
    }
    if (!canSkip(by)) return;
    var from = s.group.indexWhere((v) => v.id == _currentVerseId) + by;
    var group = s.group;
    if (from < 0 || from >= group.length) {
      group = s.turn!(s.group, by, look: true)!;
      from = by < 0 ? group.length - 1 : 0;
      _session = _withGroup(s, group);
    }
    final run = ++_run;
    final wasPaused = _paused;
    _clearPause();
    _endWords();
    _lengths = const [];
    _seekable = false;
    _activeKey = group.first.id;
    _currentVerseId = group[from].id;
    _loadProgress = 0;
    _setStatus(ListenStatus.loading);
    // Active already, so the page turning does not stop it (see [leave]).
    if (group != s.group) s.turn!(s.group, by);
    await backend.stop();
    // Only the background track is left to carry on.
    if (wasPaused && run == _run && !_paused) await backend.resume();
    if (run == _run) await _start(run, from: from, skipped: true);
  }

  /// The screen turned to the page [to]: Listen belongs to its page, so it
  /// stops, unless it is the one that turned it (D92).
  Future<void> leave(List<Verse> to) async {
    if (isActive(to)) return;
    // Moved away by hand: Listen reads the verse on screen, even after
    // coming back (D111).
    if (_upNext?.page != to.first.id) _upNext = null;
    final s = _session;
    // Playing on, Previous or Next on screen moves Listen with the page,
    // like any audio player's skip (D93).
    if (s != null && _playsOn && _status != ListenStatus.idle) {
      return _jump(s, to);
    }
    await stop();
  }

  /// Moves Listen to the page [to]. Paused stays paused (D102): the page is
  /// made ready, and sounds when the reader taps Resume or the call ends.
  Future<void> _jump(_Session s, List<Verse> to) async {
    _session = _withGroup(s, to);
    final run = ++_run;
    _endWords();
    _lengths = const [];
    _seekable = false;
    _activeKey = to.first.id;
    _currentVerseId = to.first.id;
    _setStatus(ListenStatus.loading);
    await backend.stop();
    // Stopping the voice lifts the backend's hold; put it back.
    if (run == _run && _paused) await backend.pause();
    if (run == _run) await _start(run, skipped: true);
  }

  static _Session _withGroup(_Session s, List<Verse> group) => (
    group: group,
    lang: s.lang,
    settings: s.settings,
    onNote: s.onNote,
    onListened: s.onListened,
    turn: s.turn,
    playOn: s.playOn,
  );

  /// Longest a page waits for one file before playing what it has.
  static const fileDeadline = Duration(seconds: 25);

  /// Longest wait for the server's file list when the phone has none.
  static const firstListWait = Duration(seconds: 4);

  /// Plays [verses] of the page [group]. True when Listen plays on: the
  /// session's page has turned to the next one, which plays next. [follows]:
  /// the page before has just been read to its end.
  Future<bool> _listen(
    int run,
    List<Verse> group,
    List<Verse> verses,
    ContentLanguage lang,
    ListenSettings settings,
    void Function(ListenNote note)? onNote,
    void Function(List<Verse> heard)? onListened, {
    bool checkVolume = true,
    bool follows = false,
  }) async {
    final sw = Stopwatch()..start();
    _activeKey = group.first.id;
    _currentVerseId = verses.first.id;
    _loadProgress = 0;
    _setStatus(ListenStatus.loading);
    _foreground++;
    var foregroundEnded = false;
    void endForeground() {
      if (foregroundEnded) return;
      foregroundEnded = true;
      _endForeground();
    }

    if (checkVolume) {
      unawaited(
        device.mediaVolume().then((v) {
          if (v < lowVolume && run == _run) onNote?.call(ListenNote.lowVolume);
        }),
      );
    }

    final voice = settings.sanskritVoice;
    List<String> wanted(AudioManifest? m) => [
      for (final p in filesFor(verses, lang, voice))
        if (m == null || m.files.containsKey(p)) p,
    ];
    // The copy on the phone, at once; the server is asked in the background.
    // With no copy yet (first use, or after "Delete downloaded audio"), wait
    // at most 4 s for the list, then fetch the files without it: a file the
    // server lacks answers 404 and plays the rest with a note.
    var manifest = await store.manifest().timeout(
      firstListWait,
      onTimeout: () => null,
    );
    // Files uploaded since: ask the server again, at most once a minute, and
    // never wait more than 4 s for it.
    if (manifest != null &&
        wanted(manifest).length < filesFor(verses, lang, voice).length &&
        DateTime.now().difference(store.manifestTried ?? DateTime(2000)) >
            const Duration(minutes: 1)) {
      final before = manifest;
      manifest = await store
          .manifest(refresh: true)
          .timeout(const Duration(seconds: 4), onTimeout: () => before);
    }
    if (run != _run) {
      endForeground();
      return false;
    }
    debugLog('listen: manifest ready at ${sw.elapsedMilliseconds} ms');
    final paths = wanted(manifest);
    if (paths.isEmpty) {
      endForeground();
      // Playing on: a page with no audio yet is passed over.
      if (playingOn && _turnOn(run, group)) return true;
      await _endSession();
      onNote?.call(ListenNote.partial);
      return false;
    }

    // Downloads in reading order, three at a time; each verse waits only
    // for its own two files.
    final futures = <String, Future<File?>>{};
    AudioFetchError? error;
    final failed = <String>{};
    final pool = _Pool(3);
    void fetch(String p) {
      failed.remove(p);
      // The deadline starts when the file's download starts, not while it
      // waits its turn behind the first three (review M5).
      futures[p] = pool
          .run(
            () => store
                .ensure(p)
                .timeout(
                  fileDeadline,
                  onTimeout: () =>
                      throw AudioFetchError('deadline', offline: true),
                ),
          )
          .then<File?>(
            (f) => f,
            onError: (Object e) {
              if (e is AudioFetchError) {
                if (!e.notFound) {
                  error ??= e;
                  failed.add(p);
                }
                return null;
              }
              throw e;
            },
          );
    }

    paths.forEach(fetch);

    /// Once Listen sounds, a verse whose audio can't be fetched is waited
    /// for, never passed over (D102): the page stays and the tanpura covers
    /// the wait. False when the network stayed away or the timer ran out.
    Future<bool> waitFor(List<String> mine) async {
      final waited = Stopwatch()..start();
      while (mine.any(failed.contains)) {
        // A pause doesn't count: it can last as long as the reader likes.
        if (_paused) {
          waited.stop();
          await _resumed?.future;
          waited.start();
        }
        if (run != _run || waited.elapsed >= waitForNetwork) return false;
        if (_timerLeft != null && _timerLeft! <= Duration.zero) return false;
        mine.where(failed.contains).toList().forEach(fetch);
        await Future.wait([for (final p in mine) futures[p]!]);
        if (run != _run) return false;
        if (mine.any(failed.contains)) await Future<void>.delayed(retryEvery);
      }
      return true;
    }

    final firstVerse = [
      for (final p in paths)
        if (p.endsWith('/${verses.first.id}.opus')) p,
    ];
    final ticker = Timer.periodic(const Duration(milliseconds: 150), (_) async {
      await _updateProgress(firstVerse, manifest);
    });
    unawaited(
      Future.wait(futures.values.map((f) => f.catchError((_) => null)))
          .whenComplete(endForeground),
    );

    // Playing on, the page started sounding long ago: the bar and the
    // tanpura carry on, and the button keeps its look.
    var started = false;
    var finished = false;
    var timeUp = false;
    var lost = false;
    // After a timer stop at the end of a verse: the verse on this page to
    // carry on with (D111).
    int? upNext;
    try {
      for (final v in verses) {
        // The sleep timer ran out: the verse that was playing has finished.
        if (_timerLeft != null && _timerLeft! <= Duration.zero) {
          timeUp = true;
          if (started) upNext = group.indexWhere((x) => x.id == v.id);
          break;
        }
        final all = listenFiles(v.id, lang.name, voice);
        final mine = all.where(futures.containsKey).toList();
        final files = <File>[];
        File? meaningFile;
        for (final p in mine) {
          final f = await futures[p]!;
          if (f != null) files.add(f);
          if (p == verseFile(lang.name, v.id)) meaningFile = f;
        }
        if (run != _run) return false;
        if ((started || playingOn) && mine.any(failed.contains)) {
          playerLog(() => 'verse ${v.id}: waiting for the network');
          final came = await waitFor(mine);
          if (run != _run) return false;
          if (!came) {
            timeUp = _timerLeft != null && _timerLeft! <= Duration.zero;
            lost = !timeUp;
            break;
          }
          files.clear();
          for (final p in mine) {
            final f = await futures[p]!;
            if (f != null) files.add(f);
            if (p == verseFile(lang.name, v.id)) meaningFile = f;
          }
        }
        playerLog(() => 'verse ${v.id}: ${files.length} files ready');
        if (files.isEmpty) continue;
        final items = <QueueItem>[
          if (started)
            PauseItem(v.id, gap)
          else if (follows && voice == SanskritVoice.off)
            PauseItem(v.id, pageGap),
          for (final (i, f) in files.indexed) ...[
            if (i > 0) PauseItem(v.id, gap),
            FileItem(v.id, f),
          ],
        ];
        // From the files' own headers: a few milliseconds.
        final lengths = backend is AudioSeeking
            ? await _lengthsOf(items)
            : const <Duration>[];
        if (run != _run) return false;
        _lengths = lengths;
        _learnRate(items, lengths);
        if (!started) {
          started = true;
          ticker.cancel();
          _loadProgress = null;
          // Before the status: the player's first line already has the
          // time left (D93).
          _ahead = _aheadOf(group, manifest, voice, lang);
          _setStatus(ListenStatus.playing);
          debugLog('listen: first sound at ${sw.elapsedMilliseconds} ms');
          unawaited(
            _startBed(manifest, settings, run).catchError((Object e) {
              // Stopped while the track was loading: nothing to play.
              debugLog('listen: background $e');
            }),
          );
          // The rest of each chapter on this page, in the background; it
          // waits while this page's own files download.
          final s = _session;
          if (s != null && s.playOn?.timer != null && s.turn != null) {
            // The daily verse on a timer (D101): its next verses are those
            // Next shows, often in other chapters, so only the next few.
            unawaited(_prefetchPages(s, group, lang, voice));
          } else {
            unawaited(
              _prefetchChapters(
                group,
                lang,
                voice,
                whole: _session?.playOn?.wholeChapter ?? false,
              ).then((limited) {
                if (limited && run == _run) {
                  onNote?.call(ListenNote.mobileData);
                }
              }),
            );
          }
        }
        if (files.length < all.length) {
          // Part of this verse is missing: say so once, keep playing.
          if (!_noted) {
            _noted = true;
            // Not on the server yet, or it failed to download.
            onNote?.call(
              error == null ? ListenNote.partial : ListenNote.failed,
            );
          }
        }
        if (_currentVerseId != v.id) {
          _currentVerseId = v.id;
          notifyListeners();
        }
        // Paused between verses: wait here, not in the middle of a file.
        while (_paused) {
          await _resumed?.future;
          if (run != _run) return false;
        }
        await backend.play(items, (i) {
          if (run == _run && i < items.length) {
            _onItem(
              items[i],
              meaningFile,
              lang.name,
              lengths.length == items.length ? lengths[i] : null,
            );
            _seekable = true;
            _moved.fire();
          }
        });
        if (run != _run) return false;
        _seekable = false;
        _endWords();
      }
      finished = started && !timeUp && !lost;
    } finally {
      ticker.cancel();
      _noted = false;
    }
    if (run != _run) return false;
    if (finished) onListened?.call(group);
    if (finished && playingOn && _turnOn(run, group)) return true;
    if (finished && _timerLeft != null && _timerLeft! <= Duration.zero) {
      upNext = group.length;
    }
    final total = _timerTotal;
    // Nothing played on this page, but earlier pages did: end softly.
    if (!started && playingOn && !timeUp && !lost && _turnOn(run, group)) {
      return true;
    }
    final wasOn = started || playingOn;
    await _endSession(fade: wasOn && _session?.playOn != null);
    if (run != _run) return false;
    if (upNext != null && total > Duration.zero) {
      _upNext = (page: group.first.id, next: upNext, lang: lang, timer: total);
    }
    if (lost || (!started && !timeUp)) {
      onNote?.call(
        error == null
            ? ListenNote.partial
            : error!.offline
            ? ListenNote.offline
            : ListenNote.failed,
      );
    }
    return false;
  }

  bool _noted = false;

  Future<void> _updateProgress(
    List<String> paths,
    AudioManifest? manifest,
  ) async {
    if (_status != ListenStatus.loading || paths.isEmpty) return;
    var got = 0;
    var total = 0;
    for (final p in paths) {
      final size = manifest?.files[p]?.size ?? 1;
      total += size;
      got += (await store.progressBytes(p)).clamp(0, size);
    }
    final v = total == 0 ? 0.0 : got / total;
    if (_status == ListenStatus.loading && v != _loadProgress) {
      _loadProgress = v;
      notifyListeners();
    }
  }

  Future<void> _startBed(
    AudioManifest? manifest,
    ListenSettings settings,
    int run,
  ) async {
    final bed = manifest?.bed;
    // Already playing: Next was pressed, and it carries on.
    if (bed == null || !settings.bedOn || _bedPlaying) return;
    // Still being started for the page before (playing on, D93, or a quick
    // second tap): wait for that, so the tanpura never begins twice.
    while (_bedStarting != null) {
      await _bedStarting;
      if (_bedPlaying) return;
    }
    final starting = Completer<void>();
    _bedStarting = starting.future;
    try {
      final f = await store.ensure(bed);
      if (run != _run || _status != ListenStatus.playing) return;
      _bedPlaying = true;
      await backend.startBed(f, settings.bedVolume);
      // Stopped while the track was loading: don't leave it playing.
      if (_status == ListenStatus.idle) await _stopBed();
    } on AudioFetchError {
      // Plays without the background track.
    } on FileSystemException catch (e) {
      // Saved audio deleted or the disk full mid-download: carry on
      // without the track instead of an unhandled error.
      debugLog('listen: background track not saved: $e');
    } finally {
      _bedStarting = null;
      starting.complete();
    }
  }

  Future<void>? _bedStarting;

  /// Listen taps in progress; the background chapter download waits for 0.
  int _foreground = 0;
  Completer<void>? _foregroundDone;

  void _endForeground() {
    if (_foreground > 0) _foreground--;
    if (_foreground == 0) {
      _foregroundDone?.complete();
      _foregroundDone = null;
    }
  }

  Future<void> _waitTurn() async {
    while (_foreground > 0) {
      await (_foregroundDone ??= Completer<void>()).future;
    }
  }

  /// Opening the app: get the file list and the background track ready,
  /// so the first tap only waits for its own verse.
  Future<void> warmUp() async {
    final m = await store.manifest();
    unawaited(replaceChanged());
    final bed = m?.bed;
    if (bed != null) {
      try {
        await store.ensure(bed);
      } on AudioFetchError {
        // Tried again on the first Listen.
      }
    }
  }

  /// Audio on this phone that we have re-recorded since is replaced by the
  /// new take, quietly and on Wi-Fi only (or mobile data, if the reader
  /// allowed it, D80). Only files already saved here are fetched. Runs when
  /// the app opens and when a new file list arrives (D107).
  Future<void> replaceChanged() async {
    // Already at it, perhaps from an older list: look once more after.
    _replaceAgain = true;
    if (_replacing) return;
    _replacing = true;
    try {
      while (_replaceAgain) {
        _replaceAgain = false;
        final gen = _deleteGen;
        final paths = await store.changed();
        if (paths.isEmpty || !await _mayDownload()) continue;
        var leftWifi = false;
        await store.fetchMissing(
          paths,
          workers: 2,
          onlyListed: true,
          // A Listen tap goes first, and Wi-Fi is asked again each time.
          waitTurn: () async {
            await _waitTurn();
            if (!await _mayDownload()) leftWifi = true;
          },
          cancelled: () => leftWifi || gen != _deleteGen,
        );
      }
    } finally {
      _replacing = false;
    }
  }

  bool _replacing = false;
  bool _replaceAgain = false;

  /// Counts "Delete downloaded audio", which also ends [replaceChanged].
  int _deleteGen = 0;

  Future<void> stop() async {
    _run++;
    _upNext = null;
    _loadProgress = null;
    _clearPause();
    if (_status == ListenStatus.idle) return;
    _reset();
    await backend.stop();
    await _stopBed();
  }

  // Playing on (D93) ---------------------------------------------------------

  /// Listen plays on to the next page by itself: a continuous session that
  /// has started sounding.
  bool get playingOn => _playsOn && _status != ListenStatus.idle && _sounded;
  bool _sounded = false;

  /// The session plays on, and the reader has not switched that off since.
  bool get _playsOn {
    final on = _session?.playOn;
    return on != null && (on.stillOn?.call() ?? true);
  }

  /// "Listen continuously" was switched in Settings: the button and the
  /// phone's player follow at once.
  void playsOnChanged() {
    if (_session?.playOn != null) notifyListeners();
  }

  /// The sleep timer's time left, or null when Listen stops at the end of
  /// the chapter (the default). Counts only while Listen plays.
  Duration? get timerLeft => _timerLeft;
  Duration? _timerLeft;
  Duration _timerTotal = Duration.zero;

  /// The choices on the moon's sheet, in minutes.
  static const timerChoices = [15, 30, 60];

  /// The daily verse plays on for this long unless the reader picks another
  /// time (D101, his call 24 Dec: everyone should meet "Listen
  /// continuously"). One value, easy to change.
  static const dailyTimer = Duration(minutes: 5);

  /// The moon's choices on the daily verse: no "end of the chapter" (D101).
  static const dailyTimerChoices = [5, 10, 15, 30, 60];

  /// True for a session that runs on a timer only (the daily verse).
  bool get timerOnly => _session?.playOn?.timer != null;

  /// The minutes of the timer that runs, for the sheet's mark.
  int? get timerChoice => _timerLeft == null ? null : _timerTotal.inMinutes;

  /// Sets the sleep timer, or back to the end of the chapter with null.
  /// The sleep timer runs out now, as its countdown would (tests).
  @visibleForTesting
  void debugTimeUp() {
    if (_timerLeft != null) _timerLeft = Duration.zero;
  }

  void setTimer(Duration? length) {
    _timerLeft = length;
    _timerTotal = length ?? Duration.zero;
    _playedAtTimer = _played;
    notifyListeners();
  }

  /// Time played in this session (pauses don't count).
  Duration _played = Duration.zero;
  Duration _playedAtTimer = Duration.zero;
  Timer? _clock;
  DateTime? _tickAt;

  /// Bytes still to play after the page now playing, until Listen stops.
  int _ahead = 0;

  /// Seconds of audio per byte, learned from the files played (about
  /// 32 kbit/s before the first one is measured).
  double _rate = 1 / 4000;
  double _ratedSeconds = 0;
  int _ratedBytes = 0;

  void _learnRate(List<QueueItem> items, List<Duration> lengths) {
    if (lengths.length != items.length) return;
    for (final (i, item) in items.indexed) {
      if (item is! FileItem) continue;
      try {
        _ratedBytes += item.file.lengthSync();
      } on FileSystemException {
        continue;
      }
      _ratedSeconds += lengths[i].inMilliseconds / 1000;
    }
    if (_ratedBytes > 0) _rate = _ratedSeconds / _ratedBytes;
  }

  void _startSession() {
    _sounded = false;
    _played = Duration.zero;
    _playedAtTimer = Duration.zero;
    _timerLeft = null;
    _timerTotal = Duration.zero;
    _ahead = 0;
    _clock?.cancel();
    _clock = null;
    if (_session?.playOn == null) return;
    final timer = _session!.playOn!.timer;
    if (timer != null) {
      _timerLeft = timer;
      _timerTotal = timer;
    }
    _tickAt = null;
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  /// Once a second while a continuous session is on: counts time played
  /// and the timer, and redraws the button when what it shows changes.
  void _tick() {
    final now = DateTime.now();
    final last = _tickAt;
    _tickAt = now;
    final running = _status != ListenStatus.idle && _sounded && !_paused;
    if (!running || last == null) return;
    final step = now.difference(last);
    _played += step;
    final t = _timerLeft;
    if (t != null) _timerLeft = t > step ? t - step : Duration.zero;
    final shown = (minutesLeft, (sessionProgress * 100).floor());
    if (shown != _shown) {
      _shown = shown;
      notifyListeners();
    }
  }

  (int?, int)? _shown;

  /// Time left in this session: the sleep timer, or the rest of the chapter
  /// (or list) estimated from the files' sizes. Null when not playing on.
  Duration? get sessionLeft {
    if (!playingOn) return null;
    final t = _timerLeft;
    if (t != null) return t;
    final verse = verseLength;
    var left = verse == null ? Duration.zero : verse - versePosition;
    if (left < Duration.zero) left = Duration.zero;
    final s = _session!;
    final at = s.group.indexWhere((v) => v.id == _currentVerseId);
    var bytes = _ahead;
    var verses = 0;
    for (final v in s.group.skip(at + 1)) {
      bytes += _sizes[v.id] ?? 0;
      verses++;
    }
    verses += _aheadVerses;
    final ms =
        (bytes * _rate * 1000).round() +
        verses * _pauses(s.settings.sanskritVoice).inMilliseconds;
    return left + Duration(milliseconds: ms);
  }

  /// About how long [verses] play, from their files' [bytes]: for the
  /// "Listen to this chapter" line.
  Duration estimate(int bytes, int verses, SanskritVoice voice) => Duration(
    milliseconds:
        (bytes * _rate * 1000).round() + verses * _pauses(voice).inMilliseconds,
  );

  /// Whole minutes left, rounded up, for the button.
  int? get minutesLeft {
    final l = sessionLeft;
    if (l == null) return null;
    return (l.inSeconds / 60).ceil().clamp(1, 999);
  }

  /// How far through the session Listen is, 0 to 1.
  double get sessionProgress {
    if (!playingOn) return 0;
    final t = _timerLeft;
    if (t != null) {
      final total = _timerTotal.inMilliseconds;
      return total == 0 ? 1 : 1 - t.inMilliseconds / total;
    }
    final played = (_played - _playedAtTimer).inMilliseconds;
    final left = sessionLeft?.inMilliseconds ?? 0;
    return played + left == 0 ? 0 : played / (played + left);
  }

  /// Sizes of what is read of the current page's verses, by id.
  Map<String, int> _sizes = const {};
  int _aheadVerses = 0;

  /// Bytes of the pages after [group] that will play before Listen stops,
  /// following the screen's own order (the reading path or the list).
  int _aheadOf(
    List<Verse> group,
    AudioManifest? manifest,
    SanskritVoice voice,
    ContentLanguage lang,
  ) {
    int size(String id) => [
      for (final p in listenFiles(id, lang.name, voice))
        manifest?.files[p]?.size ?? 0,
    ].fold(0, (a, b) => a + b);
    _sizes = {for (final v in group) v.id: size(v.id)};
    _aheadVerses = 0;
    final s = _session;
    if (s == null || s.playOn == null || s.turn == null) return 0;
    // On a timer only, the timer is the time left.
    if (s.playOn!.timer != null) return 0;
    var bytes = 0;
    var page = group;
    // At most one chapter's worth (the longest has 78 verses).
    for (var i = 0; i < 80; i++) {
      final next = s.turn!(page, 1, look: true);
      if (next == null || _stopsBefore(s, page, next, timer: false)) break;
      for (final v in next) {
        bytes += size(v.id);
        _aheadVerses++;
      }
      page = next;
    }
    return bytes;
  }

  /// Whether Listen stops before [next], coming from [page].
  bool _stopsBefore(
    _Session s,
    List<Verse> page,
    List<Verse> next, {
    bool timer = true,
  }) {
    final on = s.playOn!;
    if (on.listEnd?.call(next) ?? false) return true;
    final t = _timerLeft;
    if (timer && t != null) return t <= Duration.zero;
    return on.chapterStops && next.first.chapter != page.last.chapter;
  }

  /// Turns the screen to the page after [group] when Listen plays on, and
  /// makes it the session's page. False when it stops here.
  bool _turnOn(int run, List<Verse> group) {
    final s = _session;
    if (s == null || !_playsOn || run != _run) return false;
    final next = s.turn?.call(group, 1, look: true);
    if (next == null || _stopsBefore(s, group, next)) return false;
    playerLog(() => 'page ${next.first.id} follows ${group.first.id}');
    _session = _withGroup(s, next);
    _activeKey = next.first.id;
    _currentVerseId = next.first.id;
    _lengths = const [];
    _seekable = false;
    _endWords();
    notifyListeners();
    // Active already, so the page turning does not stop it (see [leave]).
    s.turn!(group, 1);
    return true;
  }

  /// How long the tanpura takes to fade at the end of a session.
  static const fadeOut = Duration(seconds: 3);

  Future<void> _endSession({bool fade = false}) async {
    final run = _run;
    if (fade && _bedPlaying) {
      final volume = _session?.settings.bedVolume ?? 0.3;
      const steps = 12;
      for (var i = steps - 1; i >= 0; i--) {
        await Future<void>.delayed(fadeOut ~/ steps);
        if (run != _run) return;
        await backend.setBedVolume(volume * i / steps);
      }
    }
    if (run != _run) return;
    await _stopBed();
    if (fade) await backend.setBedVolume(_session?.settings.bedVolume ?? 0.3);
    _reset();
  }

  /// Settings: background sound switched off while it plays.
  Future<void> stopBed() => _stopBed();

  /// Settings: the background volume changes while it plays.
  Future<void> setBedVolume(double v) => backend.setBedVolume(v);

  /// The one background chapter download. A new Listen replaces its list.
  List<String> _prefetchList = const [];
  int _prefetchGen = 0;

  /// True when only the next few verses were fetched because the phone is
  /// on mobile data (for the one-time note, D80).
  Future<bool> _prefetchChapters(
    List<Verse> group,
    ContentLanguage lang,
    SanskritVoice voice, {
    bool whole = false,
  }) async {
    final manifest = await store.manifest();
    final gen = ++_prefetchGen;
    // The whole chapter only on Wi-Fi; on mobile data just the next few
    // verses, so a tap never costs a prepaid reader megabytes they did not
    // ask for (review H6), unless they allowed mobile data (D80).
    final wifi = whole || await _mayDownload();
    if (gen != _prefetchGen) return false;
    var limited = false;
    // Start from the page and read forward, then wrap to the chapter start.
    final paths = <String>[];
    for (final ch in {for (final v in group) v.chapter}) {
      final ids = chapterVerseIds(ch);
      final at = ids.indexOf(group.last.id) + 1;
      final next = wifi
          ? [...ids.skip(at), ...ids.take(at)]
          : ids.skip(at).take(mobileAhead);
      if (!wifi && ids.length > at + mobileAhead) limited = true;
      for (final id in next) {
        paths.addAll(listenFiles(id, lang.name, voice));
      }
    }
    _prefetchList = [
      for (final p in paths)
        if (manifest == null || manifest.files.containsKey(p)) p,
    ];
    var leftWifi = false;
    await store.fetchMissing(
      _prefetchList,
      workers: 2,
      usePacks: wifi,
      waitTurn: () async {
        await _waitTurn();
        // Wi-Fi gone mid-way: stop rather than go on over mobile data.
        if (wifi && !await _mayDownload()) leftWifi = true;
      },
      cancelled: () => gen != _prefetchGen || (leftWifi && !whole),
    );
    return limited;
  }

  /// Verses fetched ahead after a Listen tap on mobile data (review H6).
  static const mobileAhead = 3;

  /// The next [mobileAhead] pages Next would show, single files only.
  Future<void> _prefetchPages(
    _Session s,
    List<Verse> group,
    ContentLanguage lang,
    SanskritVoice voice,
  ) async {
    final manifest = await store.manifest();
    final gen = ++_prefetchGen;
    final paths = <String>[];
    var page = group;
    for (var i = 0; i < mobileAhead; i++) {
      final next = s.turn!(page, 1, look: true);
      if (next == null) break;
      for (final v in next) {
        paths.addAll(listenFiles(v.id, lang.name, voice));
      }
      page = next;
    }
    _prefetchList = [
      for (final p in paths)
        if (manifest == null || manifest.files.containsKey(p)) p,
    ];
    await store.fetchMissing(
      _prefetchList,
      workers: 2,
      usePacks: false,
      waitTurn: _waitTurn,
      cancelled: () => gen != _prefetchGen,
    );
  }

  // Settings: download all and delete ----------------------------------------

  /// Progress of "Download all audio", 0 to 1, or null when not running.
  double? get downloadProgress => _downloadProgress;
  double? _downloadProgress;
  bool _cancelDownload = false;

  /// Counts "Download all" runs. A Stop or Pause lets the running loop
  /// finish its current file; a new run started meanwhile takes over, and
  /// the old loop then neither reports progress nor clears the new run's
  /// bar (pre-launch review, 22 Dec 2026).
  int _downloadRun = 0;

  /// Paused by the reader (D80): progress stays on screen with Resume.
  /// Files already on the phone are kept, so Resume carries on from there.
  double? get pausedAt => _pausedAt;
  double? _pausedAt;

  /// Pause or Stop while "Download all" runs (D80). Pause keeps the place
  /// on screen; Stop clears it. Downloaded files stay either way.
  void stopDownload({bool pause = false}) {
    if (_downloadProgress == null && _pausedAt == null) return;
    _cancelDownload = true;
    _pausedAt = pause ? (_downloadProgress ?? _pausedAt) : null;
    _endDownloadWait();
    if (!pause) {
      _downloadProgress = null;
    }
    notifyListeners();
  }

  /// Why "Download all" is standing still, or null while it moves (D115).
  DownloadWait? get downloadWait => _downloadWait;
  DownloadWait? _downloadWait;
  Completer<void>? _downloadWake;

  void _endDownloadWait() {
    _downloadWait = null;
    if (_downloadWake case final w? when !w.isCompleted) w.complete();
  }

  /// First and longest pause between two tries while the connection is gone.
  /// A try without a connection never reaches the server, so it costs none
  /// of the Worker's free requests.
  Duration downloadRetry = const Duration(seconds: 3);
  static const _longestRetry = 10;

  /// The total size of [lang] plus the chosen Sanskrit reading, from the
  /// file list, for the "about 65 MB" line (D80). Null when not known.
  Future<int?> downloadSize(
    List<String> verseIds,
    ContentLanguage lang,
    SanskritVoice voice,
  ) async {
    final manifest = await store.manifest();
    if (manifest == null) return null;
    var total = 0;
    for (final id in verseIds) {
      for (final p in listenFiles(id, lang.name, voice)) {
        total += manifest.files[p]?.size ?? 0;
      }
    }
    return total == 0 ? null : total;
  }

  /// Files the last "Download all" could not get (0 when complete), for a
  /// message once its look is agreed (review M3).
  int? downloadMissing;

  /// Downloads the chosen Sanskrit reading and meanings in [lang] for every
  /// verse. On mobile data that is not allowed yet, [onMobileData] is called
  /// to allow it: a tap on "Download all audio" is a clear choice (D113).
  /// Without it, Wi-Fi or allowed mobile data only (D80). Returns
  /// false when it may not download now.
  ///
  /// When the connection drops it waits and carries on by itself, until the
  /// reader pauses or stops it (D115).
  Future<bool> downloadAll(
    List<String> verseIds,
    ContentLanguage lang,
    SanskritVoice voice, {
    void Function()? onMobileData,
  }) async {
    // Already running and not being stopped: nothing to do. A run that is
    // being stopped or paused is replaced by this one.
    if (_downloadProgress != null && !_cancelDownload) return true;
    if (!await _mayDownload()) {
      // Neither Wi-Fi nor allowed mobile data: is there any connection?
      if (onMobileData == null || !await store.reachable()) return false;
      onMobileData();
      if (_downloadProgress != null && !_cancelDownload) return true;
    }
    final run = ++_downloadRun;
    bool superseded() => run != _downloadRun;
    _cancelDownload = false;
    _downloadProgress = _pausedAt ?? 0;
    _pausedAt = null;
    downloadMissing = null;
    notifyListeners();
    var manifest = await store.manifest(refresh: true);
    var missing = 0;
    var before = -1;
    var tries = 0;
    while (!superseded() && !_cancelDownload) {
      final paths = [
        for (final id in verseIds) ...listenFiles(id, lang.name, voice),
      ].where((p) => manifest?.files.containsKey(p) ?? true).toList();
      var leftWifi = false;
      var offline = false;
      final kept = await store.fetchMissing(
        paths,
        workers: 4,
        waitTurn: () async {
          await _waitTurn();
          // Wi-Fi only, unless allowed, for the whole download, not just its
          // start (review L12).
          if (!await _mayDownload()) leftWifi = true;
        },
        cancelled: () => superseded() || _cancelDownload || leftWifi,
        onOffline: () => offline = true,
        onProgress: (done, total) {
          if (superseded() || _cancelDownload) return;
          _downloadProgress = done / total;
          // Something arrived: no longer waiting.
          if (done > before) _downloadWait = null;
          notifyListeners();
        },
      );
      missing = paths.length - kept;
      if (missing == 0 || !(leftWifi || offline)) break;
      // The connection is gone: wait for it and carry on (D115).
      tries = kept > before ? 0 : tries + 1;
      before = kept;
      do {
        if (superseded() || _cancelDownload) break;
        _downloadWait = leftWifi ? DownloadWait.wifi : DownloadWait.internet;
        notifyListeners();
        final wake = _downloadWake = Completer<void>();
        await wake.future.timeout(
          downloadRetry * (tries + 1).clamp(1, _longestRetry),
          onTimeout: () {},
        );
        leftWifi = !await _mayDownload();
      } while (leftWifi);
      // The first try may have had no list of recordings at all.
      manifest ??= await store.manifest(refresh: true);
    }
    // A newer run owns the bar and the count now.
    if (superseded()) return true;
    // Paused or stopped by the reader: no "could not download" count.
    downloadMissing = _cancelDownload ? null : missing;
    _downloadProgress = null;
    _downloadWait = null;
    notifyListeners();
    return true;
  }

  /// Settings: another Sanskrit reading, or none, was chosen (D104). Listen
  /// stops, and nothing more of the old choice is fetched. True when
  /// "Download all" was running: the caller starts it for the new choice.
  Future<bool> sanskritChanged() async {
    _prefetchGen++;
    final downloading = _downloadProgress != null;
    // A paused percentage counted other files, so it goes too.
    stopDownload();
    await stop();
    return downloading;
  }

  /// Bytes on the phone, for Settings.
  Future<int> usedBytes() => store.usedBytes();

  Future<void> deleteAll() async {
    _cancelDownload = true;
    _pausedAt = null;
    _endDownloadWait();
    _prefetchGen++; // stops the background chapter download too
    _deleteGen++;
    await stop();
    await store.deleteAll();
    notifyListeners();
  }

  void _reset() {
    _clearPause();
    _status = ListenStatus.idle;
    _loadProgress = null;
    _activeKey = null;
    _currentVerseId = null;
    _session = null;
    _lengths = const [];
    _seekable = false;
    _endWords();
    _clock?.cancel();
    _clock = null;
    _sounded = false;
    _timerLeft = null;
    notifyListeners();
  }

  void _setStatus(ListenStatus s) {
    _status = s;
    if (s == ListenStatus.playing) _sounded = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _clock?.cancel();
    _positionSub?.cancel();
    spokenWord.dispose();
    reading.dispose();
    recited.dispose();
    _moved.dispose();
    backend.dispose();
    super.dispose();
  }
}

class _Signal extends ChangeNotifier {
  void fire() => notifyListeners();
}

/// Gives screens the Listen controller. Absent in most widget tests, where
/// the Listen button shows but does nothing.
class ListenScope extends InheritedNotifier<ListenController> {
  const ListenScope({
    super.key,
    required ListenController controller,
    required super.child,
  }) : super(notifier: controller);

  static ListenController? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ListenScope>()?.notifier;

  /// The controller without following it: for taps and lifecycle code, so
  /// a whole screen does not rebuild on every Listen progress tick (only
  /// the Listen button and the reading highlight, which use [of], need that).
  static ListenController? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ListenScope>()?.notifier;
}

/// Runs at most [size] jobs at once, in the order they were added.
class _Pool {
  _Pool(this.size);
  final int size;
  int _running = 0;
  final _waiting = <Completer<void>>[];

  Future<T> run<T>(Future<T> Function() job) async {
    if (_running >= size) {
      final c = Completer<void>();
      _waiting.add(c);
      await c.future;
    }
    _running++;
    try {
      return await job();
    } finally {
      _running--;
      if (_waiting.isNotEmpty) _waiting.removeAt(0).complete();
    }
  }
}
