import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'audio_store.dart' show playerLog;
import 'device_checks.dart';
import 'listen_controller.dart';

/// Listen in the phone's media controls (11 Dec 2026): while it plays, the
/// notification and lock screen show the verse with Previous, Pause and Next
/// (D92), and
/// Listen keeps playing after leaving the app. A headset button pauses too.
class ListenMediaSession extends BaseAudioHandler {
  ListenMediaSession(
    this.listen, {
    required this.titleFor,
    required this.appLine,
    this.sessionLine,
    this.artFor,
    this.clearPlayer,
    this.keepProtected,
    this.keepFor = const Duration(minutes: 10),
  }) {
    listen.addListener(_update);
    listen.moved.addListener(_update);
  }

  final ListenController listen;

  /// The verse's name in the app language, such as "Verse 2.47".
  final String Function(String verseId) titleFor;

  /// The line under the verse, naming the app in the app language:
  /// "Shashwat · Bhagavad Gita". Android names no app on its player (D91).
  final String Function() appLine;

  /// The same line while Listen plays on (D93, his pick 23 Dec): time left
  /// for the whole session, such as "18 min left · Shashwat". The bar stays
  /// the verse's own (D92). Null: the app line throughout.
  final String Function(int minutes)? sessionLine;

  /// A file holding the verse's own picture, shown behind the player (D91),
  /// or null for a player without one.
  final Future<Uri?> Function(String verseId)? artFor;

  /// Removes the player's notification; null in tests.
  final Future<void> Function()? clearPlayer;

  /// Tells Android's side whether a pause keeps the player protected; null
  /// in tests.
  final Future<void> Function(bool keep)? keepProtected;

  /// How long a call may keep it, Google's own limit for a passing pause.
  final Duration keepFor;

  /// What Android's side was last told, null when a new player may have
  /// started since.
  bool? _keeps;

  /// Paused with the protection kept, and when that ends.
  Timer? _keptUntil;
  bool _keptTooLong = false;

  /// A call or another app's sound only borrows the sound, so Listen keeps
  /// Android's protection meanwhile (D97): in the background Android gives
  /// it back only for a tap, and without it Android 17 plays the rest of the
  /// verse in silence. Any other pause gives it up, so that the player can be
  /// swiped away. Called before the pause is passed on.
  void _protect({required bool paused}) {
    if (!paused) {
      _keptUntil?.cancel();
      _keptUntil = null;
      _keptTooLong = false;
      return;
    }
    if (!listen.borrowed) _keptTooLong = false;
    final keep = listen.borrowed && !_keptTooLong;
    if (keep != _keeps) {
      _keeps = keep;
      playerLog(() => 'protection ${keep ? 'kept' : 'given up'}');
      unawaited(keepProtected?.call(keep));
    }
    if (keep) {
      _keptUntil ??= Timer(keepFor, () {
        _keptTooLong = true;
        _update();
      });
    } else if (_keptUntil != null) {
      _keptUntil!.cancel();
      _keptUntil = null;
      // audio_service gives it up only as playing turns into paused.
      playbackState.add(
        playbackState.value.copyWith(
          playing: true,
          processingState: AudioProcessingState.buffering,
        ),
      );
    }
  }

  /// audio_service's own notification id (AudioService.java).
  static const _notificationId = 1124;

  /// audio_service removes the player when Listen ends, but on a busy phone
  /// Android can ignore that while the notification still belongs to the
  /// playing service, and a dead player stays in the shade (seen once on the
  /// Android 13 emulator, D90). Ask again once things have settled.
  void _clearLeftover() {
    final clear = clearPlayer;
    if (clear == null) return;
    Timer(const Duration(seconds: 1), () async {
      if (listen.status != ListenStatus.idle) return;
      try {
        await clear();
      } catch (e) {
        debugPrint('media controls not cleared: $e');
      }
    });
  }

  /// Wires Listen to the phone's media controls. Without them (an error,
  /// or tests) Listen still plays inside the app as before.
  static Future<ListenMediaSession?> start(
    ListenController listen, {
    required String Function(String verseId) titleFor,
    required String Function() appLine,
    String Function(int minutes)? sessionLine,
    Future<Uri?> Function(String verseId)? artFor,
  }) async {
    // Android refusing the player is not thrown at us: audio_service only
    // reports it here, and Listen plays on with no controls. Say so in the
    // phone's log, in release builds too (D90).
    AudioService.asyncError.listen(
      (e) => debugPrint('media controls failed: $e'),
    );
    try {
      return await AudioService.init(
        builder: () => ListenMediaSession(
          listen,
          titleFor: titleFor,
          appLine: appLine,
          sessionLine: sessionLine,
          artFor: artFor,
          clearPlayer: () =>
              FlutterLocalNotificationsPlugin().cancel(id: _notificationId),
          keepProtected: const DeviceChecks().keepProtected,
        ),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'in.shashwat.gita.listen',
          androidNotificationChannelName: 'Listen',
          androidNotificationIcon: 'drawable/ic_stat_listen',
          androidStopForegroundOnPause: true,
        ),
      );
    } catch (e) {
      debugPrint('media controls unavailable: $e');
      return null;
    }
  }

  String? _shownVerse;

  /// The verse as the phone's player should show it.
  MediaItem? _item;
  Timer? _next;
  final _sinceSent = Stopwatch();

  /// Gives [item] to the phone, at once or [itemGap] after the last one, and
  /// then only the newest. audio_service hands each one over on a thread of
  /// its own, so two close together can arrive the wrong way round: the
  /// verse's length was lost that way, and the bar stayed empty (seen once
  /// in four on the Android 13 emulator, D92).
  void _show(MediaItem item) {
    _item = item;
    if (_next != null) return;
    final wait = _sinceSent.isRunning
        ? itemGap - _sinceSent.elapsed
        : Duration.zero;
    void send() {
      _next = null;
      _sinceSent
        ..reset()
        ..start();
      final latest = _item;
      if (latest != null) mediaItem.add(latest);
    }

    wait > Duration.zero ? _next = Timer(wait, send) : send();
  }

  static const itemGap = Duration(milliseconds: 300);

  /// The picture follows a moment later: the player never waits for it.
  Future<void> _addArt(MediaItem item) async {
    final Uri? art;
    try {
      art = await artFor?.call(item.id);
    } catch (e) {
      debugPrint('no picture for the player: $e');
      return;
    }
    final shown = _item;
    if (art != null && _shownVerse == item.id && shown != null) {
      _show(shown.copyWith(artUri: art));
    }
  }

  void _update() {
    final s = listen.status;
    if (s == ListenStatus.idle) {
      if (_shownVerse != null) _clearLeftover();
      _shownVerse = null;
      _item = null;
      _next?.cancel();
      _next = null;
      _protect(paused: false);
      _keeps = null;
      playbackState.add(
        playbackState.value.copyWith(
          controls: const [],
          playing: false,
          processingState: AudioProcessingState.idle,
        ),
      );
      return;
    }
    final id = listen.currentVerseId;
    final length = listen.verseLength;
    final left = listen.playingOn ? listen.minutesLeft : null;
    final line = left != null && sessionLine != null
        ? sessionLine!(left)
        : appLine();
    if (id != null && id != _shownVerse) {
      _shownVerse = id;
      final item = MediaItem(
        id: id,
        title: titleFor(id),
        artist: line,
        duration: length,
      );
      _show(item);
      unawaited(_addArt(item));
    } else if (_item != null &&
        ((length != null && _item!.duration != length) ||
            _item!.artist != line)) {
      // The length is known once the verse's files are on the phone (D92);
      // the time left changes once a minute while playing on (D93).
      _show(_item!.copyWith(duration: length ?? _item!.duration, artist: line));
    }
    final loading = s == ListenStatus.loading;
    // While "Getting audio" the service already counts as playing, so it
    // starts while the app is in front (review AUD2-03).
    // A continuous session paused while its next page loads counts as
    // paused (D93).
    final playing = (loading || s == ListenStatus.playing) && !listen.paused;
    _protect(paused: !playing);
    // No Stop (D92): paused, the player can be swiped away, as in any app.
    final controls = [
      if (listen.canSkip(-1)) MediaControl.skipToPrevious,
      playing ? MediaControl.pause : MediaControl.play,
      if (listen.canSkip(1)) MediaControl.skipToNext,
    ];
    playbackState.add(
      playbackState.value.copyWith(
        controls: controls,
        androidCompactActionIndices: [
          for (var i = 0; i < controls.length; i++) i,
        ],
        // Makes the progress bar draggable (D92).
        systemActions: length == null ? const {} : const {MediaAction.seek},
        updatePosition: listen.versePosition,
        playing: playing,
        processingState: loading
            ? AudioProcessingState.loading
            : AudioProcessingState.ready,
      ),
    );
  }

  @override
  Future<void> play() {
    playerLog(() => 'player play');
    return listen.resume();
  }

  @override
  Future<void> pause() {
    playerLog(() => 'player pause');
    // Still fetching the audio: give up on it, as the button in the app.
    // Playing on (D93), the next page may be coming: that is a pause.
    return listen.status == ListenStatus.loading && !listen.playingOn
        ? listen.stop()
        : listen.pause();
  }

  @override
  Future<void> skipToNext() {
    playerLog(() => 'Next ${listen.currentVerseId}');
    return listen.skip(1);
  }

  @override
  Future<void> skipToPrevious() {
    playerLog(() => 'Previous ${listen.currentVerseId}');
    return listen.skip(-1);
  }

  /// The progress bar was dragged (D92).
  @override
  Future<void> seek(Duration position) => listen.seek(position);

  @override
  Future<void> stop() async {
    await listen.stop();
    await super.stop();
  }

  /// Swiping the app away from recent apps stops Listen.
  @override
  Future<void> onTaskRemoved() => stop();
}
