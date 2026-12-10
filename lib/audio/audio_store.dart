import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'audio_config.dart';

/// Which Sanskrit reading plays first (D39): Aryan's spoken Sanskrit by
/// default, or the Vagdhenu chant.
enum SanskritVoice { spoken, chant }

/// Folder names inside `v1/` on the server and on the phone (DESIGN.md 8).
String sanskritSet(SanskritVoice v) => switch (v) {
  SanskritVoice.spoken => 'sa-spoken',
  SanskritVoice.chant => 'sa-chant',
};

/// `en/02/2.47.opus` for set `en` and verse `2.47`.
String verseFile(String set, String verseId) {
  final chapter = verseId.split('.').first.padLeft(2, '0');
  return '$set/$chapter/$verseId.opus';
}

/// Gets one file from the server. Throws [AudioFetchError] when it can't.
abstract class AudioFetcher {
  Future<List<int>> get(String path);
}

class AudioFetchError implements Exception {
  AudioFetchError(this.message, {this.offline = false});
  final String message;

  /// No connection at all (as opposed to a server answer).
  final bool offline;
  @override
  String toString() => 'AudioFetchError($message)';
}

/// The real fetcher: a signed GET to the Worker (D42).
class WorkerFetcher implements AudioFetcher {
  WorkerFetcher({String? baseUrl, String? key, DateTime Function()? clock})
    : _base = baseUrl ?? audioBaseUrl,
      _key = key ?? audioSigningKey(),
      _clock = clock ?? DateTime.now;

  final String _base;
  final String _key;
  final DateTime Function() _clock;
  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 15);

  /// `?t=<seconds>&s=<HMAC-SHA256 of "/v1/<path>\n<t>">`, as the Worker checks.
  Uri signedUri(String path) {
    final p = '/$audioVersion/$path';
    final t = (_clock().millisecondsSinceEpoch ~/ 1000).toString();
    final s = Hmac(sha256, utf8.encode(_key)).convert(utf8.encode('$p\n$t'));
    return Uri.parse('$_base$p?t=$t&s=$s');
  }

  @override
  Future<List<int>> get(String path) async {
    try {
      final req = await _client.getUrl(signedUri(path));
      final res = await req.close().timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) {
        await res.drain<void>();
        throw AudioFetchError('HTTP ${res.statusCode} for $path');
      }
      final out = BytesBuilder(copy: false);
      await for (final chunk in res.timeout(const Duration(seconds: 30))) {
        out.add(chunk);
      }
      return out.takeBytes();
    } on SocketException catch (e) {
      throw AudioFetchError(e.message, offline: true);
    } on HandshakeException catch (e) {
      throw AudioFetchError(e.message, offline: true);
    } on TimeoutException {
      throw AudioFetchError('timeout', offline: true);
    } on HttpException catch (e) {
      throw AudioFetchError(e.message, offline: true);
    }
  }
}

/// One entry of `v1/manifest.json`: size in bytes and the first 16 hex
/// digits of the file's SHA-256.
typedef ManifestEntry = ({int size, String hash});

class AudioManifest {
  AudioManifest(this.files, {this.bed});

  final Map<String, ManifestEntry> files;

  /// The background track (D31), once one is chosen: `bed/<name>.opus`.
  final String? bed;

  factory AudioManifest.fromJson(Map<String, dynamic> j) {
    final raw = (j['files'] as Map?) ?? const {};
    return AudioManifest({
      for (final e in raw.entries)
        e.key as String: (
          size: (e.value as List)[0] as int,
          hash: (e.value as List)[1] as String,
        ),
    }, bed: j['bed'] as String?);
  }
}

/// Audio files on the phone, in the app's private storage, with the same
/// paths as the server: `<root>/v1/en/02/2.47.opus` (D31). Every download is
/// checked against the manifest's size and checksum, written to a temporary
/// file and then renamed, so a cut-off download never plays. A verse that
/// is re-recorded on the server has a new checksum and is fetched again.
class AudioStore {
  AudioStore({required Directory root, required AudioFetcher fetcher})
    : _dir = Directory('${root.path}/$audioVersion'),
      _fetcher = fetcher; // ignore: prefer_initializing_formals

  final Directory _dir;
  final AudioFetcher _fetcher;

  File _file(String path) => File('${_dir.path}/$path');
  File get _indexFile => File('${_dir.path}/local.json');
  File get _manifestFile => File('${_dir.path}/manifest.json');

  /// path -> checksum of the copy on the phone.
  Map<String, String>? _index;
  AudioManifest? _manifest;
  DateTime? _manifestFetched;

  Future<Map<String, String>> _loadIndex() async {
    if (_index != null) return _index!;
    try {
      final j = jsonDecode(await _indexFile.readAsString()) as Map;
      _index = j.map((k, v) => MapEntry(k as String, v as String));
    } catch (_) {
      _index = {};
    }
    return _index!;
  }

  /// Saves the index. Downloads run side by side, so saves queue up and
  /// never write the same temporary file at once.
  Future<void> _saveIndex() => _saving = _saving.then((_) async {
    await _dir.create(recursive: true);
    final tmp = File('${_indexFile.path}.tmp');
    await tmp.writeAsString(jsonEncode(_index ?? {}));
    await tmp.rename(_indexFile.path);
  });

  Future<void> _saving = Future.value();

  /// The manifest: the copy on the phone, refreshed from the server at most
  /// once per open of the app (or when [refresh] is set). Null when there is
  /// no copy and the server can't be reached.
  Future<AudioManifest?> manifest({bool refresh = false}) async {
    if (_manifest != null && !refresh && _manifestFetched != null) {
      return _manifest;
    }
    try {
      final bytes = await _fetcher.get('manifest.json');
      final m = AudioManifest.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
      );
      await _dir.create(recursive: true);
      await _manifestFile.writeAsBytes(bytes);
      _manifestFetched = DateTime.now();
      return _manifest = m;
    } on AudioFetchError {
      if (_manifest != null) return _manifest;
      try {
        return _manifest = AudioManifest.fromJson(
          jsonDecode(await _manifestFile.readAsString())
              as Map<String, dynamic>,
        );
      } catch (_) {
        return null;
      }
    } on FormatException {
      return _manifest;
    }
  }

  /// True when [path] is on the phone and matches the manifest (or there
  /// is no manifest to compare with).
  Future<bool> has(String path) async {
    final index = await _loadIndex();
    final local = index[path];
    if (local == null || !await _file(path).exists()) return false;
    final want = _manifest?.files[path];
    return want == null || want.hash == local;
  }

  /// The file for [path], downloading it first when needed. Throws
  /// [AudioFetchError] when it is not on the phone and can't be fetched.
  Future<File> ensure(String path) {
    // The background chapter download and a Listen tap can ask for the same
    // file at once: share one download.
    final running = _inflight[path];
    if (running != null) return running;
    final f = _ensure(path).whenComplete(() {
      _inflight.remove(path);
    });
    return _inflight[path] = f;
  }

  final _inflight = <String, Future<File>>{};

  Future<File> _ensure(String path) async {
    if (await has(path)) return _file(path);
    final want = _manifest?.files[path];
    final bytes = await _fetcher.get(path);
    final hash = shortHash(bytes);
    if (want != null && (want.size != bytes.length || want.hash != hash)) {
      throw AudioFetchError('checksum mismatch for $path');
    }
    final f = _file(path);
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.part');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(f.path);
    (await _loadIndex())[path] = hash;
    await _saveIndex();
    return f;
  }

  /// Fetches every path in [paths] that is missing, one at a time, in the
  /// background. Stops quietly at the first network failure.
  Future<int> fetchMissing(
    Iterable<String> paths, {
    void Function(int done, int total)? onProgress,
    bool Function()? cancelled,
  }) async {
    final list = paths.toList();
    var done = 0;
    for (final p in list) {
      if (cancelled?.call() ?? false) break;
      try {
        await ensure(p);
      } on AudioFetchError catch (e) {
        if (e.offline) break;
      }
      done++;
      onProgress?.call(done, list.length);
    }
    return done;
  }

  /// Bytes used by downloaded audio.
  Future<int> usedBytes() async {
    if (!await _dir.exists()) return 0;
    var total = 0;
    await for (final e in _dir.list(recursive: true)) {
      if (e is File && e.path.endsWith('.opus')) total += await e.length();
    }
    return total;
  }

  /// Settings, "Delete downloaded audio".
  Future<void> deleteAll() async {
    _index = {};
    if (await _dir.exists()) await _dir.delete(recursive: true);
    _manifestFetched = null;
  }

  static String shortHash(List<int> bytes) =>
      sha256.convert(bytes).toString().substring(0, 16);
}
