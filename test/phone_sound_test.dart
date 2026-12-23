// Calls, other apps and headphones while Listen is on. The voice is silent for
// a moment between two verses and while the first one downloads: it must be
// held then too (23 Dec 2026: headphones pulled out between two verses, and
// Listen read on aloud).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shashwat/audio/audio_store.dart';
import 'package:shashwat/audio/listen_controller.dart';
import 'package:shashwat/data/models.dart';

import 'listen_test.dart' show FakeBackend, FakeFetcher, Settings;
import 'listen_test.dart' as l show serverFiles, verse;

/// Like the real one: a verse takes a moment to get ready, and starts only
/// when not held.
class PhoneBackend extends FakeBackend implements PhoneSounds {
  void Function(PhoneSound sound)? phone;
  bool held = false;
  int spoken = 0;
  bool preparing = false;

  @override
  set onPhoneSound(void Function(PhoneSound sound)? callback) =>
      phone = callback;

  @override
  Future<void> play(List<QueueItem> items, void Function(int) onItem) async {
    preparing = true;
    await Future<void>.delayed(const Duration(milliseconds: 40));
    preparing = false;
    while (held) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    spoken++;
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }

  @override
  Future<void> pause() async {
    held = true;
    await super.pause();
  }

  @override
  Future<void> resume() async {
    held = false;
    await super.resume();
  }
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('phone_sound'));
  tearDown(() => tmp.deleteSync(recursive: true));

  (ListenController, PhoneBackend, Future<void>) start() {
    final backend = PhoneBackend();
    final listen = ListenController(
      store: AudioStore(
        root: tmp,
        fetcher: FakeFetcher(
          l.serverFiles([
            for (final v in ['2.20', '2.21']) ...[
              'sa-spoken/02/$v.opus',
              'en/02/$v.opus',
            ],
          ]),
        ),
      ),
      backend: backend,
      chapterVerseIds: (_) => ['2.20', '2.21'],
    );
    final run = listen.toggle(
      [l.verse('2.20'), l.verse('2.21')],
      lang: ContentLanguage.en,
      settings: Settings()..bedOn = false,
    );
    return (listen, backend, run);
  }

  Future<void> until(bool Function() ready) async {
    while (!ready()) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  }

  const later = Duration(milliseconds: 200);

  test('headphones out between two verses holds the next one', () async {
    final (listen, backend, run) = start();
    await until(() => backend.spoken == 1 && backend.preparing);
    backend.phone!(PhoneSound.gone);
    await Future<void>.delayed(later);
    expect(backend.spoken, 1);
    expect(listen.paused, isTrue);
    // Nothing the phone does starts it again, only the reader.
    backend.phone!(PhoneSound.returned);
    expect(listen.paused, isTrue);
    await listen.resume();
    await run;
    expect(backend.spoken, 2);
  });

  test('a call between two verses holds the next one until it ends', () async {
    final (listen, backend, run) = start();
    await until(() => backend.spoken == 1 && backend.preparing);
    backend.phone!(PhoneSound.borrowed);
    await Future<void>.delayed(later);
    expect(backend.spoken, 1);
    backend.phone!(PhoneSound.returned);
    expect(listen.paused, isFalse);
    await run;
    expect(backend.spoken, 2);
  });

  test('a call while the audio downloads: Listen waits for its end', () async {
    final (listen, backend, run) = start();
    await until(() => listen.status == ListenStatus.loading);
    backend.phone!(PhoneSound.borrowed);
    await Future<void>.delayed(later);
    expect(backend.spoken, 0);
    backend.phone!(PhoneSound.returned);
    await run;
    expect(backend.spoken, 2);
  });

  test('paused by the reader, the end of a call does not start it', () async {
    final (listen, backend, _) = start();
    await until(() => backend.spoken == 1);
    backend.phone!(PhoneSound.borrowed);
    await listen.pause();
    backend.phone!(PhoneSound.returned);
    expect(listen.paused, isTrue);
    await listen.stop();
  });

  test('headphones out during a call: silent after it too', () async {
    final (listen, backend, _) = start();
    await until(() => backend.spoken == 1);
    backend.phone!(PhoneSound.borrowed);
    backend.phone!(PhoneSound.gone);
    backend.phone!(PhoneSound.returned);
    expect(listen.paused, isTrue);
    await listen.stop();
  });

  test('nothing happens when Listen is off', () {
    final backend = PhoneBackend();
    final listen = ListenController(
      store: AudioStore(root: tmp, fetcher: FakeFetcher(const {})),
      backend: backend,
      chapterVerseIds: (_) => [],
    );
    backend.phone!(PhoneSound.borrowed);
    backend.phone!(PhoneSound.returned);
    expect(listen.paused, isFalse);
    expect(backend.pauses, 0);
  });
}
