import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

import 'listen_controller.dart';

/// Listen in the phone's media controls (11 Dec 2026): while it plays, the
/// notification and lock screen show the verse with Pause and Stop, and
/// Listen keeps playing after leaving the app. A headset button pauses too.
class ListenMediaSession extends BaseAudioHandler {
  ListenMediaSession(this.listen, {required this.titleFor}) {
    listen.addListener(_update);
  }

  final ListenController listen;

  /// The verse's name in the app language, such as "Verse 2.47".
  final String Function(String verseId) titleFor;

  /// Wires Listen to the phone's media controls. Without them (an error,
  /// or tests) Listen still plays inside the app as before.
  static Future<ListenMediaSession?> start(
    ListenController listen, {
    required String Function(String verseId) titleFor,
  }) async {
    // Android refusing the player is not thrown at us: audio_service only
    // reports it here, and Listen plays on with no controls. Say so in the
    // phone's log, in release builds too (D90).
    AudioService.asyncError.listen(
      (e) => debugPrint('media controls failed: $e'),
    );
    try {
      return await AudioService.init(
        builder: () => ListenMediaSession(listen, titleFor: titleFor),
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

  void _update() {
    final s = listen.status;
    if (s == ListenStatus.idle) {
      _shownVerse = null;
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
    if (id != null && id != _shownVerse) {
      _shownVerse = id;
      mediaItem.add(
        MediaItem(id: id, title: titleFor(id), album: 'Bhagavad Gita'),
      );
    }
    final loading = s == ListenStatus.loading;
    // While "Getting audio" the service already counts as playing, so it
    // starts while the app is in front (review AUD2-03).
    final playing = loading || (s == ListenStatus.playing && !listen.paused);
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          if (!loading) playing ? MediaControl.pause : MediaControl.play,
          MediaControl.stop,
        ],
        androidCompactActionIndices: loading ? const [0] : const [0, 1],
        systemActions: const {},
        playing: playing,
        processingState: loading
            ? AudioProcessingState.loading
            : AudioProcessingState.ready,
      ),
    );
  }

  @override
  Future<void> play() => listen.resume();

  @override
  Future<void> pause() => listen.pause();

  @override
  Future<void> stop() async {
    await listen.stop();
    await super.stop();
  }

  /// Swiping the app away from recent apps stops Listen.
  @override
  Future<void> onTaskRemoved() => stop();
}
