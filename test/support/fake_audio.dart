// Fakes for Listen in widget tests: a server that answers from a map and a
// player that only records what it was asked to play.
import 'dart:convert';
import 'dart:io';

import 'package:shashwat/audio/audio_config.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';

class MapFetcher implements AudioFetcher {
  MapFetcher(this.files);
  final Map<String, List<int>> files;
  @override
  Future<List<int>> get(
    String path, {
    void Function(int received)? onBytes,
  }) async {
    final f = files[path];
    if (f == null) throw AudioFetchError('404');
    return f;
  }
}

class SilentBackend implements AudioBackend {
  @override
  Future<void> play(List<QueueItem> items, void Function(int) onItem) async {}
  @override
  Future<void> stop() async {}
  @override
  set onExternalChange(void Function(bool playing)? callback) {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  @override
  Future<void> startBed(File file, double volume) async {}
  @override
  Future<void> stopBed() async {}
  @override
  Future<void> setBedVolume(double volume) async {}
  @override
  Future<void> dispose() async {}
}

/// A manifest that has a background sound, as the live one does (D43).
Map<String, List<int>> serverWithBed() {
  final files = <String, List<int>>{
    'bed/tanpura.opus': utf8.encode('bed'),
    'en/02/2.47.opus': utf8.encode('audio'),
  };
  files[audioList] = utf8.encode(
    jsonEncode({
      'files': {
        for (final e in files.entries)
          e.key: [e.value.length, AudioStore.shortHash(e.value)],
      },
      'bed': 'bed/tanpura.opus',
    }),
  );
  return files;
}
