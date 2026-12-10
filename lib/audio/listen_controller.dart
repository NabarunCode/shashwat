import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models.dart';
import 'audio_store.dart';
import 'device_checks.dart';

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

  /// The background track (D31), looped quietly under the voice.
  Future<void> startBed(File file, double volume);
  Future<void> stopBed();
  Future<void> setBedVolume(double volume);
  Future<void> dispose();
}

/// Android playback with just_audio (ExoPlayer; no Google services).
class JustAudioBackend implements AudioBackend {
  final _voice = AudioPlayer();
  AudioPlayer? _bed;
  Completer<void>? _done;
  StreamSubscription<int?>? _indexSub;
  StreamSubscription<PlayerState>? _stateSub;

  @override
  Future<void> play(
    List<QueueItem> items,
    void Function(int index) onItem,
  ) async {
    await stop();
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
    unawaited(_voice.play());
    await done.future;
    await _cleanUp();
  }

  Future<void> _cleanUp() async {
    await _indexSub?.cancel();
    await _stateSub?.cancel();
    _indexSub = null;
    _stateSub = null;
  }

  @override
  Future<void> stop() async {
    await _voice.stop();
    final d = _done;
    if (d != null && !d.isCompleted) d.complete();
    await _cleanUp();
  }

  @override
  Future<void> startBed(File file, double volume) async {
    final bed = _bed ??= AudioPlayer();
    await bed.setFilePath(file.path);
    await bed.setLoopMode(LoopMode.one);
    await bed.setVolume(volume);
    unawaited(bed.play());
  }

  @override
  Future<void> stopBed() async => _bed?.stop();

  @override
  Future<void> setBedVolume(double volume) async => _bed?.setVolume(volume);

  @override
  Future<void> dispose() async {
    await _voice.dispose();
    await _bed?.dispose();
  }
}

enum ListenStatus { idle, loading, playing }

/// What the Listen button should tell the person after a tap.
enum ListenNote {
  /// Nothing to say.
  none,

  /// Media volume is muted or very low; audio still plays (D31).
  lowVolume,

  /// Not on the phone and no connection.
  offline,

  /// The server could not give the files.
  failed,
}

/// Settings that Listen reads. [AppState] provides them in the app.
abstract class ListenSettings {
  SanskritVoice get sanskritVoice;
  bool get bedOn;
  double get bedVolume;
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
  });

  final AudioStore store;
  final AudioBackend backend;
  final DeviceChecks device;

  /// Verse ids of a chapter, for the background download.
  final List<String> Function(int chapter) chapterVerseIds;

  /// The volume below which the low-volume note shows.
  static const lowVolume = 0.15;
  static const gap = Duration(milliseconds: 500);

  ListenStatus get status => _status;
  ListenStatus _status = ListenStatus.idle;

  /// First verse id of the page that is loading or playing.
  String? get activeKey => _activeKey;
  String? _activeKey;

  /// The verse being read aloud now (highlighted on grouped pages).
  String? get currentVerseId => _currentVerseId;
  String? _currentVerseId;

  int _run = 0;

  bool isActive(List<Verse> group) =>
      _activeKey == group.first.id && _status != ListenStatus.idle;

  /// Files for [group]: Sanskrit then meaning, per verse.
  List<String> filesFor(
    List<Verse> group,
    ContentLanguage lang,
    SanskritVoice voice,
  ) => [
    for (final v in group) ...[
      verseFile(sanskritSet(voice), v.id),
      verseFile(lang.name, v.id),
    ],
  ];

  /// Starts Listen for [group], or stops it when it is already playing.
  /// [onNote] is called with anything worth telling the person;
  /// [onListened] with the verses heard to the end.
  Future<void> toggle(
    List<Verse> group, {
    required ContentLanguage lang,
    required ListenSettings settings,
    void Function(ListenNote note)? onNote,
    void Function(List<Verse> heard)? onListened,
  }) async {
    if (isActive(group)) {
      await stop();
      return;
    }
    await stop();
    final run = ++_run;
    _activeKey = group.first.id;
    _currentVerseId = group.first.id;
    _setStatus(ListenStatus.loading);

    unawaited(
      device.mediaVolume().then((v) {
        if (v < lowVolume && run == _run) onNote?.call(ListenNote.lowVolume);
      }),
    );

    final manifest = await store.manifest();
    var paths = filesFor(group, lang, settings.sanskritVoice);
    // A set still being uploaded (for example Bengali) plays what exists.
    if (manifest != null) {
      paths = paths.where(manifest.files.containsKey).toList();
    }
    final files = <String, File>{};
    ListenNote? problem;
    if (paths.isEmpty) problem = ListenNote.failed;
    try {
      final got = await Future.wait(paths.map(store.ensure));
      for (final (i, p) in paths.indexed) {
        files[p] = got[i];
      }
    } on AudioFetchError catch (e) {
      problem = e.offline ? ListenNote.offline : ListenNote.failed;
    }
    if (run != _run) return;
    if (problem != null) {
      _reset();
      onNote?.call(problem);
      return;
    }

    // The rest of each chapter on this page, in the background.
    unawaited(_prefetchChapters(group, lang, settings.sanskritVoice));

    final items = <QueueItem>[];
    for (final v in group) {
      for (final p in [
        verseFile(sanskritSet(settings.sanskritVoice), v.id),
        verseFile(lang.name, v.id),
      ]) {
        final f = files[p];
        if (f == null) continue;
        if (items.isNotEmpty) items.add(PauseItem(v.id, gap));
        items.add(FileItem(v.id, f));
      }
    }

    _setStatus(ListenStatus.playing);
    final bed = manifest?.bed;
    if (bed != null && settings.bedOn) {
      try {
        await backend.startBed(await store.ensure(bed), settings.bedVolume);
      } on AudioFetchError {
        // Plays without the background track.
      }
    }
    var finished = false;
    try {
      await backend.play(items, (i) {
        if (run != _run || i >= items.length) return;
        if (_currentVerseId != items[i].verseId) {
          _currentVerseId = items[i].verseId;
          notifyListeners();
        }
      });
      finished = run == _run;
    } catch (e) {
      debugPrint('Listen: $e');
      if (run == _run) onNote?.call(ListenNote.failed);
    }
    await backend.stopBed();
    if (run != _run) return;
    _reset();
    if (finished) onListened?.call(group);
  }

  Future<void> stop() async {
    _run++;
    if (_status == ListenStatus.idle) return;
    _reset();
    await backend.stop();
    await backend.stopBed();
  }

  /// Settings: the background volume changes while it plays.
  Future<void> setBedVolume(double v) => backend.setBedVolume(v);

  Future<void> _prefetchChapters(
    List<Verse> group,
    ContentLanguage lang,
    SanskritVoice voice,
  ) async {
    final manifest = await store.manifest();
    for (final ch in {for (final v in group) v.chapter}) {
      final paths = [
        for (final id in chapterVerseIds(ch)) ...[
          verseFile(sanskritSet(voice), id),
          verseFile(lang.name, id),
        ],
      ].where((p) => manifest == null || manifest.files.containsKey(p));
      await store.fetchMissing(paths);
    }
  }

  // Settings: download all and delete ----------------------------------------

  /// Progress of "Download all audio", 0 to 1, or null when not running.
  double? get downloadProgress => _downloadProgress;
  double? _downloadProgress;
  bool _cancelDownload = false;

  /// Downloads the chosen Sanskrit reading and meanings in [lang] for every
  /// verse. Wi-Fi only (D31). Returns false when not on Wi-Fi.
  Future<bool> downloadAll(
    List<String> verseIds,
    ContentLanguage lang,
    SanskritVoice voice,
  ) async {
    if (_downloadProgress != null) return true;
    if (!await device.unmetered()) return false;
    _cancelDownload = false;
    _downloadProgress = 0;
    notifyListeners();
    final manifest = await store.manifest(refresh: true);
    final paths = [
      for (final id in verseIds) ...[
        verseFile(sanskritSet(voice), id),
        verseFile(lang.name, id),
      ],
    ].where((p) => manifest == null || manifest.files.containsKey(p)).toList();
    await store.fetchMissing(
      paths,
      cancelled: () => _cancelDownload,
      onProgress: (done, total) {
        _downloadProgress = done / total;
        notifyListeners();
      },
    );
    _downloadProgress = null;
    notifyListeners();
    return true;
  }

  /// Bytes on the phone, for Settings.
  Future<int> usedBytes() => store.usedBytes();

  Future<void> deleteAll() async {
    _cancelDownload = true;
    await stop();
    await store.deleteAll();
    notifyListeners();
  }

  void _reset() {
    _status = ListenStatus.idle;
    _activeKey = null;
    _currentVerseId = null;
    notifyListeners();
  }

  void _setStatus(ListenStatus s) {
    _status = s;
    notifyListeners();
  }

  @override
  void dispose() {
    backend.dispose();
    super.dispose();
  }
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
}
