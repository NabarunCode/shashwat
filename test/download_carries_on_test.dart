// "Download all audio" and a connection that comes and goes (D115, 26 Dec
// 2026). On a test phone a 25 second drop ended it at 325 of about 1,400
// files, and it stayed there when the connection was back. Now it waits and
// carries on by itself, until the reader pauses or stops it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shashwat/audio/audio_config.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/models.dart';
import 'package:shashwat/widgets/language_picker.dart';

import 'audio_packs_test.dart' as packs;
import 'review_fixes_test.dart' show FakeDevice, NoBackend, server;
import 'support/ui_harness.dart';

/// Answers until [online] is false; goes offline by itself after
/// [dropAfter] audio files.
class _Line implements AudioFetcher {
  _Line(this.files, {this.dropAfter});
  final Map<String, List<int>> files;
  int? dropAfter;
  bool online = true;
  final sent = <String>[];
  int refused = 0;

  @override
  Future<List<int>> get(
    String path, {
    void Function(int received)? onBytes,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 1));
    if (path.endsWith('.opus') && dropAfter != null) {
      if (sent.where((p) => p.endsWith('.opus')).length >= dropAfter!) {
        online = false;
        dropAfter = null;
      }
    }
    if (!online) {
      refused++;
      throw AudioFetchError('no network', offline: true);
    }
    sent.add(path);
    return files[path] ?? (throw AudioFetchError('404', notFound: true));
  }
}

Future<void> until(bool Function() ok, String what) async {
  for (var i = 0; i < 300; i++) {
    if (ok()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('never happened: $what');
}

void main() {
  setUpAll(loadAppFonts);
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('line'));
  tearDown(() => tmp.deleteSync(recursive: true));

  final ids = [for (var v = 1; v <= 10; v++) '2.$v'];

  ListenController controller(
    AudioFetcher line, {
    required FakeDevice device,
    bool mobile = false,
  }) => ListenController(
    store: AudioStore(root: tmp, fetcher: line),
    backend: NoBackend(),
    device: device,
    allowMobileData: () => mobile,
    chapterVerseIds: (_) => ids,
  )..downloadRetry = const Duration(milliseconds: 20);

  Future<bool> all(ListenController c) =>
      c.downloadAll(ids, ContentLanguage.en, SanskritVoice.spoken);

  for (final mobile in [false, true]) {
    test('carries on after a drop, mobile data: $mobile', () async {
      final line = _Line(server(10), dropAfter: 6);
      final c = controller(
        line,
        device: FakeDevice(wifi: !mobile),
        mobile: mobile,
      );
      var ended = false;
      final run = all(c).then((_) => ended = true);
      await until(() => c.downloadWait != null, 'waiting');
      expect(c.downloadWait, DownloadWait.internet);
      expect(c.downloadProgress, greaterThan(0));
      // Several tries later it is still waiting, not given up.
      final before = line.refused;
      await until(() => line.refused > before + 4, 'more tries');
      expect(ended, isFalse);
      expect(c.downloadProgress, isNotNull);

      line.online = true;
      await run.timeout(const Duration(seconds: 5));
      expect(c.downloadMissing, 0);
      expect(c.downloadWait, isNull);
      expect(c.downloadProgress, isNull);
      // Nothing was fetched twice.
      final files = line.sent.where((p) => p.endsWith('.opus')).toList();
      expect(files.toSet(), hasLength(20));
      expect(files, hasLength(20));
    });
  }

  test('Stop while it waits ends it, and it stays ended', () async {
    final line = _Line(server(10), dropAfter: 6);
    final c = controller(line, device: FakeDevice());
    final run = all(c);
    await until(() => c.downloadWait != null, 'waiting');
    c.stopDownload();
    expect(c.downloadProgress, isNull);
    expect(c.downloadWait, isNull);
    await run.timeout(const Duration(seconds: 1));
    expect(c.downloadMissing, isNull, reason: 'the reader stopped it');
    line.online = true;
    final sent = line.sent.length;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(line.sent, hasLength(sent));
  });

  test('Pause while it waits holds it until Resume', () async {
    final line = _Line(server(10), dropAfter: 6);
    final c = controller(line, device: FakeDevice());
    final run = all(c);
    await until(() => c.downloadWait != null, 'waiting');
    c.stopDownload(pause: true);
    await run.timeout(const Duration(seconds: 1));
    expect(c.pausedAt, greaterThan(0));
    line.online = true;
    final sent = line.sent.length;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(line.sent, hasLength(sent));
    await all(c);
    expect(c.downloadMissing, 0);
  });

  test('Wi-Fi gone: waits for Wi-Fi, no mobile data used', () async {
    final device = FakeDevice();
    final line = _Line(server(10));
    final c = controller(line, device: device);
    final run = all(c);
    await until(
      () => line.sent.where((p) => p.endsWith('.opus')).length >= 4,
      'a few files',
    );
    device.wifi = false;
    await until(() => c.downloadWait == DownloadWait.wifi, 'waiting');
    final sent = line.sent.length;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(line.sent, hasLength(sent));
    device.wifi = true;
    await run.timeout(const Duration(seconds: 5));
    expect(c.downloadMissing, 0);
  });

  test('a file the server lacks still ends it with a count', () async {
    final files = server(10)..remove('en/02/2.5.opus');
    final c = controller(_Line(files), device: FakeDevice());
    await all(c).timeout(const Duration(seconds: 5));
    expect(c.downloadMissing, 1);
  });

  test('a cut-off chapter pack keeps its whole verses', () async {
    // The real downloader against a server that cuts every pack short: the
    // old app fetched each pack three times from the start and kept nothing.
    final fake = HttpOverrides.current;
    HttpOverrides.global = null; // the widget tests' HTTP answers 400
    addTearDown(() => HttpOverrides.global = fake);
    final paths = [
      for (final id in ids) ...listenFiles(id, 'en', SanskritVoice.spoken),
    ];
    final files = packs.server(paths);
    final asked = <String>[];
    final http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => http.close(force: true));
    http.listen((req) async {
      final path = req.uri.path.replaceFirst('/v1/', '');
      asked.add(path);
      final body = files[path]!;
      req.response.contentLength = body.length;
      if (!path.endsWith('.pack')) {
        req.response.add(body);
        await req.response.close();
        return;
      }
      final socket = await req.response.detachSocket();
      socket.add(body.sublist(0, body.length - 40));
      await socket.flush();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      socket.destroy();
    });
    final c = controller(
      WorkerFetcher(
        baseUrl: 'http://127.0.0.1:${http.port}',
        key: 'k',
        stallTimeout: const Duration(seconds: 1),
      ),
      device: FakeDevice(),
    );
    await all(c).timeout(const Duration(seconds: 10));
    expect(c.downloadMissing, 0);
    expect(asked.where((p) => p.endsWith('.pack')), hasLength(2));
    // Only the verses at the cut end of each pack came one by one.
    expect(asked.where((p) => p.endsWith('.opus')).length, lessThan(8));
    expect(asked, contains(audioList));
  });

  for (final (lang, words, wifi) in [
    ('en', 'Waiting for the internet', 'Waiting for Wi-Fi'),
    ('hi', 'इंटरनेट का इंतज़ार', 'वाई-फ़ाई का इंतज़ार'),
    ('bn', 'ইন্টারনেটের অপেক্ষায়', 'ওয়াই-ফাইয়ের অপেক্ষায়'),
  ]) {
    testWidgets('Settings says what it waits for ($lang)', (t) async {
      final line = _Line(server(10), dropAfter: 6);
      final device = FakeDevice();
      final c = controller(line, device: device);
      await startApp(
        t,
        Phone.normal,
        readerPrefs(mode: 'simple', lang: lang, dark: false),
        listen: c,
      );
      await t.tap(find.byType(SettingsButton));
      await t.pumpAndSettle();
      final row = find.byKey(const ValueKey('download-all-audio'));
      Future<void> settle(Finder f) async {
        for (var i = 0; i < 60 && f.evaluate().isEmpty; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await t.pump(const Duration(milliseconds: 50));
        }
        expect(f, findsOneWidget);
      }

      await t.scrollUntilVisible(
        row,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.ensureVisible(row);
      await t.pump();
      await t.tap(row);
      await settle(find.textContaining(words));
      expect(find.byKey(const ValueKey('download-pause')), findsOneWidget);
      expect(find.byKey(const ValueKey('download-stop')), findsOneWidget);
      device.wifi = false;
      line.online = true;
      await settle(find.textContaining(wifi));
      c.stopDownload();
      await t.pump(const Duration(seconds: 1));
      expect(find.textContaining(wifi), findsNothing);
    });
  }
}
