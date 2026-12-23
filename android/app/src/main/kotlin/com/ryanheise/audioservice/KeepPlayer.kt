package com.ryanheise.audioservice

/// Whether the next pause keeps the player's foreground service (D97).
///
/// Why: audio_service has one fixed setting for every pause. We want the
/// service kept while a call borrows the sound, because Android doesn't let
/// an app in the background take it back, and Android 17 then plays Listen
/// in silence. After any other pause it goes, so the player can be swiped
/// away.
///
/// This file is in audio_service's package because the running service is
/// visible only there; nothing in the library is changed. pubspec.yaml pins
/// the version. To drop it: when audio_service can keep the service for a
/// passing interruption by itself, use that and delete this file, the
/// "keepProtected" call in MainActivity.kt and `_protect` in
/// lib/audio/media_session.dart.
fun keepPlayer(keep: Boolean) {
    AudioService.instance?.config?.androidStopForegroundOnPause = !keep
}
