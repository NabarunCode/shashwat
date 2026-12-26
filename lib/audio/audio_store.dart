import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'audio_config.dart';

/// Which Sanskrit reading plays first (D39): Aryan's spoken Sanskrit by
/// default, the Vagdhenu chant, or none, so Listen reads only the meaning
/// (D104).
enum SanskritVoice { spoken, chant, off }

/// Folder names inside `v1/` on the server and on the phone (DESIGN.md 8);
/// null when the Sanskrit is off.
String? sanskritSet(SanskritVoice v) => switch (v) {
  SanskritVoice.spoken => 'sa-spoken',
  SanskritVoice.chant => 'sa-chant',
  SanskritVoice.off => null,
};

/// `en/02/2.47.opus` for set `en` and verse `2.47`.
String verseFile(String set, String verseId) {
  final chapter = verseId.split('.').first.padLeft(2, '0');
  return '$set/$chapter/$verseId.opus';
}

/// What Listen reads for a verse, in order: the Sanskrit, unless it is off
/// (D104), then the meaning in [lang].
List<String> listenFiles(String verseId, String lang, SanskritVoice voice) => [
  if (sanskritSet(voice) case final set?) verseFile(set, verseId),
  verseFile(lang, verseId),
];

/// The chapter pack holding [path] (`en/02/2.47.opus` -> `en/02`), or null
/// for files that are not verse audio (the background track). D74.
String? packKeyOf(String path) {
  final parts = path.split('/');
  if (parts.length != 3 || parts[0] == 'bed') return null;
  return '${parts[0]}/${parts[1]}';
}

/// Where a chapter pack sits on the server: `packs/en/02.pack`.
String packFile(String key) => 'packs/$key.pack';

/// The files inside a chapter pack (D74). A pack is
///   "SHPK1\n", a 4-byte big-endian header length, a UTF-8 JSON header
///   {"files": [[path, size, short hash], ...]}, then the files' bytes
///   one after another in the header's order.
/// Throws [FormatException] when the bytes are not a whole pack, unless
/// [cut]: then the files that arrived whole come back.
List<({String path, String hash, Uint8List bytes})> readPack(
  List<int> raw, {
  bool cut = false,
}) {
  final b = raw is Uint8List ? raw : Uint8List.fromList(raw);
  const magic = 'SHPK1\n';
  if (b.length < 10 || String.fromCharCodes(b.sublist(0, 6)) != magic) {
    throw const FormatException('not a pack');
  }
  final headerLen = ByteData.sublistView(b, 6, 10).getUint32(0);
  if (10 + headerLen > b.length) throw const FormatException('cut off');
  final header = jsonDecode(
    utf8.decode(b.sublist(10, 10 + headerLen)),
  ) as Map<String, dynamic>;
  var at = 10 + headerLen;
  final out = <({String path, String hash, Uint8List bytes})>[];
  for (final e in header['files'] as List) {
    final path = e[0] as String;
    final size = e[1] as int;
    if (at + size > b.length) {
      if (cut) break;
      throw const FormatException('cut off');
    }
    out.add((
      path: path,
      hash: e[2] as String,
      bytes: Uint8List.sublistView(b, at, at + size),
    ));
    at += size;
  }
  return out;
}

/// Gets one file from the server. Throws [AudioFetchError] when it can't.
abstract class AudioFetcher {
  /// [onBytes] is told the bytes received so far, for progress.
  Future<List<int>> get(String path, {void Function(int received)? onBytes});
}

class AudioFetchError implements Exception {
  AudioFetchError(
    this.message, {
    this.offline = false,
    this.retry = false,
    this.notFound = false,
    this.received,
  });
  final String message;

  /// No connection at all (as opposed to a server answer).
  final bool offline;

  /// A busy or failing server (5xx, 429): worth another try.
  final bool retry;

  /// The server has no such file (404): not recorded or uploaded yet.
  final bool notFound;

  /// What had arrived when the connection broke, for a chapter pack: the
  /// whole verses in it are kept (D115).
  final List<int>? received;
  @override
  String toString() => 'AudioFetchError($message)';
}

/// The real fetcher: a signed GET to the Worker (D42).
///
/// Phone networks often drop a kept-alive connection without telling the
/// phone; a request sent on it then hangs. So every attempt has short
/// limits (connect, first byte, and any pause in the data), and a retry
/// starts on a fresh connection. Three attempts in all.
class WorkerFetcher implements AudioFetcher {
  WorkerFetcher({
    String? baseUrl,
    String? key,
    DateTime Function()? clock,
    this.connectTimeout = const Duration(seconds: 5),
    this.stallTimeout = const Duration(seconds: 5),
    this.attempts = 3,
  }) : _base = baseUrl ?? audioBaseUrl,
       _key = key ?? audioSigningKey(),
       _clock = clock ?? DateTime.now;

  final String _base;
  final String _key;
  final DateTime Function() _clock;
  final Duration connectTimeout;

  /// Longest wait for the first byte, or between two pieces of data.
  final Duration stallTimeout;
  final int attempts;

  HttpClient? _client;
  HttpClient _newClient() => HttpClient()
    ..connectionTimeout = connectTimeout
    ..idleTimeout = const Duration(seconds: 5);

  /// `?t=<seconds>&s=<HMAC-SHA256 of "/v1/<path>\n<t>">`, as the Worker checks.
  Uri signedUri(String path) {
    final p = '/$audioVersion/$path';
    final t = (_clock().millisecondsSinceEpoch ~/ 1000).toString();
    final s = Hmac(sha256, utf8.encode(_key)).convert(utf8.encode('$p\n$t'));
    return Uri.parse('$_base$p?t=$t&s=$s');
  }

  @override
  Future<List<int>> get(
    String path, {
    void Function(int received)? onBytes,
  }) async {
    AudioFetchError? last;
    for (var i = 0; i < attempts; i++) {
      if (i > 0) {
        // New connections from here on: the last one may have been dead.
        // Downloads already running on the old client finish normally.
        _client?.close();
        _client = null;
        await Future<void>.delayed(Duration(milliseconds: 300 * i));
      }
      final sw = Stopwatch()..start();
      try {
        final bytes = await _once(path, onBytes);
        debugLog(
          'audio: $path ${bytes.length} B in '
          '${sw.elapsedMilliseconds} ms (attempt ${i + 1})',
        );
        return bytes;
      } on AudioFetchError catch (e) {
        debugLog(
          'audio: $path failed after ${sw.elapsedMilliseconds} ms '
          '(attempt ${i + 1}): ${e.message}',
        );
        last = e;
        // A clear answer from the server (403, 404) won't change on retry.
        if (!e.offline && !e.retry) break;
        // A pack cut off half way: keep what came, never fetch it again from
        // the start (D115).
        if (e.received != null) break;
      }
    }
    throw last!;
  }

  Future<List<int>> _once(
    String path,
    void Function(int received)? onBytes,
  ) async {
    final client = _client ??= _newClient();
    final out = BytesBuilder(copy: false);
    List<int>? cut() =>
        path.startsWith('packs/') && out.isNotEmpty ? out.takeBytes() : null;
    try {
      final req = await client.getUrl(signedUri(path));
      // After a timeout the request may still fail later (connection reset):
      // that late error is expected and must not crash the app.
      final answer = req.close()..ignore();
      final res = await answer.timeout(stallTimeout);
      if (res.statusCode != 200) {
        await res.drain<void>();
        final code = res.statusCode;
        throw AudioFetchError(
          'HTTP $code for $path',
          retry: code >= 500 || code == 429,
          notFound: code == 404,
        );
      }
      await for (final chunk in res.timeout(stallTimeout)) {
        out.add(chunk);
        onBytes?.call(out.length);
      }
      return out.takeBytes();
    } on SocketException catch (e) {
      throw AudioFetchError(e.message, offline: true, received: cut());
    } on HandshakeException catch (e) {
      throw AudioFetchError(e.message, offline: true);
    } on TimeoutException {
      throw AudioFetchError('timeout', offline: true, received: cut());
    } on HttpException catch (e) {
      throw AudioFetchError(e.message, offline: true, received: cut());
    } on AudioFetchError {
      rethrow;
    } catch (e) {
      // Any other network fault (for example a reset connection).
      throw AudioFetchError('$e', offline: true, received: cut());
    }
  }
}

/// Only in the build the player check presses on
/// (`--dart-define=PLAYER_LOG=true`): what the phone asked for and which of
/// the two sounds started or stopped, so that a failed check names its cause.
/// Left out of every other build.
const playerLogOn = bool.fromEnvironment('PLAYER_LOG');

void playerLog(String Function() line) {
  // ignore: avoid_print
  if (playerLogOn) print('PLAYERLOG ${line()}');
}

/// Timing lines for development (adb logcat); nothing is stored or sent.
/// The emulator's player build prints them too, for its timeline.
void debugLog(String line) {
  playerLog(() => line);
  assert(() {
    // ignore: avoid_print
    print(line);
    return true;
  }());
}

/// One entry of the list of recordings: size in bytes and the first 16 hex
/// digits of the file's SHA-256. [own] is true for a recording that has its
/// checksum in its name on the server (D112).
typedef ManifestEntry = ({int size, String hash, bool own});

/// Where [path] sits on the server. A new recording never takes the place of
/// an older one: it has its own name, `bn/01/1.44-<checksum>.opus`, so app
/// versions that know only the older one keep getting that (D112).
String servedAt(String path, ManifestEntry? e) {
  if (e == null || !e.own) return path;
  final dot = path.lastIndexOf('.');
  return '${path.substring(0, dot)}-${e.hash}${path.substring(dot)}';
}

class AudioManifest {
  AudioManifest(this.files, {this.bed, this.packs = const {}});

  final Map<String, ManifestEntry> files;

  /// One file per chapter of each set, keyed `en/02` (D74). Empty when the
  /// server has none yet: then every file comes on its own, as before.
  final Map<String, ManifestEntry> packs;

  /// The background track (D31), once one is chosen: `bed/<name>.opus`.
  final String? bed;

  factory AudioManifest.fromJson(Map<String, dynamic> j) {
    Map<String, ManifestEntry> entries(Object? raw) => {
      for (final e in ((raw as Map?) ?? const {}).entries)
        e.key as String: (
          size: (e.value as List)[0] as int,
          hash: (e.value as List)[1] as String,
          own: (e.value as List).length > 2,
        ),
    };
    return AudioManifest(
      entries(j['files']),
      bed: j['bed'] as String?,
      packs: entries(j['packs']),
    );
  }
}

/// Audio files on the phone, in the app's private storage, with the same
/// paths as the server: `<root>/v1/en/02/2.47.opus` (D31). Every download is
/// checked against the manifest's size and checksum, written to a temporary
/// file and then renamed, so a cut-off download never plays. A verse that
/// was re-recorded has a new checksum in a newer app's list and is fetched
/// again, from its own name on the server (D112).
class AudioStore {
  AudioStore({
    required Directory root,
    required AudioFetcher fetcher,
    this.indexSaveDelay = const Duration(seconds: 1),
    this.retryList = const Duration(seconds: 10),
  }) : _dir = Directory('${root.path}/$audioVersion'),
       _fetcher = fetcher; // ignore: prefer_initializing_formals

  /// Downloads that finish within this time share one write of the index
  /// (perf audit, 11 Dec 2026). Writing the whole index after every file
  /// made "Download all audio" encode and write about 590 MB in total; a
  /// copy lost to a kill in this window only means those files download
  /// again.
  final Duration indexSaveDelay;

  final Directory _dir;
  final AudioFetcher _fetcher;

  File _file(String path) => File('${_dir.path}/$path');
  File get _indexFile => File('${_dir.path}/local.json');
  File get _manifestFile => File('${_dir.path}/$audioList');
  File get _oldManifestFile => File('${_dir.path}/$oldAudioList');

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
  Future<void> _saveIndex() {
    if (_saveQueued) return _saving;
    _saveQueued = true;
    return _saving = _saving.then((_) async {
      await Future<void>.delayed(indexSaveDelay);
      _saveQueued = false;
      try {
        await _writeIndex();
      } on FileSystemException {
        // Not saved: those files are fetched again next time.
      }
    });
  }

  bool _saveQueued = false;

  /// Waits for any queued index write (tests, and a fresh store on the
  /// same folder).
  Future<void> flushIndex() => _saving;

  /// How many times the index was written (perf test).
  int get indexWrites => _indexWrites;
  int _indexWrites = 0;

  Future<void> _writeIndex() async {
    _indexWrites++;
    await _dir.create(recursive: true);
    final tmp = File('${_indexFile.path}.tmp');
    await tmp.writeAsString(jsonEncode(_index ?? {}));
    await tmp.rename(_indexFile.path);
  }

  Future<void> _saving = Future.value();

  /// When the manifest was last fetched from the server, if ever.
  DateTime? get manifestFetched => _manifestFetched;

  /// When the server was last asked for the manifest, answered or not.
  DateTime? get manifestTried => _manifestTried;
  DateTime? _manifestTried;

  /// How often the server is asked for the manifest on its own: once a
  /// day, not on every open, since every request counts toward the Worker's
  /// free daily limit (D74).
  static const manifestMaxAge = Duration(days: 1);

  /// Without this version's own list (none yet, or an older app's), a failed
  /// try is not today's answer: the next Listen tap or page asks again.
  final Duration retryList;

  /// The list in use is an older app's, so [audioList] is still wanted.
  bool _olderList = false;

  /// The manifest. The copy on the phone is used at once; the server is
  /// asked at most once a day (or when [refresh] is set, or when the
  /// last try is older than [maxAge]) and, when a copy is already on the
  /// phone, in the background, so a tap never waits on the network for it.
  /// A failed try counts as a try, except while [audioList] has never
  /// arrived ([retryList]). Only a first use with no copy at all waits for
  /// the server. Null when there is no copy and no answer.
  Future<AudioManifest?> manifest({
    bool refresh = false,
    Duration? maxAge,
  }) async {
    if (_manifest == null) {
      _manifest = await _diskManifest();
      // A copy saved less than a day ago counts as today's answer.
      if (_manifest != null && _manifestTried == null) {
        try {
          final saved = await _manifestFile.lastModified();
          if (DateTime.now().difference(saved) < manifestMaxAge) {
            _manifestTried = saved;
          }
        } on FileSystemException {
          // Asked again below.
        }
      }
    }
    final tried = _manifestTried;
    final due =
        refresh ||
        tried == null ||
        DateTime.now().difference(tried) >=
            (maxAge ??
                (_manifest == null || _olderList ? retryList : manifestMaxAge));
    if (!due) return _manifest;
    final fetch = _manifestFetch ??= _fetchManifest().whenComplete(() {
      _manifestFetch = null;
    });
    if (_manifest != null && !refresh) {
      unawaited(fetch);
      return _manifest;
    }
    return fetch;
  }

  /// Whether the server answers right now, asked with the list it would need
  /// anyway.
  Future<bool> reachable() async {
    final asked = DateTime.now();
    await manifest(refresh: true);
    return !(_manifestFetched ?? DateTime(2000)).isBefore(asked);
  }

  Future<AudioManifest?>? _manifestFetch;

  /// Called when a new manifest has arrived from the server, so that saved
  /// audio that has changed since can be replaced (D107).
  void Function()? onManifest;

  /// The list saved on the phone. Right after an update that is still the
  /// older app's list: Listen works with it until the new one arrives (D112).
  Future<AudioManifest?> _diskManifest() async {
    for (final f in [_manifestFile, _oldManifestFile]) {
      try {
        final m = AudioManifest.fromJson(
          jsonDecode(await f.readAsString()) as Map<String, dynamic>,
        );
        _olderList = f.path == _oldManifestFile.path;
        return m;
      } catch (_) {
        // Not there or not readable: the next one, or none.
      }
    }
    return null;
  }

  Future<AudioManifest?> _fetchManifest() async {
    _manifestTried = DateTime.now();
    try {
      final bytes = await _fetcher.get(audioList);
      final m = AudioManifest.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
      );
      await _dir.create(recursive: true);
      await _manifestFile.writeAsBytes(bytes);
      _manifestFetched = DateTime.now();
      _manifest = m;
      _olderList = false;
      try {
        await _oldManifestFile.delete();
      } on FileSystemException {
        // Already gone.
      }
      onManifest?.call();
      return m;
    } catch (e) {
      // Offline, a bad answer or a full disk: keep what the phone has.
      debugLog('audio: manifest refresh failed: $e');
      final noAnswer = e is AudioFetchError && e.offline;
      if (_manifest == null && !noAnswer) await _fetchOlderList();
      return _manifest;
    }
  }

  /// A new phone, and the server answers but has no good [audioList]: Listen
  /// works with the older app's list until it has (D112).
  Future<void> _fetchOlderList() async {
    try {
      final bytes = await _fetcher.get(oldAudioList);
      final m = AudioManifest.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
      );
      _manifest = m;
      _olderList = true;
      _manifestFetched = DateTime.now();
      await _dir.create(recursive: true);
      await _oldManifestFile.writeAsBytes(bytes);
    } catch (e) {
      debugLog('audio: older list failed too: $e');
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

  /// Files on the phone that the server has in a newer take, by checksum
  /// (D107). Nothing else is compared, so there is no date or version to
  /// keep: whatever changed since a file was saved is found.
  Future<List<String>> changed() async {
    final files = _manifest?.files;
    // An older app's list never replaces what is saved.
    if (files == null || _olderList) return const [];
    final index = await _loadIndex();
    return [
      for (final e in index.entries)
        if (files[e.key] case final want? when want.hash != e.value) e.key,
    ];
  }

  /// How long a Listen tap waits for the newer take of a verse whose older
  /// take is on the phone, before the older one plays (D107).
  static const newTakeWait = Duration(seconds: 5);

  /// The file for [path], downloading it first when needed. Throws
  /// [AudioFetchError] when it is not on the phone and can't be fetched.
  ///
  /// When the phone has an older take and the newer one can't be fetched
  /// (offline, slow, phone full), the older take is returned, so audio that
  /// was saved for offline use always plays (D107).
  Future<File> ensure(String path) async {
    if (await has(path)) return _file(path);
    final older = await _hasOlder(path);
    final fresh = _fresh(path);
    if (!older) return fresh;
    try {
      // The download goes on after the wait, and is kept for the next time.
      return await fresh.timeout(newTakeWait);
    } on AudioFetchError catch (e) {
      debugLog('audio: older take of $path: $e');
    } on TimeoutException {
      debugLog('audio: older take of $path: the newer one is slow');
    } on FileSystemException catch (e) {
      debugLog('audio: older take of $path: $e');
    }
    return _file(path);
  }

  Future<bool> _hasOlder(String path) async =>
      (await _loadIndex())[path] != null && await _file(path).exists();

  /// The newest take of [path], or an error.
  Future<File> _fresh(String path) {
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

  /// Bytes received so far for downloads that are running.
  final _received = <String, int>{};

  /// Bytes of [path] on the phone or received so far, for progress.
  Future<int> progressBytes(String path) async {
    final running = _received[path];
    if (running != null) return running;
    if (await has(path)) return _manifest?.files[path]?.size ?? 1;
    return 0;
  }

  Future<File> _ensure(String path) async {
    if (await has(path)) return _file(path);
    final want = _manifest?.files[path];
    _received[path] = 0;
    final List<int> bytes;
    try {
      bytes = await _fetcher.get(
        servedAt(path, want),
        onBytes: (n) => _received[path] = n,
      );
    } finally {
      _received.remove(path);
    }
    final hash = shortHash(bytes);
    bool wrong(ManifestEntry? e) =>
        e != null && (e.size != bytes.length || e.hash != hash);
    if (wrong(want)) {
      // Re-recorded since this phone's list was fetched (up to a day ago)?
      // Then the file is right and the list is old (D107).
      await _newerList();
      if (wrong(_manifest?.files[path])) {
        throw AudioFetchError('checksum mismatch for $path');
      }
    }
    return _keep(path, bytes, hash);
  }

  /// Asks the server for its list again after a file did not match it, at
  /// most once a minute however many files say so.
  Future<void> _newerList() async {
    final running = _manifestFetch;
    if (running != null) {
      await running;
      return;
    }
    final tried = _manifestTried;
    if (tried != null &&
        _manifestFetched != null &&
        DateTime.now().difference(tried) < const Duration(minutes: 1)) {
      return;
    }
    await manifest(refresh: true);
  }

  /// Writes a checked file and records it in the index.
  Future<File> _keep(String path, List<int> bytes, String hash) async {
    final f = _file(path);
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.part');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(f.path);
    (await _loadIndex())[path] = hash;
    // The file plays now; the index is written shortly, in one go with
    // other downloads that finish meanwhile.
    unawaited(_saveIndex());
    return f;
  }

  /// Fetches the chapter pack [key] (`en/02`) in one request and keeps
  /// every file in it that the manifest lists with the same checksum and
  /// the phone lacks (D74). Returns how many files it kept. A file the pack
  /// has in an older take is left out, and fetched on its own afterwards.
  /// Throws [AudioFetchError] when the pack can't be fetched or is broken.
  Future<int> fetchPack(String key, {void Function(int received)? onBytes}) {
    final running = _packsInflight[key];
    if (running != null) return running;
    final f = _fetchPack(key, onBytes).whenComplete(() {
      _packsInflight.remove(key);
    });
    return _packsInflight[key] = f;
  }

  final _packsInflight = <String, Future<int>>{};

  Future<int> _fetchPack(
    String key,
    void Function(int received)? onBytes,
  ) async {
    final want = _manifest?.packs[key];
    final List<int> bytes;
    try {
      bytes = await _fetcher.get(
        servedAt(packFile(key), want),
        onBytes: onBytes,
      );
    } on AudioFetchError catch (e) {
      final came = e.received;
      if (came == null) rethrow;
      // The line broke half way: the verses that came whole are kept, and
      // the rest of this chapter comes verse by verse from now on, so no
      // reader pays twice for the same data (D115).
      _cutPacks.add(key);
      try {
        await _keepAll(key, readPack(came, cut: true));
      } on FormatException {
        // Not even the pack's own list had arrived.
      }
      throw AudioFetchError('pack $key cut off', received: came);
    }
    final packHash = shortHash(bytes);
    bool wrong(ManifestEntry? e) =>
        e != null && (e.size != bytes.length || e.hash != packHash);
    if (wrong(want)) {
      await _newerList(); // rebuilt since this phone's list (D107)
      if (wrong(_manifest?.packs[key])) {
        throw AudioFetchError('checksum mismatch for ${packFile(key)}');
      }
    }
    final List<({String path, String hash, Uint8List bytes})> entries;
    try {
      entries = readPack(bytes);
    } on FormatException catch (e) {
      throw AudioFetchError('broken pack $key: ${e.message}');
    }
    return _keepAll(key, entries);
  }

  /// Chapters whose pack was cut off by a bad line since the app started.
  final _cutPacks = <String>{};

  Future<int> _keepAll(
    String key,
    List<({String path, String hash, Uint8List bytes})> entries,
  ) async {
    var kept = 0;
    for (final e in entries) {
      if (packKeyOf(e.path) != key) continue;
      final listed = _manifest?.files[e.path];
      if (listed == null || listed.hash != e.hash) continue;
      final hash = shortHash(e.bytes);
      if (hash != e.hash || e.bytes.length != listed.size) continue;
      if (await has(e.path)) continue;
      await _keep(e.path, e.bytes, hash);
      kept++;
    }
    return kept;
  }

  /// Fetches every path in [paths] that is missing, in the background,
  /// [workers] at a time. Before each download it awaits [waitTurn], so a
  /// Listen tap can go first. Stops quietly when the network is gone.
  ///
  /// When the manifest lists chapter packs (D74), two or more missing files
  /// of one chapter and set come as one pack: one request instead of one per
  /// verse, since every request counts toward the Worker's free daily limit.
  /// Anything a pack doesn't cover (a newer take, a failed pack) is then
  /// fetched on its own.
  ///
  /// With [onlyListed] (replacing changed files, D107) a pack is used only
  /// when the listed files are at least half of it, so a few changed verses
  /// never bring down a whole chapter.
  ///
  /// Files already on the phone count as done from the start, so a download
  /// that was stopped (app closed) shows where it got to, not 0% (18 Dec
  /// 2026, D70). Returns how many of [paths] are on the phone at the end
  /// (review M3: a failed file no longer counts as done). [onOffline] is
  /// called when it stopped because the connection was gone.
  Future<int> fetchMissing(
    Iterable<String> paths, {
    void Function(int done, int total)? onProgress,
    void Function()? onOffline,
    bool Function()? cancelled,
    Future<void> Function()? waitTurn,
    int workers = 1,
    bool usePacks = true,
    bool onlyListed = false,
  }) async {
    final all = paths.toList();
    final list = <String>[];
    var done = 0;
    var kept = 0;
    for (final p in all) {
      if (await has(p)) {
        done++;
        kept++;
      } else {
        list.add(p);
      }
    }
    if (done > 0) onProgress?.call(done, all.length);
    // Jobs in order of first need: a chapter pack, or one file.
    // A pack is the whole chapter: never for the few verses fetched ahead
    // on mobile data (review H6; found 23 Dec, a tap there fetched both
    // chapter packs, about 1.5 MB).
    final packs = usePacks ? _manifest?.packs ?? const {} : const {};
    final byPack = <String, List<String>>{};
    for (final p in list) {
      final k = packKeyOf(p);
      if (k != null && packs.containsKey(k) && !_cutPacks.contains(k)) {
        (byPack[k] ??= []).add(p);
      }
    }
    final jobs = <List<String>>[];
    final queued = <String>{};
    for (final p in list) {
      final k = packKeyOf(p);
      final group = k == null ? null : byPack[k];
      if (group != null &&
          group.length >= 2 &&
          (!onlyListed || _mostOf(k!, group))) {
        if (queued.add(k!)) jobs.add(group);
      } else {
        jobs.add([p]);
      }
    }
    var next = 0;
    var stop = false;
    Future<void> worker() async {
      while (!stop && next < jobs.length) {
        if (cancelled?.call() ?? false) return;
        await waitTurn?.call();
        if (stop || (cancelled?.call() ?? false)) return;
        // Another worker may have taken the last job while this one waited.
        if (next >= jobs.length) return;
        final job = jobs[next++];
        if (job.length > 1) {
          try {
            await fetchPack(packKeyOf(job.first)!);
          } on AudioFetchError catch (e) {
            if (e.offline) {
              stop = true;
              onOffline?.call();
              return;
            }
            // A missing, broken or cut-off pack: its files come one by one below.
          } on FileSystemException {
            stop = true; // the phone is full
            return;
          }
        }
        for (final p in job) {
          if (stop || (cancelled?.call() ?? false)) return;
          if (job.length > 1 && await has(p)) {
            kept++;
            done++;
            onProgress?.call(done, all.length);
            continue;
          }
          if (job.length > 1) await waitTurn?.call();
          try {
            await _fresh(p);
            kept++;
          } on AudioFetchError catch (e) {
            if (e.offline) {
              stop = true;
              onOffline?.call();
              return;
            }
          } on FileSystemException {
            // The phone is full: stop, instead of leaving the download
            // stuck at its last percentage (review M3).
            stop = true;
          }
          done++;
          onProgress?.call(done, all.length);
        }
      }
    }

    await Future.wait([for (var i = 0; i < workers; i++) worker()]);
    return kept;
  }

  bool _mostOf(String pack, List<String> paths) {
    final m = _manifest!;
    final bytes = paths.fold(0, (sum, p) => sum + (m.files[p]?.size ?? 0));
    return bytes * 2 >= m.packs[pack]!.size;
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
    _manifestTried = null;
  }

  static String shortHash(List<int> bytes) =>
      sha256.convert(bytes).toString().substring(0, 16);
}
